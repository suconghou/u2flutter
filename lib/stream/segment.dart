import 'package:mediaindex_dart/mediaindex.dart';

int? tryInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v == null) return null;
  return int.tryParse(v.toString());
}

Map<String, dynamic>? asStringKeyMap(dynamic v) {
  if (v is Map<String, dynamic>) return v;
  if (v is Map) return v.map((key, value) => MapEntry('$key', value));
  return null;
}

bool validByteRange(Map<String, dynamic>? range) {
  if (range == null) return false;
  final start = tryInt(range['start']);
  final end = tryInt(range['end']);
  return start != null && end != null && start >= 0 && end >= start;
}

Map<String, dynamic>? selectStream(
  Map<String, dynamic> streams,
  List<String> prefers,
) {
  for (final itag in prefers) {
    final item = asStringKeyMap(streams[itag]);
    if (item == null) continue;
    final len = tryInt(item['len']);
    final type = item['type'];
    if (len == null || len <= 0 || type is! String || !type.contains(';')) {
      continue;
    }
    if (!validByteRange(asStringKeyMap(item['initRange']))) continue;
    if (!validByteRange(asStringKeyMap(item['indexRange']))) continue;
    return item;
  }
  return null;
}

class Segment {
  Segment(this.buffer, this.durationInt, this.itagItem)
    : itag = '${itagItem['itag']}',
      type = '${itagItem['type'] ?? ''}' {
    final index = asStringKeyMap(itagItem['indexRange']);
    final indexEndOffset = index == null ? null : tryInt(index['end']);
    final totalSize = tryInt(itagItem['len']);
    if (indexEndOffset == null || totalSize == null || totalSize <= 0) {
      throw Exception('无效的媒体索引');
    }
    infoList = mediaindex(
      buffer,
      indexEndOffset,
      totalSize,
    ).parse(type.contains('webm'));
    if (infoList.isEmpty || infoList.any((item) => item.length < 2)) {
      throw Exception('媒体索引解析失败');
    }
  }

  final List<int> buffer;
  final int durationInt;
  final Map<String, dynamic> itagItem;
  final String itag;
  final String type;
  late final List<List<int>> infoList;

  String buildXml() {
    final init = asStringKeyMap(itagItem['initRange']);
    final start = init == null ? null : tryInt(init['start']);
    final end = init == null ? null : tryInt(init['end']);
    if (start == null || end == null || infoList.isEmpty) {
      throw Exception('无效的初始化分片');
    }
    var durationMs = (durationInt * 1000 / infoList.length).round();
    if (durationMs < 1) durationMs = 1;
    final text = [
      '<SegmentList timescale="1000" duration="$durationMs">',
      '<Initialization sourceURL="$start-$end.ts"/>',
    ];
    for (final item in infoList) {
      text.add('<SegmentURL media="${item[0]}-${item[1] - 1}.ts"/>');
    }
    text.add('</SegmentList>');
    return text.join();
  }
}
