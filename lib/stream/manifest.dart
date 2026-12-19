import 'segment.dart';

const _videoItags = ['247', '244', '136', '135'];
const _audioItags = ['251', '140', '250', '249', '600', '599'];
final _videoId = RegExp(r'^[\w-]{5,16}$');

void validateVideoId(String id) {
  if (!_videoId.hasMatch(id)) throw const FormatException('无效的视频编号');
}

typedef SegmentLoader = Future<Segment> Function(String path, MediaTrack track);

Future<String> buildManifest(
  Map<String, dynamic> info, {
  required int port,
  required SegmentLoader loadSegment,
}) async {
  final id = '${info['id']}';
  validateVideoId(id);
  final duration = tryInt(info['duration']) ?? 0;
  if (duration <= 0) throw Exception('暂不支持直播或未知时长的视频');
  final streams = asStringKeyMap(info['streams']);
  if (streams == null) throw Exception('暂无可用的视频流');

  Future<String?> representation(MediaTrack track) async {
    final path = '/$id/${track.itag}/';
    final index = track.index;
    try {
      final segment = await loadSegment(
        '$path${index.start}-${index.end}.ts',
        track,
      );
      final bandwidth = 8 * track.length ~/ duration;
      return '<Representation id="${track.itag}" bandwidth="$bandwidth" '
          'codecs="${track.codecs}" mimeType="${track.mime}">'
          '<BaseURL>http://127.0.0.1:$port$path</BaseURL>'
          '${segment.buildXml(duration)}</Representation>';
    } catch (_) {
      // An unavailable or corrupt index invalidates only this representation.
      return null;
    }
  }

  final groups = <String, List<MediaTrack>>{};
  for (final track in MediaTrack.candidates(
    streams,
    _videoItags,
    kind: 'video',
  )) {
    (groups[track.mime] ??= []).add(track);
  }
  if (groups.isEmpty) throw Exception('暂无可用的视频流');

  Future<String> videoSet() async {
    // Keep qualities of one container together. Fall back only if all fail.
    for (final group in groups.values) {
      final results = await Future.wait(group.map(representation));
      final videos = results.nonNulls.join();
      if (videos.isNotEmpty) return videos;
    }
    return '';
  }

  Future<String> audioSet() async {
    for (final track in MediaTrack.candidates(
      streams,
      _audioItags,
      kind: 'audio',
    )) {
      final audio = await representation(track);
      if (audio != null) return audio;
    }
    return '';
  }

  final (video, audio) = await (videoSet(), audioSet()).wait;
  if (video.isEmpty) throw Exception('暂无可用的视频流');
  return '<MPD xmlns="urn:mpeg:dash:schema:mpd:2011" '
      'profiles="urn:mpeg:dash:profile:isoff-on-demand:2011" '
      'minBufferTime="PT2S" mediaPresentationDuration="PT${duration}S" type="static">'
      '<Period><AdaptationSet segmentAlignment="true">$video</AdaptationSet>'
      '${audio.isEmpty ? '' : '<AdaptationSet segmentAlignment="true">$audio</AdaptationSet>'}'
      '</Period></MPD>';
}
