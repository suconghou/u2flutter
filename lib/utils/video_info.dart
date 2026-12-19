import '../api/config.dart';

const defaultCoverAsset = 'images/default.png';

int? _toInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.isFinite ? v.toInt() : null;
  if (v is String) return int.tryParse(v);
  return null;
}

String _str(dynamic v) => v is String ? v : '';

Map<dynamic, dynamic>? _map(dynamic v) => v is Map ? v : null;

Map<dynamic, dynamic>? _section(Object? item, String name) =>
    item is Map ? _map(item[name]) : null;

String videoCover(Object item) {
  final id = getVideoId(item);
  return id.isEmpty ? defaultCoverAsset : '$defaultStreamBase$id.jpg';
}

String videoCover2(Object item) {
  final id = getVideoId(item);
  return id.isEmpty
      ? defaultCoverAsset
      : 'https://r.suconghou.cn/video/$id.jpg';
}

String getVideoTitle(dynamic item) => _str(_section(item, 'snippet')?['title']);

String getVideoDesc(dynamic item) =>
    _str(_section(item, 'snippet')?['description']);

String getVideoId(dynamic item) {
  if (item is! Map) return '';
  if (item['kind'] == 'youtube#playlist') return _playlistVideoId(item);
  final c = _section(item, 'contentDetails');
  if (c != null && c['videoId'] is String) return c['videoId'] as String;
  final v = item['id'];
  if (v is String) return v;
  if (v is Map) return _str(v['videoId']);
  return '';
}

String _playlistVideoId(dynamic item) {
  final t = _map(_section(item, 'snippet')?['thumbnails']);
  if (t == null) return '';
  final w =
      _map(t['default']) ??
      _map(t['standard']) ??
      _map(t['medium']) ??
      _map(t['high']);
  final u = _str(w?['url']);
  return RegExp(r'/([\w\-]{6,12})/').firstMatch(u)?.group(1) ?? '';
}

String getChannelId(dynamic item) =>
    _str(_section(item, 'snippet')?['channelId']);

String getChannelTitle(dynamic item) =>
    _str(_section(item, 'snippet')?['channelTitle']);

String _fmtCount(int n, String unit) {
  if (n < 1) return '';
  if (n > 1e8) return '${(n / 1e8).toStringAsFixed(2)}亿$unit';
  if (n > 1e4) return '${(n / 1e4).toStringAsFixed(1)}万$unit';
  return '$n$unit';
}

String viewCount(dynamic item) {
  final n = _toInt(_section(item, 'statistics')?['viewCount']);
  if (n == null) return '';
  return _fmtCount(n, '观看');
}

String pubAt(dynamic item) {
  final raw = _section(item, 'snippet')?['publishedAt'];
  if (raw is! String || raw.isEmpty) return '';
  final published = DateTime.tryParse(raw);
  if (published == null) return '';
  final d = DateTime.now().difference(published).inSeconds;
  const units = [
    (31536000, '年'),
    (2592000, '个月'),
    (604800, '星期'),
    (86400, '天'),
    (3600, '小时'),
    (60, '分钟'),
    (1, '秒'),
  ];
  for (final (t, e) in units) {
    final c = d ~/ t;
    if (c > 0) return '$c$e前';
  }
  return '刚刚';
}

final _durationPattern = RegExp(
  r'^P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)(?:\.\d+)?S)?)?$',
);

String duration(dynamic item) {
  final raw = _section(item, 'contentDetails')?['duration'];
  if (raw is! String) return '';
  if (raw == 'P0D') return '直播';
  final match = _durationPattern.firstMatch(raw);
  if (match == null || match.groups([1, 2, 3, 4]).every((v) => v == null)) {
    return '';
  }
  int part(int index) => int.tryParse(match.group(index) ?? '') ?? 0;
  final time = Duration(
    days: part(1),
    hours: part(2),
    minutes: part(3),
    seconds: part(4),
  );
  return [
    if (time.inHours > 0) time.inHours,
    time.inMinutes % 60,
    time.inSeconds % 60,
  ].map((v) => v.toString().padLeft(2, '0')).join(':');
}

String getSubscriberCount(dynamic item) {
  final n = _toInt(_section(item, 'statistics')?['subscriberCount']);
  if (n == null) return '';
  return _fmtCount(n, '订阅者');
}

String getVideoCount(dynamic item) {
  final n = _toInt(_section(item, 'statistics')?['videoCount']) ?? 0;
  return '$n个视频';
}

String getChannelUploadId(dynamic item) => _str(
  _map(_section(item, 'contentDetails')?['relatedPlaylists'])?['uploads'],
);

String getChannelFavoriteId(dynamic item) => _str(
  _map(_section(item, 'contentDetails')?['relatedPlaylists'])?['favorites'],
);
