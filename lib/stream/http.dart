import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../api/index.dart';
import '../utils/cache.dart';
import 'filestore.dart';
import 'segment.dart';

const _videoItags = [
  '247',
  '136',
  '244',
  '135',
  '243',
  '134',
  '242',
  '133',
  '278',
  '160',
];

const _audioItags = ['250', '249', '251', '600', '140', '599'];

String _removeTrailing(String pattern, String from) {
  if (pattern.isEmpty) return from;
  while (from.endsWith(pattern)) {
    from = from.substring(0, from.length - pattern.length);
  }
  return from;
}

String _trimLeading(String pattern, String from) {
  if (pattern.isEmpty) return from;
  while (from.startsWith(pattern)) {
    from = from.substring(pattern.length);
  }
  return from;
}

int _asInt(dynamic v, {int fallback = 0}) => tryInt(v) ?? fallback;

String _joinPath(String base, String path) {
  return '${_removeTrailing('/', base)}/${_trimLeading('/', path)}';
}

class _CacheService {
  _CacheService(
    this.mirrors, {
    String userAgent = 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_6) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/14.0 Safari/605.1.15',
  }) {
    client.connectionTimeout = const Duration(seconds: 10);
    client.userAgent = userAgent;
  }

  late HttpServer server;
  final HttpClient client = HttpClient();
  final List<String> mirrors;
  static const retry = 5;
  final reqPath = RegExp(r'^/[\w\-]{5,16}/\d+$');
  final reqRange = RegExp(r'^bytes=(\d+)-(\d+)?$');
  final reqTs = RegExp(r'^/[\w\-]{5,16}/\d+/\d+-\d+\.ts$');
  final reqJson = RegExp(r'^/([\w\-]{5,16})\.(json|mpd)');
  final cache = CacheManager();
  bool _listening = false;

  Future<int> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    await FileCacheManager.init();
    return server.port;
  }

  Future<void> listen() async {
    if (_listening) return;
    _listening = true;
    await for (final req in server) {
      unawaited(process(req));
    }
  }

  Future<void> close() async {
    _listening = false;
    client.close(force: true);
    await server.close(force: true);
  }

  Future<void> process(HttpRequest req) async {
    try {
      req.response.deadline = const Duration(minutes: 5);
      final rr = req.headers.value('range');
      if (reqTs.hasMatch(req.uri.path)) {
        await handle(req, req.uri.path);
      } else if (reqPath.hasMatch(req.uri.path) &&
          rr != null &&
          reqRange.hasMatch(rr)) {
        await handlePart(req, rr);
      } else if (reqJson.hasMatch(req.uri.path)) {
        await handleJson(req);
      } else {
        req.response.statusCode = HttpStatus.notFound;
        req.response.write('404 not found');
        await req.response.close();
      }
    } catch (e) {
      try {
        req.response.statusCode = HttpStatus.internalServerError;
        req.response.write('$e');
        await req.response.close();
      } catch (_) {}
    }
  }

  Future<void> handle(HttpRequest req, String reqPath) async {
    if (req.response.contentLength < 0) {
      final len = FileCacheManager.cache(reqPath).expectedLength;
      if (len != null) req.response.contentLength = len;
    }
    req.response.headers.contentType = ContentType.binary;
    await req.response.addStream(await fetch(reqPath));
    await req.response.close();
  }

  Future<void> handlePart(HttpRequest req, String rr) async {
    final matches = reqRange.firstMatch(rr);
    final start = matches?.group(1);
    if (start == null) {
      throw Exception('invalid range $rr');
    }
    final startN = int.parse(start);
    final parts = req.uri.path.split('/');
    if (parts.length < 3) {
      throw Exception('invalid path ${req.uri.path}');
    }
    final info = await videoinfo(parts[1]);
    final streams = info['streams'];
    final stream = streams is Map ? streams[parts[2]] : null;
    final total = _asInt(stream is Map ? stream['len'] : null);
    if (total <= 0) {
      throw Exception('unknown content length');
    }
    final endGroup = matches?.group(2);
    var end = (endGroup == null || endGroup.isEmpty)
        ? total - 1
        : int.parse(endGroup);
    if (end >= total) end = total - 1;
    if (startN > end) {
      throw Exception('invalid range $rr');
    }
    req.response.statusCode = HttpStatus.partialContent;
    req.response.headers.set(
      HttpHeaders.contentRangeHeader,
      'bytes $startN-$end/$total',
    );
    req.response.contentLength = end - startN + 1;
    await handle(req, '${req.uri.path}/$startN-$end.ts');
  }

  Future<void> handleJson(HttpRequest req) async {
    final matches = reqJson.firstMatch(req.uri.path)!;
    final id = matches.group(1)!;
    final info = await videoinfo(id);
    if (matches.group(2) == 'json') {
      req.response.headers.contentType = ContentType.json;
      req.response.write(jsonEncode(info));
      await req.response.close();
      return;
    }
    await outputMpd(req, info);
  }

  String getDuration(Map<String, dynamic> info) {
    final t = _asInt(info['duration']);
    if (t <= 0) return 'PT0S';
    final text = ['PT'];
    final hour = t / 3600;
    final min = (t % 3600) / 60;
    final sec = t % 60;
    if (hour >= 1) text.add('${hour.floor()}H');
    if (min >= 1) text.add('${min.floor()}M');
    text.add('${sec}S');
    return text.join();
  }

  Future<void> outputMpd(HttpRequest req, Map<String, dynamic> info) async {
    try {
      req.response.headers.add('Content-Type', 'application/dash+xml');
      req.response.write(await mpdXml(info));
      await req.response.close();
    } catch (e) {
      req.response.statusCode = HttpStatus.internalServerError;
      req.response.write(e);
      await req.response.close();
    }
  }

  static final _videoIdReg = RegExp(r'^[\w\-]{5,16}$');

  Future<String> mpdXml(Map<String, dynamic> info) {
    final videoId = '${info['id']}';
    final pending = _mpdTask[videoId];
    if (pending != null) return pending;
    final task = getMpdXml(info);
    _mpdTask[videoId] = task;
    unawaited(_rememberMpd(videoId, task));
    return task;
  }

  Future<void> _rememberMpd(String videoId, Future<String> task) async {
    try {
      _mpdXml[videoId] = await task;
    } catch (_) {
      _mpdTask.remove(videoId);
    }
  }

  Future<String> getMpdXml(Map<String, dynamic> info) async {
    final videoId = '${info['id']}';
    final cached = _mpdXml[videoId];
    if (cached != null) return cached;
    if (!_videoIdReg.hasMatch(videoId)) {
      throw Exception('无效的视频编号');
    }
    final durationInt = _asInt(info['duration']);
    if (durationInt <= 0) {
      throw Exception('暂不支持直播或未知时长的视频');
    }
    final duration = getDuration(info);
    final streams = asStringKeyMap(info['streams']);
    if (streams == null) throw Exception('暂无可用的视频流');
    final text = [
      '<MPD xmlns="urn:mpeg:dash:schema:mpd:2011" profiles="urn:mpeg:dash:profile:isoff-on-demand:2011" minBufferTime="PT2S" mediaPresentationDuration="$duration" type="static"><Period>',
    ];
    final videos = <String>[];
    final audios = <String>[];
    for (final value in [
      selectStream(streams, _videoItags),
      selectStream(streams, _audioItags),
    ]) {
      if (value == null) continue;
      final itag = tryInt(value['itag'])?.toString() ?? '';
      final index = asStringKeyMap(value['indexRange']);
      final indexStart = index == null ? null : tryInt(index['start']);
      final indexEnd = index == null ? null : tryInt(index['end']);
      final type = '${value['type']}'.split(';');
      if (itag.isEmpty ||
          indexStart == null ||
          indexEnd == null ||
          type.length < 2) {
        continue;
      }
      final mime = type[0].trim();
      final codecs = type.sublist(1).join(';').trim();
      if (!codecs.startsWith('codecs=')) continue;
      final len = _asInt(value['len']);
      if (len <= 0) continue;
      final baseurl = 'http://127.0.0.1:${server.port}/$videoId/$itag/';
      final indexUri = '/$videoId/$itag/$indexStart-$indexEnd.ts';
      final bandwidth = 8 * len ~/ durationInt;
      final seg = await getSegment(indexUri, videoId, durationInt, value);
      final item =
          '<Representation id="$itag" bandwidth="$bandwidth" $codecs mimeType="$mime"><BaseURL>$baseurl</BaseURL>${seg.buildXml()}</Representation>';
      if (mime.contains('video')) {
        videos.add(item);
      } else {
        audios.add(item);
      }
    }
    if (videos.isEmpty) {
      throw Exception('暂无可用的视频流');
    }
    text
      ..add('<AdaptationSet segmentAlignment="true">')
      ..add(videos.join())
      ..add('</AdaptationSet>');
    if (audios.isNotEmpty) {
      text
        ..add('<AdaptationSet segmentAlignment="true">')
        ..add(audios.join())
        ..add('</AdaptationSet>');
    }
    text.add('</Period></MPD>');
    return text.join();
  }

  String getMirror(String uri, List<String> mirrorlists) {
    if (mirrorlists.isEmpty) throw Exception('未配置视频解析服务');
    return mirrorlists[(uri.hashCode & 0x7fffffff) % mirrorlists.length];
  }

  Uri buildUrl(String uri, String mirror) {
    final base = Uri.parse(mirror);
    return Uri(
      scheme: base.scheme,
      host: base.host,
      port: base.port,
      path: _joinPath(base.path, uri),
    );
  }

  final _slots = _DownloadSlots(4);
  final _inflight = <String, Future<void>>{};
  final _mirrorById = <String, String>{};
  final _mpdXml = <String, String>{};
  final _mpdTask = <String, Future<String>>{};

  Future<Stream<List<int>>> fetch(String uri) async {
    final cache = FileCacheManager.cache(uri);
    if (await cache.ok) return cache.openRead();

    final running = _inflight[uri];
    if (running != null) {
      await running;
      if (await cache.ok) return cache.openRead();
      throw Exception('分片下载失败');
    }

    final outbound = _Outbound();
    final done = Completer<void>();
    _inflight[uri] = done.future;
    unawaited(done.future.catchError((Object _) {}));
    unawaited(_pipe(uri, cache, outbound, done));
    return outbound.controller.stream;
  }

  Future<void> _pipe(
    String uri,
    FileCache cache,
    _Outbound outbound,
    Completer<void> done,
  ) async {
    var acquired = false;
    try {
      await _slots.acquire();
      acquired = true;
      var mirrorList = [...mirrors];
      var attempt = 0;
      Object? lastError;
      StackTrace? lastStack;
      while (attempt <= retry) {
        if (mirrorList.isEmpty) mirrorList = [...mirrors];
        final mirror = getMirror(uri, mirrorList);
        var forwarded = false;
        try {
          final body = await get(buildUrl(uri, mirror));
          await cache.writeFromStream(body, (chunk) async {
            forwarded = true;
            await outbound.send(chunk);
          });
          if (!done.isCompleted) done.complete();
          return;
        } catch (e, st) {
          lastError = e;
          lastStack = st;
          if (forwarded) break;
          attempt++;
          mirrorList.remove(mirror);
        }
      }
      final error = lastError ?? Exception('分片下载失败');
      final stack = lastStack ?? StackTrace.current;
      if (!done.isCompleted) done.completeError(error, stack);
      if (!outbound.cancelled && !outbound.controller.isClosed) {
        outbound.controller.addError(error, stack);
      }
    } finally {
      if (acquired) _slots.release();
      _inflight.remove(uri);
      if (!outbound.controller.isClosed) await outbound.controller.close();
    }
  }

  Future<Stream<List<int>>> get(Uri uri) async {
    const headerTimeout = Duration(seconds: 12);
    const bodyIdle = Duration(seconds: 20);
    final req = await client.getUrl(uri);
    final HttpClientResponse res;
    try {
      res = await req.close().timeout(headerTimeout);
    } on TimeoutException {
      req.abort();
      rethrow;
    }
    if (res.statusCode != HttpStatus.ok) {
      await res.drain<void>();
      throw Exception('request $uri error, status ${res.statusCode}');
    }
    return res.timeout(bodyIdle);
  }

  Uri buildInfoUrl(String id, String mirror) {
    final base = Uri.parse(mirror);
    return Uri(
      scheme: base.scheme,
      host: base.host,
      port: base.port,
      path: _joinPath(base.path, '$id.json'),
    );
  }

  Future<Map<String, dynamic>> videoinfo(String id) async {
    final v = cache.get<Map<String, dynamic>>(id);
    if (v != null) return v;
    final mirrorList = [...mirrors];
    if (mirrorList.length < retry) mirrorList.addAll(mirrors);
    Object? lastError;
    for (final item in mirrorList) {
      try {
        final s = await getvinfo(buildInfoUrl(id, item));
        _mirrorById[id] = item;
        cache.set(id, s);
        return s;
      } catch (e) {
        lastError = e;
      }
    }
    throw lastError ?? Exception('videoinfo failed: $id');
  }

  Future<String> mirrorFor(String id) async {
    final known = _mirrorById[id];
    if (known != null) return known;
    try {
      await videoinfo(id);
    } catch (_) {}
    final after = _mirrorById[id];
    if (after != null) return after;
    Object? lastError;
    for (final item in mirrors) {
      try {
        final body = await get(buildInfoUrl(id, item));
        await body.drain<void>();
        _mirrorById[id] = item;
        return item;
      } catch (e) {
        lastError = e;
      }
    }
    throw lastError ?? Exception('未找到可用的视频解析服务');
  }

  Future<Map<String, dynamic>> getvinfo(Uri uri) async {
    final res = await get(uri);
    return jsonDecode(await res.transform(utf8.decoder).join())
        as Map<String, dynamic>;
  }

  Future<Segment> getSegment(
    String indexRange,
    String videoId,
    int durationInt,
    Map<String, dynamic> itagItem,
  ) async {
    final key = '$videoId:${itagItem['itag']}';
    final v = cache.get<Segment>(key);
    if (v != null) return v;
    final res = await fetch(indexRange);
    final builder = BytesBuilder(copy: false);
    await for (final chunk in res) {
      builder.add(chunk);
    }
    final buffer = builder.takeBytes();
    final ss = Segment(buffer, durationInt, itagItem);
    if (ss.infoList.isEmpty) {
      throw Exception('媒体索引解析失败: $videoId itag ${itagItem['itag']}');
    }
    cache.set(key, ss);
    return ss;
  }
}

