import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

final _fileNameReg = RegExp(r'(\d+)-(\d+)\.ts$');

class FileCache {
  FileCache(this.uri, Directory root) : file = File('${root.path}/cache$uri');

  final String uri;
  final File file;

  int? get expectedLength {
    final m = _fileNameReg.firstMatch(uri);
    if (m == null) return null;
    final start = int.tryParse(m.group(1)!);
    final end = int.tryParse(m.group(2)!);
    if (start == null || end == null || end < start) return null;
    return end - start + 1;
  }

  Future<bool> get ok async {
    final expect = expectedLength;
    if (expect == null || !await file.exists()) return false;
    return await file.length() == expect;
  }

  Stream<List<int>> openRead() => file.openRead();

  Future<void> writeFromStream(
    Stream<List<int>> source,
    Future<void> Function(List<int> chunk) forward,
  ) async {
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    RandomAccessFile? raf;
    var count = 0;
    try {
      raf = await tmp.open(mode: FileMode.write);
      await for (final chunk in source) {
        count += chunk.length;
        final expect = expectedLength;
        if (expect != null && count > expect) {
          throw Exception('分片长度超出 $count/$expect');
        }
        await raf.writeFrom(chunk);
        await forward(chunk);
      }
      await raf.close();
      raf = null;
      final expect = expectedLength;
      if (expect != null && count != expect) {
        throw Exception('分片长度不符 $count/$expect');
      }
      if (await file.exists()) await file.delete();
      await tmp.rename(file.path);
      unawaited(FileCacheManager.evictIfNeeded());
    } catch (_) {
      try {
        await raf?.close();
      } catch (_) {}
      try {
        if (await tmp.exists()) await tmp.delete();
      } catch (_) {}
      rethrow;
    }
  }
}

class FileCacheManager {
  static const maxBytes = 256 * 1024 * 1024;
  static late Directory appDocDir;
  static Future<void>? _opening;
  static var _evicting = false;
  static DateTime? _lastEvict;

  static Future<void> init() => _opening ??= _open();

  static Future<void> _open() async {
    try {
      appDocDir = await getApplicationCacheDirectory();
    } catch (_) {
      appDocDir = await getTemporaryDirectory();
    }
    unawaited(_dropLegacy());
  }

  static Future<void> _dropLegacy() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final legacy = Directory('${docs.path}/cache');
      if (await legacy.exists()) await legacy.delete(recursive: true);
    } catch (_) {}
  }

  static FileCache cache(String uri) => FileCache(uri, appDocDir);

  static Future<void> evictIfNeeded() async {
    final now = DateTime.now();
    if (_evicting) return;
    if (_lastEvict != null &&
        now.difference(_lastEvict!) < const Duration(seconds: 30)) {
      return;
    }
    _evicting = true;
    _lastEvict = now;
    try {
      final dir = Directory('${appDocDir.path}/cache');
      if (!await dir.exists()) return;
      final files = <File>[];
      await for (final entity in dir.list(recursive: true)) {
        if (entity is! File) continue;
        if (entity.path.endsWith('.tmp')) {
          final age = now.difference(await entity.lastModified());
          if (age > const Duration(minutes: 10)) {
            await entity.delete();
          }
          continue;
        }
        files.add(entity);
      }
      final stats = <({File file, int len, DateTime modified})>[];
      var total = 0;
      for (final file in files) {
        final len = await file.length();
        total += len;
        stats.add((file: file, len: len, modified: await file.lastModified()));
      }
      if (total <= maxBytes) return;
      stats.sort((a, b) => a.modified.compareTo(b.modified));
      for (final item in stats) {
        if (total <= maxBytes * 4 ~/ 5) break;
        await item.file.delete();
        total -= item.len;
      }
    } catch (_) {
    } finally {
      _evicting = false;
    }
  }
}
