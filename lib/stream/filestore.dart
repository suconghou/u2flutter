import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

final _fileNameReg = RegExp(r'(\d+)-(\d+)\.ts$');

class FileCache {
  FileCache(this.uri, Directory root) : file = File('${root.path}$uri');

  final String uri;
  final File file;

  late final int? expectedLength = _length();

  int? _length() {
    final m = _fileNameReg.firstMatch(uri);
    if (m == null) return null;
    final start = int.tryParse(m.group(1)!);
    final end = int.tryParse(m.group(2)!);
    if (start == null || end == null || end < start) return null;
    return end - start + 1;
  }

  Future<bool> get ok async {
    final expect = expectedLength;
    if (expect == null) return false;
    final stat = await file.stat();
    return stat.type == FileSystemEntityType.file && stat.size == expect;
  }

  Stream<List<int>> openRead() => file.openRead();

  Future<void> writeFromStream(
    Stream<List<int>> source,
    Future<void> Function(List<int> chunk) forward,
  ) async {
    await file.parent.create(recursive: true);
    final tmp = File(
      '${file.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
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
      await tmp.rename(file.path);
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
  FileCacheManager._(this._root, this._source);
  final Directory _root;
  final Directory _source;
  var _evicting = false;
  DateTime? _lastEvict;

  static Future<FileCacheManager> open(
    List<Uri> mirrors, {
    Directory? directory,
  }) async {
    final appCache = directory ?? await _cacheDirectory();
    final root = Directory('${appCache.path}/cache');
    // Identical ranges from different services need not contain the same bytes.
    // Keep service URLs and any query parameters out of filenames.
    final source = sha256.convert(utf8.encode(mirrors.join('\n')));
    return FileCacheManager._(root, Directory('${root.path}/$source'));
  }

  static Future<Directory> _cacheDirectory() async {
    try {
      return await getApplicationCacheDirectory();
    } catch (_) {
      return getTemporaryDirectory();
    }
  }

  FileCache cache(String uri) => FileCache(uri, _source);

  Future<void> evictIfNeeded() async {
    final now = DateTime.now();
    if (_evicting) return;
    if (_lastEvict != null &&
        now.difference(_lastEvict!) < const Duration(seconds: 30)) {
      return;
    }
    _evicting = true;
    _lastEvict = now;
    try {
      final stats = <({File file, int len, DateTime modified})>[];
      var total = 0;
      await for (final file in _root.list(
        recursive: true,
        followLinks: false,
      )) {
        if (file is! File) continue;
        final stat = await file.stat();
        if (stat.type != FileSystemEntityType.file) continue;
        if (file.path.endsWith('.tmp')) {
          if (now.difference(stat.modified) > const Duration(minutes: 10)) {
            await file.delete();
          }
        } else if (file.path.endsWith('.ts')) {
          total += stat.size;
          stats.add((file: file, len: stat.size, modified: stat.modified));
        }
      }
      if (total <= maxBytes) return;
      stats.sort((a, b) => a.modified.compareTo(b.modified));
      for (final item in stats) {
        if (total <= maxBytes * 4 ~/ 5) break;
        await item.file.delete();
        total -= item.len;
      }
    } on FileSystemException {
      // The OS may reclaim cache files while the directory is being scanned.
    } finally {
      _evicting = false;
    }
  }
}