class LocalStreamProxy {
  LocalStreamProxy._();
  static final instance = LocalStreamProxy._();

  _CacheService? _service;
  int port = 0;

  Future<String> mpdUrl(String videoId) async {
    await _ensure();
    final info = await _service!.videoinfo(videoId);
    await _service!.mpdXml(info);
    return 'http://127.0.0.1:$port/$videoId.mpd';
  }

  Future<String> remoteWebm(String videoId, {required String prefer}) async {
    await _ensure();
    final mirror = await _service!.mirrorFor(videoId);
    final base = mirror.endsWith('/') ? mirror : '$mirror/';
    return '$base$videoId.webm?prefer=$prefer';
  }

  Future<void> reset() async {
    final old = _service;
    _service = null;
    _ready = null;
    port = 0;
    if (old != null) await old.close();
  }

  Completer<void>? _ready;

  Future<void> _ensure() async {
    if (_service != null) return;
    if (_ready != null) return _ready!.future;
    final c = Completer<void>();
    _ready = c;
    try {
      final bases = streambase.split(';').where((e) => e.isNotEmpty).toList();
      if (bases.isEmpty) {
        throw Exception('未配置视频解析服务');
      }
      final service = _CacheService(bases);
      port = await service.start();
      unawaited(service.listen());
      _service = service;
      c.complete();
    } catch (e, st) {
      _ready = null;
      c.completeError(e, st);
      rethrow;
    }
  }
}

