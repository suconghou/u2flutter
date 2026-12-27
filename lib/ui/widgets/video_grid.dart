import 'package:material_ui/material_ui.dart';

import '../../model/video.dart';
import '../../utils/video_info.dart';
import '../tv/tv.dart';
import '../tv/video_grid.dart';
import 'img_loader.dart';

class VideoGrid extends StatelessWidget {
  const VideoGrid(this.items, {super.key});
  final List<VideoItem> items;

  @override
  Widget build(BuildContext context) {
    if (TvScope.of(context)) return TvVideoGrid(items);
    final font = MediaQuery.textScalerOf(context).scale(12);
    return SliverPadding(
      padding: const EdgeInsets.all(10),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          const spacing = 10.0;
          final width = (constraints.crossAxisExtent - spacing) / 2;
          // 16:9 cover, two title lines, channel, statistics and padding.
          final height = width * 9 / 16 + 4.2 * font + 24;
          return SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: spacing,
              mainAxisExtent: height,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) => _GridTile(items[index]),
          );
        },
      ),
    );
  }
}

class _GridTile extends StatelessWidget {
  const _GridTile(this.item);
  final VideoItem item;

  @override
  Widget build(BuildContext context) {
    final title = getVideoTitle(item);
    if (title.isEmpty) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    final dur = duration(item);
    final font = MediaQuery.textScalerOf(context).scale(12);
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/play', arguments: item),
      child: ColoredBox(
        color: cs.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: imgShow(videoCover(item), videoCover2(item)),
                ),
                if (dur.isNotEmpty)
                  Positioned(
                    bottom: 5,
                    right: 5,
                    child: Container(
                      color: Colors.black,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      child: Text(
                        dur,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(5, 5, 5, 0),
              child: SizedBox(
                height: font * 2.2 + 2,
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    height: 1.1,
                    fontSize: 12,
                    color: cs.onSurface,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(5),
              child: _ChannelLink(item),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: VideoMetadata(item),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChannelLink extends StatelessWidget {
  const _ChannelLink(this.item);
  final VideoItem item;

  @override
  Widget build(BuildContext context) {
    final cid = getChannelId(item);
    final title = getChannelTitle(item);
    if (cid.isEmpty || title.isEmpty) return const SizedBox.shrink();
    return InkWell(
      onTap: () => Navigator.pushNamed(context, '/channel', arguments: cid),
      child: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontSize: 12,
          height: 1,
        ),
      ),
    );
  }
}

class VideoMetadata extends StatelessWidget {
  const VideoMetadata(this.item, {super.key});
  final VideoItem item;

  @override
  Widget build(BuildContext context) {
    final published = pubAt(item);
    final count = viewCount(item);
    final style = TextStyle(
      fontSize: 12,
      height: 1,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    Widget label(String text, int flex) => Flexible(
      flex: flex,
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style,
      ),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (published.isNotEmpty) label(published, 2),
        if (count.isNotEmpty) label(count, 3),
      ],
    );
  }
}

Widget buildSingleVideoItem(BuildContext context, VideoItem item) {
  final title = getVideoTitle(item);
  if (title.isEmpty) return const SizedBox.shrink();
  final cs = Theme.of(context).colorScheme;
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10),
    child: InkWell(
      onTap: () => Navigator.pushNamed(context, '/play', arguments: item),
      child: Container(
        color: cs.surface,
        margin: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: imgShow(videoCover(item), videoCover2(item)),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 6, 5, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        height: 1.1,
                        fontSize: 12,
                        color: cs.onSurface,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: _ChannelLink(item),
                    ),
                    VideoMetadata(item),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
