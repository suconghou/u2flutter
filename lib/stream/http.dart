import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../api/http_client.dart';
import '../api/index.dart';
import '../utils/cache.dart';
import 'downloader.dart';
import 'filestore.dart';
import 'manifest.dart';
import 'segment.dart';

class LocalStreamProxy {
  LocalStreamProxy({this.cacheDirectory});
  static final instance = LocalStreamProxy();

  final Directory? cacheDirectory;
  Future<_StreamServer>? _service;

  Future<String> mpdUrl(String videoId) async {
    validateVideoId(videoId);
    final current = _service ??= _start();
    final _StreamServer service;
    try {
      service = await current;
    } catch (_) {
      if (identical(current, _service)) _service = null;
      rethrow;
    }
    if (!identical(current, _service)) throw StateError('播放服务已重置');
    await service.manifest(videoId);
    if (!identical(current, _service)) throw StateError('播放服务已重置');
    return 'http://127.0.0.1:${service.server.port}/$videoId.mpd';
  }

  Future<_StreamServer> _start() async {
    final config = await api.config;
    final files = await FileCacheManager.open(
      config.mirrors,
      directory: cacheDirectory,
    );
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    return _StreamServer(server, config.mirrors, files);
  }

  Future<String> remoteWebm(String videoId, {required String prefer}) async {
    validateVideoId(videoId);
    final base = (await api.config).mirrors.first;
    return serviceUrl(base, '$videoId.webm', {'prefer': prefer}).toString();
  }

  Future<void> reset() async {
    final old = _service;
    _service = null;
    if (old == null) return;
    final _StreamServer service;
    try {
      service = await old;
    } catch (_) {
      // Startup failed before a socket was acquired.
      return;
    }
    await service.close();
  }
}

class _StreamServer {
  _StreamServer(this.server, this.mirrors, this.files) {
    server.listen(_process);
  }

  final HttpServer server;
  final List<Uri> mirrors;
  final FileCacheManager files;
  final _client = createHttpClient();
  late final _downloader = SegmentDownloader(_client, mirrors, files);
  final _info = AsyncCache<Map<String, dynamic>>(capacity: 32);
  final _manifests = AsyncCache<String>(capacity: 32);
  static final _trackPath = RegExp(r'^/([\w-]{5,16})/(\d+)$');
  static final _range = RegExp(r'^bytes=(\d+)-(\d+)?$');
  static final _segmentPath = RegExp(r'^/[\w-]{5,16}/\d+/\d+-\d+\.ts$');
  static final _metadataPath = RegExp(r'^/([\w-]{5,16})\.(json|mpd)$');

  Future<void> close() async {
    _downloader.close();
    await server.close(force: true);
  }

  Future<void> _process(HttpRequest req) async {
    final res = req.response;
    try {
      res.deadline = const Duration(minutes: 5);
      final path = req.uri.path;
      if (_segmentPath.hasMatch(path)) {
        await _sendSegment(res, path);
        return;
      }
      final track = _trackPath.firstMatch(path);
      final range = req.headers.value(HttpHeaders.rangeHeader);
      if (track != null && range != null) {
        await _sendRange(res, track, range);
        return;
      }
      final metadata = _metadataPath.firstMatch(path);
      if (metadata == null) {
        res.statusCode = HttpStatus.notFound;
      } else if (metadata.group(2) == 'json') {
        res.headers.contentType = ContentType.json;
        res.write(jsonEncode(await _videoInfo(metadata.group(1)!)));
      } else {
        res.headers.set(HttpHeaders.contentTypeHeader, 'application/dash+xml');
        res.write(await manifest(metadata.group(1)!));
      }
      await res.close();
    } catch (error) {
      try {
        res.statusCode = HttpStatus.internalServerError;
        res.write('$error');
        await res.close();
      } catch (_) {
        // Headers may already have been sent before a segment was interrupted.
      }
    }
  }

  Future<void> _sendSegment(HttpResponse res, String path) async {
    final length = files.cache(path).expectedLength;
    if (length == null || length <= 0) {
      res.statusCode = HttpStatus.badRequest;
      await res.close();
      return;
    }
    res.contentLength = length;
    res.headers.contentType = ContentType.binary;
    try {
      await res.addStream(await _downloader.fetch(path));
      await res.close();
    } catch (_) {
      // Never leave a player waiting for the remainder of a truncated body.
      res.deadline = Duration.zero;
    }
  }

  Future<void> _sendRange(
    HttpResponse res,
    RegExpMatch track,
    String range,
  ) async {
    final info = await _videoInfo(track.group(1)!);
    final streams = asStringKeyMap(info['streams']);
    final stream = asStringKeyMap(streams?[track.group(2)]);
    final total = tryInt(stream?['len']) ?? 0;
    if (total <= 0) {
      res.statusCode = HttpStatus.notFound;
      await res.close();
      return;
    }
    final match = _range.firstMatch(range);
    final start = int.tryParse(match?.group(1) ?? '');
    final last = match?.group(2);
    final end = last == null
        ? total - 1
        : int.tryParse(last)?.clamp(0, total - 1);
    res.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
    if (start == null || end == null || start > end) {
      res.statusCode = HttpStatus.requestedRangeNotSatisfiable;
      res.headers.set(HttpHeaders.contentRangeHeader, 'bytes */$total');
      await res.close();
      return;
    }
    res.statusCode = HttpStatus.partialContent;
    res.headers.set(HttpHeaders.contentRangeHeader, 'bytes $start-$end/$total');
    await _sendSegment(res, '${track.group(0)}/$start-$end.ts');
  }

  Future<String> manifest(String id) => _manifests.get(id, () async {
    final info = await _videoInfo(id);
    try {
      return await buildManifest(
        info,
        port: server.port,
        loadSegment: _loadSegment,
      );
    } catch (_) {
      _info.invalidate(id);
      rethrow;
    }
  });

  Future<Map<String, dynamic>> _videoInfo(String id) => _info.get(id, () {
    return withMirrors(mirrors, (base) async {
      final data = await getJson(_client, serviceUrl(base, '$id.json'));
      if (data is! Map<String, dynamic> ||
          data['id'] != id ||
          data['streams'] is! Map) {
        throw const FormatException('视频解析服务返回了无效数据');
      }
      return data;
    });
  });

  Future<Segment> _loadSegment(String path, MediaTrack track) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in await _downloader.fetch(path)) {
      builder.add(chunk);
    }
    try {
      return Segment(builder.takeBytes(), track);
    } catch (_) {
      // A full-length but invalid index must not poison later playback attempts.
      try {
        await files.cache(path).file.delete();
      } on FileSystemException {
        // Already evicted.
      }
      rethrow;
    }
  }
}
