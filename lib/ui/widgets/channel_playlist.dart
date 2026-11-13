import 'package:material_ui/material_ui.dart';

import '../../utils/video_info.dart';
import 'img_loader.dart';

class ChannelPlayList extends StatelessWidget {
  const ChannelPlayList(this.list, {super.key, this.controller});
  final List list;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(10),
      controller: controller,
      children: [for (final e in list) _Item(item: e)],
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.item});
  final dynamic item;

  @override
  Widget build(BuildContext context) {
    final cover = videoCover(item);
    final cover2 = videoCover2(item);
    final title = getVideoTitle(item);
    final count = viewCount(item);
    final pubTime = pubAt(item);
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
              child: SizedBox(
                height: 100,
                child: Padding(
                  padding: const EdgeInsets.only(left: 2, top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 30,
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            height: 1.1,
                            fontSize: 14,
                            color: cs.onSurface,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: SizedBox(
                          height: 43,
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
                      ),
                      Row(
                        children: [
                          Text(
                            pubTime,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            count,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
