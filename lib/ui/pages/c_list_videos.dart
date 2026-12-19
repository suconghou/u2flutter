import 'package:material_ui/material_ui.dart';

import '../../api/index.dart';
import '../../model/video.dart';
import '../../utils/video_info.dart';
import '../widgets/video_grid.dart';
import 'paged_state.dart';

class CListVideos extends StatelessWidget {
  const CListVideos({super.key});

  @override
  Widget build(BuildContext context) {
    final item = ModalRoute.of(context)?.settings.arguments;
    final playlistId = item is Map ? '${item['id'] ?? ''}' : '';
    return Scaffold(
      appBar: AppBar(title: Text(getVideoTitle(item))),
      body: VideosList(playlistId),
    );
  }
}

class VideosList extends StatefulWidget {
  const VideosList(this.playlistId, {super.key});
  final String playlistId;

  @override
  State<VideosList> createState() => _VideosListState();
}

class _VideosListState extends State<VideosList> with PagedListMixin {
  @override
  Future<PageData> fetchPage(String pageToken, {required bool refresh}) =>
      api.playlistItems(
        playlistId: widget.playlistId,
        pageToken: pageToken,
        refresh: refresh,
      );

  @override
  Widget build(BuildContext context) => pagedBody(sliverBuilder: VideoGrid.new);
}
