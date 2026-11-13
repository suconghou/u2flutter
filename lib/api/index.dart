import 'dart:convert';
import 'dart:io';

import '../utils/cache.dart';
import '../utils/store.dart';

const _defaultApi = 'https://r.suconghou.cn/video/api/v3/';
const _defaultStream =
    'https://v.173aft.com/video/;https://u2worker.deno.dev/video/';

late Uri _base;
String streambase = _defaultStream;
bool _ready = false;

class _DataApi {
  _DataApi([int timeout = 15]) {
    client.connectionTimeout = Duration(seconds: timeout);
    client.userAgent = 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_6) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/14.0 Safari/605.1.15';
  }

  final client = HttpClient();
  final cache = CacheManager();

  Future<Uri> initBaseUrl() async {
    final baseUrl = (await Store.getString(PrefKeys.baseUrl))?.trim();
    final apiBase = (baseUrl == null || baseUrl.isEmpty)
        ? _defaultApi
        : baseUrl;
    _base = Uri.parse(apiBase.endsWith('/') ? apiBase : '$apiBase/');
    final sbase = (await Store.getString(PrefKeys.videoUrl))?.trim();
    streambase = sbase != null && sbase.isNotEmpty
        ? sbase
              .split(';')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .map((e) => e.endsWith('/') ? e : '$e/')
              .join(';')
        : _defaultStream;
    _ready = true;
    return _base;
  }

  Future<void> reloadConfig() async {
    _ready = false;
    cache.clear();
    await initBaseUrl();
  }

  Future<dynamic> mostPopularVideos({
    String regionCode = 'HK',
    int videoCategoryId = 1,
    int maxResults = 30,
  }) => get('videos', {
    'chart': 'mostPopular',
    'maxResults': '$maxResults',
    'regionCode': regionCode,
    'videoCategoryId': '$videoCategoryId',
  });

  Future<dynamic> videoInfo(String id) => get('videos', {'id': id});

  Future<dynamic> search({
    String q = '',
    String pageToken = '',
    String channelId = '',
    String regionCode = '',
    String type = 'video',
    int maxResults = 20,
  }) => get('search', {
    'q': q,
    'type': type,
    'order': q.isNotEmpty ? 'viewCount' : '',
    'channelId': channelId,
    'regionCode': regionCode,
    'pageToken': pageToken,
    'maxResults': '$maxResults',
  });

  Future<dynamic> relatedVideo({
    String relatedToVideoId = '',
    String pageToken = '',
    String type = 'video',
    int maxResults = 30,
  }) => get('search', {
    'type': type,
    'relatedToVideoId': relatedToVideoId,
    'pageToken': pageToken,
    'maxResults': '$maxResults',
  });

  Future<dynamic> channels(String id) => get('channels', {'id': id});

  Future<dynamic> playlistsInChannel({
    String channelId = '',
    String pageToken = '',
    int maxResults = 20,
  }) => get('playlists', {
    'channelId': channelId,
    'maxResults': '$maxResults',
    'pageToken': pageToken,
  });

  Future<dynamic> playlistItems({
    String playlistId = '',
    String pageToken = '',
    int maxResults = 30,
  }) => get('playlistItems', {
    'playlistId': playlistId,
    'maxResults': '$maxResults',
    'pageToken': pageToken,
  });

  Future<Uri> buildUrl(String uri, Map<String, dynamic> params) async {
    if (!_ready) await initBaseUrl();
    params.removeWhere((key, value) => value == null || '$value'.isEmpty);
    return Uri(
      scheme: _base.scheme,
      host: _base.host,
      port: _base.port,
      path: '${_trimSlash(_base.path)}/$uri',
      queryParameters: params.map((k, v) => MapEntry(k, '$v')),
    );
  }

  Future<dynamic> get(String uri, Map<String, Object> params) async {
    final target = await buildUrl(uri, params);
    final key = target.toString();
    final cached = cache.get(key);
    if (cached != null) return cached;
    const timeout = Duration(seconds: 15);
    final req = await client.getUrl(target);
    final res = await req.close().timeout(timeout);
    if (res.statusCode != HttpStatus.ok) {
      await res.drain<void>();
      throw Exception('request $uri error, status ${res.statusCode}');
    }
    final body = await res.transform(utf8.decoder).join().timeout(timeout);
    final data = jsonDecode(body);
    cache.set(key, data);
    return data;
  }
}

final api = _DataApi();

String _trimSlash(String path) {
  if (path.isEmpty) return '';
  var p = path;
  while (p.endsWith('/')) {
    p = p.substring(0, p.length - 1);
  }
  return p;
}
