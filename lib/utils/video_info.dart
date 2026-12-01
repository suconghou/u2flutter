const defaultCoverAsset = 'images/default.png';
const defaultCoverBase = 'http://43.172.68.245/stream/video/';

int? _toInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

String _str(dynamic v) => v is String ? v : '';

Map<dynamic, dynamic>? _map(dynamic v) => v is Map ? v : null;

String videoCover(Object item) {
  final id = getVideoId(item);
  return id.isEmpty ? defaultCoverAsset : '$defaultCoverBase$id.jpg';
}

String videoCover2(Object item) {
  final id = getVideoId(item);
  return id.isEmpty
      ? defaultCoverAsset
      : 'https://r.suconghou.cn/video/$id.jpg';
}

String getVideoTitle(dynamic item) => _str(_map(item['snippet'])?['title']);

String getVideoDesc(dynamic item) =>
    _str(_map(item['snippet'])?['description']);

String getVideoId(dynamic item) {
  if (item is! Map) return '';
  if (item['kind'] == 'youtube#playlist') return _playlistVideoId(item);
  final c = _map(item['contentDetails']);
  if (c != null && c['videoId'] is String) return c['videoId'] as String;
  final v = item['id'];
  if (v is String) return v;
  if (v is Map) return _str(v['videoId']);
  return '';
}

String _playlistVideoId(dynamic item) {
  final t = _map(_map(item['snippet'])?['thumbnails']);
  if (t == null) return '';
  final w =
      _map(t['default']) ??
      _map(t['standard']) ??
      _map(t['medium']) ??
      _map(t['high']);
  final u = _str(w?['url']);
  return RegExp(r'/([\w\-]{6,12})/').firstMatch(u)?.group(1) ?? '';
}

String getChannelId(dynamic item) => _str(_map(item['snippet'])?['channelId']);

String getChannelTitle(dynamic item) =>
    _str(_map(item['snippet'])?['channelTitle']);

String _fmtCount(int n, String unit) {
  if (n < 1) return '';
  if (n > 1e8) return '${(n / 1e8).toStringAsFixed(2)}亿$unit';
  if (n > 1e4) return '${(n / 1e4).toStringAsFixed(1)}万$unit';
  return '$n$unit';
}

String viewCount(dynamic item) {
  final n = _toInt(_map(item['statistics'])?['viewCount']);
  if (n == null) return '';
  return _fmtCount(n, '观看');
}

String pubAt(dynamic item) {
  final raw = _map(item['snippet'])?['publishedAt'];
  if (raw is! String || raw.isEmpty) return '';
  final n = DateTime.tryParse(raw)?.millisecondsSinceEpoch ?? 0;
  final d = (DateTime.now().millisecondsSinceEpoch - n) / 1e3;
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
    final c = (d / t).floor();
    if (c > 0) return '$c$e前';
  }
  return '刚刚';
}

String duration(dynamic item) {
  final t = _map(item['contentDetails'])?['duration']?.toString();
  if (t == null) return '';
  if (t == 'P0D') return '直播';
  final g1 = RegExp(r'PT(\d+)S$').firstMatch(t);
  if (g1 != null) {
    final g = g1.group(1)!;
    return g.length == 1 ? '00:0$g' : '00:$g';
  }
  final g2 = RegExp(r'PT(\d+)M$').firstMatch(t);
  if (g2 != null) {
    final g = g2.group(1)!;
    return g.length == 1 ? '0$g:00' : '$g:00';
  }
  final g3 = RegExp(r'PT(\d+)H(\d+)M$').firstMatch(t);
  if (g3 != null) {
    final h = g3.group(1)!;
    final m = g3.group(2)!;
    return '${h.padLeft(2, '0')}:${m.padLeft(2, '0')}:00';
  }
  return RegExp(r'\d+')
      .allMatches(t)
      .map((e) => e.group(0)!.padLeft(2, '0'))
      .join(':');
}

String getSubscriberCount(dynamic item) {
  final n = _toInt(_map(item['statistics'])?['subscriberCount']);
  if (n == null) return '';
  return _fmtCount(n, '订阅者');
}

String getVideoCount(dynamic item) {
  final n = _toInt(_map(item['statistics'])?['videoCount']) ?? 0;
  return '$n个视频';
}

String getChannelUploadId(dynamic item) =>
    _str(_map(_map(item['contentDetails'])?['relatedPlaylists'])?['uploads']);

String getChannelFavoriteId(dynamic item) =>
    _str(_map(_map(item['contentDetails'])?['relatedPlaylists'])?['favorites']);
