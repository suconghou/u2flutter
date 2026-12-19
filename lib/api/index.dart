import '../model/video.dart';
import '../utils/cache.dart';
import 'config.dart';
import 'http_client.dart';

export 'config.dart';

final api = _DataApi();

class _DataApi {
  final _client = createHttpClient();
  final _cache = AsyncCache<PageData>();
  Future<ServiceConfig>? _config;

  Future<ServiceConfig> get config async {
    final current = _config ??= ServiceConfig.load();
    try {
      return await current;
    } catch (_) {
      if (identical(_config, current)) _config = null;
      rethrow;
    }
  }

  Future<void> reloadConfig() async {
    final next = await ServiceConfig.load();
    _config = Future.value(next);
    _cache.clear();
  }

  Future<PageData> mostPopularVideos({
    String regionCode = 'HK',
    int videoCategoryId = 1,
    int maxResults = 30,
    bool refresh = false,
  }) => _get('videos', {
    'chart': 'mostPopular',
    'maxResults': '$maxResults',
    'regionCode': regionCode,
    'videoCategoryId': '$videoCategoryId',
  }, refresh: refresh);

  Future<PageData> videoInfo(String id) => _get('videos', {'id': id});

  Future<PageData> search({
    String q = '',
    String pageToken = '',
    String channelId = '',
    String regionCode = '',
    String type = 'video',
    int maxResults = 20,
    bool refresh = false,
  }) => _get('search', {
    'q': q,
    'type': type,
    'order': q.isNotEmpty ? 'viewCount' : '',
    'channelId': channelId,
    'regionCode': regionCode,
    'pageToken': pageToken,
    'maxResults': '$maxResults',
  }, refresh: refresh);

  Future<PageData> relatedVideo({
    String relatedToVideoId = '',
    String pageToken = '',
    String type = 'video',
    int maxResults = 30,
  }) => _get('search', {
    'type': type,
    'relatedToVideoId': relatedToVideoId,
    'pageToken': pageToken,
    'maxResults': '$maxResults',
  });

  Future<PageData> channels(String id) => _get('channels', {'id': id});

  Future<PageData> playlistsInChannel({
    String channelId = '',
    String pageToken = '',
    int maxResults = 20,
    bool refresh = false,
  }) => _get('playlists', {
    'channelId': channelId,
    'maxResults': '$maxResults',
    'pageToken': pageToken,
  }, refresh: refresh);

  Future<PageData> playlistItems({
    String playlistId = '',
    String pageToken = '',
    int maxResults = 30,
    bool refresh = false,
  }) => _get('playlistItems', {
    'playlistId': playlistId,
    'maxResults': '$maxResults',
    'pageToken': pageToken,
  }, refresh: refresh);

  Future<PageData> _get(
    String path,
    Map<String, String> params, {
    bool refresh = false,
  }) async {
    final target = serviceUrl((await config).apiBase, path, {
      for (final entry in params.entries)
        if (entry.value.isNotEmpty) entry.key: entry.value,
    });
    return _cache.get(
      target.toString(),
      () async => PageData.fromJson(await getJson(_client, target)),
      refresh: refresh,
    );
  }
}
