import 'package:material_ui/material_ui.dart';

import '../../api/index.dart';
import '../../model/video.dart';
import 'video_grid.dart';

class RelatedVideos extends StatefulWidget {
  const RelatedVideos(this.videoId, {super.key});
  final String videoId;

  @override
  State<RelatedVideos> createState() => _RelatedVideosState();
}

class _RelatedVideosState extends State<RelatedVideos> {
  late Future<PageData> _future = _load();

  Future<PageData> _load() =>
      api.relatedVideo(relatedToVideoId: widget.videoId);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PageData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return SliverToBoxAdapter(
            child: TextButton(
              onPressed: () => setState(() {
                _future = _load();
              }),
              child: const Text('加载失败，点击重试'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const SliverToBoxAdapter(
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final items = snapshot.data!.items;
        return SliverList.builder(
          itemCount: items.length,
          itemBuilder: (context, index) =>
              buildSingleVideoItem(context, items[index]),
        );
      },
    );
  }
}
