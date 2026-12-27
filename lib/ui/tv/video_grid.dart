import 'package:material_ui/material_ui.dart';

import '../../model/video.dart';
import '../../utils/video_info.dart';
import 'tv.dart';
import 'video_actions.dart';

enum TvCollection { videos, playlists, channels }

class TvCover extends StatelessWidget {
  const TvCover(this.item, {super.key, this.large = false});
  final VideoItem item;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final snippet = item['snippet'];
    final thumbs = snippet is Map ? snippet['thumbnails'] : null;
    final urls = <String>{};
    if (thumbs is Map) {
      final sizes = large
          ? const ['maxres', 'standard', 'high', 'medium', 'default']
          : const ['high', 'medium', 'standard', 'maxres', 'default'];
      for (final size in sizes) {
        final thumb = thumbs[size];
        final url = thumb is Map ? thumb['url'] : null;
        if (url is String &&
            (url.startsWith('https://') || url.startsWith('http://'))) {
          urls.add(url);
          if (urls.length == 2) break;
        }
      }
    }
    if (getVideoId(item).isNotEmpty) {
      urls.addAll([videoCover(item), videoCover2(item)]);
    }
    final width = large ? 960 : 400;
    final fallback = ColoredBox(
      color: const Color(0xFF23243A),
      child: Center(
        child: Icon(
          Icons.play_circle_outline,
          color: const Color(0xFF555777),
          size: (large ? 80 : 36) * tvScale(context),
        ),
      ),
    );
    Widget image(int i) => i >= urls.length
        ? fallback
        : Image.network(
            urls.elementAt(i),
            fit: BoxFit.cover,
            cacheWidth: width,
            frameBuilder: (_, child, frame, synchronous) =>
                (synchronous || frame != null) ? child : fallback,
            errorBuilder: (_, _, _) => image(i + 1),
          );
    return SizedBox.expand(child: image(0));
  }
}

/// Keep the whole card as one target. Channel and favorite actions live in
/// the secondary menu so horizontal navigation always moves by one item.
class TvVideoGrid extends StatelessWidget {
  const TvVideoGrid(
    this.items, {
    super.key,
    this.collection = TvCollection.videos,
    this.onRemove,
    this.autofocus = false,
  });
  final List<VideoItem> items;
  final TvCollection collection;
  final ValueChanged<int>? onRemove;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final s = tvScale(context);
    final font = MediaQuery.textScalerOf(context).scale(15 * s);
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        tvMargin(context),
        10 * s,
        tvMargin(context),
        24 * s,
      ),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final gap = 17 * s;
          final columns = (constraints.crossAxisExtent / (215 * s))
              .floor()
              .clamp(2, 6);
          final width =
              (constraints.crossAxisExtent - gap * (columns - 1)) / columns;
          return SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisExtent: width * 9 / 16 + 3.9 * font + 14 * s,
              mainAxisSpacing: 12 * s,
              crossAxisSpacing: gap,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) => _card(context, index, s),
          );
        },
      ),
    );
  }

  Widget _card(BuildContext context, int index, double s) {
    final item = items[index];
    final title = getVideoTitle(item);
    final video = collection == TvCollection.videos;
    final caption = switch (collection) {
      TvCollection.videos => [
        getChannelTitle(item),
        viewCount(item),
      ].where((v) => v.isNotEmpty).join('  ·  '),
      TvCollection.playlists => '播放列表',
      TvCollection.channels => getVideoCount(item),
    };
    final (route, args) = switch (collection) {
      TvCollection.videos => ('/play', item),
      TvCollection.playlists => ('/listvideos', item),
      TvCollection.channels => ('/channel', '${item['id'] ?? ''}'),
    };
    final radius = BorderRadius.circular(11 * s);
    // The picture and badge stay mounted as focus moves between cards.
    final picture = ClipRRect(
      borderRadius: radius,
      child: _Thumbnail(item, badge: video ? duration(item) : ''),
    );
    return TvFocus(
      autofocus: autofocus && index == 0,
      onTap: () => Navigator.pushNamed(context, route, arguments: args),
      onMore: onRemove != null
          ? () => onRemove!(index)
          : video
          ? () => showVideoActions(context, item)
          : null,
      builder: (active) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedScale(
            duration: const Duration(milliseconds: 130),
            scale: active ? 1.04 : 1,
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: active ? Colors.white : Colors.white12,
                    width: active ? 3 * s : 1,
                  ),
                  borderRadius: radius,
                ),
                child: picture,
              ),
            ),
          ),
          SizedBox(height: 9 * s),
          Text(
            title.isEmpty ? '未命名' : title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15 * s,
              fontWeight: FontWeight.w600,
              height: 1.25,
              color: active ? tvAccent : Colors.white,
            ),
          ),
          SizedBox(height: 3 * s),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13 * s, height: 1.22, color: tvMuted),
          ),
        ],
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail(this.item, {required this.badge});
  final VideoItem item;
  final String badge;

  @override
  Widget build(BuildContext context) {
    final s = tvScale(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        TvCover(item),
        if (badge.isNotEmpty)
          Positioned(
            bottom: 8 * s,
            right: 8 * s,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 5 * s, vertical: 2 * s),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(4 * s),
              ),
              child: Text(
                badge,
                style: TextStyle(color: Colors.white, fontSize: 12 * s),
              ),
            ),
          ),
      ],
    );
  }
}
