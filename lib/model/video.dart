typedef VideoItem = Map<String, dynamic>;

class PageData {
  const PageData(this.items, [this.nextPageToken = '']);

  factory PageData.fromJson(Object? data) {
    if (data is! Map || data['items'] is! List) {
      throw const FormatException('内容服务返回了无效数据');
    }
    final token = data['nextPageToken'];
    return PageData(
      (data['items'] as List).whereType<VideoItem>().toList(growable: false),
      token is String ? token : '',
    );
  }

  final List<VideoItem> items;
  final String nextPageToken;
}
