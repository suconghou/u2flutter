import 'package:material_ui/material_ui.dart';

import '../../api/index.dart';
import '../../utils/video_info.dart';
import '../widgets/video_grid.dart';
import '../widgets/async_body.dart';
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
  Future<dynamic> fetchPage(String pageToken) =>
      api.playlistItems(playlistId: widget.playlistId, pageToken: pageToken);

  @override
  Widget build(BuildContext context) {
    return AsyncBody(
      future: firstLoad,
      onRetry: () => setState(() => firstLoad = refresh()),
      builder: (_) => pagedBody(child: VideoGridWidget(items, primary: false)),
    );
  }
}