class _Outbound {
  _Outbound() {
    controller = StreamController<List<int>>(
      onPause: () => _paused = true,
      onResume: () {
        _paused = false;
        final waiter = _resume;
        _resume = null;
        if (waiter != null && !waiter.isCompleted) waiter.complete();
      },
      onCancel: () {
        cancelled = true;
        final waiter = _resume;
        _resume = null;
        if (waiter != null && !waiter.isCompleted) waiter.complete();
      },
    );
  }

  late final StreamController<List<int>> controller;
  var cancelled = false;
  var _paused = false;
  Completer<void>? _resume;

  Future<void> send(List<int> chunk) async {
    if (cancelled || controller.isClosed) return;
    controller.add(chunk);
    if (!_paused) return;
    final waiter = _resume ??= Completer<void>();
    await waiter.future;
  }
}

class _DownloadSlots {
  _DownloadSlots(this.max);
  final int max;
  var _used = 0;
  final _waiters = <Completer<void>>[];

  Future<void> acquire() {
    if (_used < max) {
      _used++;
      return Future.value();
    }
    final waiter = Completer<void>();
    _waiters.add(waiter);
    return waiter.future;
  }

  void release() {
    if (_waiters.isNotEmpty) {
      _waiters.removeAt(0).complete();
      return;
    }
    if (_used > 0) _used--;
  }
}
