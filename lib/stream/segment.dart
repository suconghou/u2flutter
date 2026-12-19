import 'dart:io';

import 'package:mediaindex_dart/mediaindex.dart';

int? tryInt(Object? value) => switch (value) {
  int n => n,
  num n when n.isFinite => n.toInt(),
  String s => int.tryParse(s),
  _ => null,
};

Map<String, dynamic>? asStringKeyMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.map((key, item) => MapEntry('$key', item));
  return null;
}

typedef ByteRange = ({int start, int end});

ByteRange? _range(Object? raw, int? length) {
  final range = asStringKeyMap(raw);
  final start = tryInt(range?['start']);
  final end = tryInt(range?['end']);
  if (start == null || end == null || start < 0 || end < start) return null;
  if (length != null && end >= length) return null;
  return (start: start, end: end);
}

bool validByteRange(Map<String, dynamic>? range, {int? length}) =>
    _range(range, length) != null;

class MediaTrack {
  const MediaTrack._(
    this.itag,
    this.length,
    this.init,
    this.index,
    this.mime,
    this.codecs,
  );

  final String itag;
  final int length;
  final ByteRange init;
  final ByteRange index;
  final String mime;
  final String codecs;
  static final _codec = RegExp(r'^[\w.-]+(?:,\s*[\w.-]+)*$');

  static Iterable<MediaTrack> candidates(
    Map<String, dynamic> streams,
    List<String> preferences, {
    String? kind,
  }) sync* {
    for (final itag in preferences) {
      final stream = asStringKeyMap(streams[itag]);
      if (stream == null || tryInt(stream['itag'])?.toString() != itag) {
        continue;
      }
      final length = tryInt(stream['len']);
      final rawType = stream['type'];
      if (length == null || length <= 0 || rawType is! String) continue;
      final init = _range(stream['initRange'], length);
      final index = _range(stream['indexRange'], length);
      if (init == null || index == null) continue;
      final ContentType type;
      try {
        type = ContentType.parse(rawType);
      } on FormatException {
        continue;
      } on HttpException {
        continue;
      }
      final codecs = type.parameters['codecs'];
      if ((kind != null && type.primaryType != kind) ||
          (type.subType != 'webm' && type.subType != 'mp4') ||
          codecs == null ||
          !_codec.hasMatch(codecs)) {
        continue;
      }
      yield MediaTrack._(itag, length, init, index, type.mimeType, codecs);
    }
  }
}

Map<String, dynamic>? selectStream(
  Map<String, dynamic> streams,
  List<String> prefers,
) {
  final track = MediaTrack.candidates(streams, prefers).firstOrNull;
  return track == null ? null : asStringKeyMap(streams[track.itag]);
}

List<Map<String, dynamic>> selectStreams(
  Map<String, dynamic> streams,
  List<String> prefers,
) => [
  for (final track in MediaTrack.candidates(streams, prefers))
    asStringKeyMap(streams[track.itag])!,
];

class Segment {
  Segment(List<int> buffer, this.track)
    : _ranges = mediaindex(
        buffer,
        track.index.end,
        track.length,
      ).parse(track.mime.endsWith('/webm')) {
    if (_ranges.isEmpty ||
        _ranges.any(
          (item) =>
              item.length < 2 ||
              item[0] < 0 ||
              item[1] <= item[0] ||
              item[1] > track.length,
        )) {
      throw const FormatException('媒体索引解析失败');
    }
  }

  final MediaTrack track;
  final List<List<int>> _ranges;

  String buildXml(int duration) {
    final durationMs = (duration * 1000 / _ranges.length).round();
    final text = StringBuffer()
      ..write(
        '<SegmentList timescale="1000" duration="${durationMs < 1 ? 1 : durationMs}">',
      )
      ..write(
        '<Initialization sourceURL="${track.init.start}-${track.init.end}.ts"/>',
      );
    for (final range in _ranges) {
      text.write('<SegmentURL media="${range[0]}-${range[1] - 1}.ts"/>');
    }
    return (text..write('</SegmentList>')).toString();
  }
}
