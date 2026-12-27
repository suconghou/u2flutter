import 'package:material_ui/material_ui.dart';

import '../../model/video.dart';
import '../../utils/video_info.dart';
import '../tv/tv.dart';
import '../tv/video_grid.dart';
import 'img_loader.dart';
import 'video_grid.dart';

class ChannelPlayList extends StatelessWidget {
  const ChannelPlayList(this.items, {super.key});
  final List<VideoItem> items;

  @override
  Widget build(BuildContext context) {
    if (TvScope.of(context)) {
      return TvVideoGrid(items, collection: TvCollection.playlists);
    }
    return SliverPadding(
      padding: const EdgeInsets.all(10),
      sliver: SliverList.builder(
        itemCount: items.length,
        itemBuilder: (context, index) => _Item(item: items[index]),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.item});
  final VideoItem item;

  @override
  Widget build(BuildContext context) {
    final cover = videoCover(item);
    final cover2 = videoCover2(item);
    final title = getVideoTitle(item);
    final desc = getVideoDesc(item);
    if (title.isEmpty || cover.isEmpty) return const SizedBox.shrink();

    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => Navigator.pushNamed(context, '/listvideos', arguments: item),
      child: Container(
        color: cs.surface,
        margin: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 5),
                child: imgShow(cover, cover2),
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.only(left: 2, top: 8, bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        height: 1.1,
                        fontSize: 14,
                        color: cs.onSurface,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        desc,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          height: 1.18,
                          fontSize: 11,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                    VideoMetadata(item),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
