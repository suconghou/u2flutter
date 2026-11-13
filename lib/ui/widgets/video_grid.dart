import 'package:material_ui/material_ui.dart';

import '../../utils/video_info.dart';
import 'img_loader.dart';

Widget buildVideoItem(BuildContext context, dynamic item) {
  final cover = videoCover(item);
  final cover2 = videoCover2(item);
  final title = getVideoTitle(item);
  final count = viewCount(item);
  final pubTime = pubAt(item);
  final dur = duration(item);
  final cid = getChannelId(item);
  final ctitle = getChannelTitle(item);
  if (title.isEmpty || cover.isEmpty) return const SizedBox.shrink();

  final cs = Theme.of(context).colorScheme;
  final cc = cid.isNotEmpty && ctitle.isNotEmpty
      ? InkWell(
          onTap: () => Navigator.pushNamed(context, '/channel', arguments: cid),
          child: Padding(
            padding: const EdgeInsets.only(top: 5, left: 5, right: 5),
            child: SizedBox(
              height: 18,
              child: Text(
                ctitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: cs.primary, fontSize: 12, height: 1),
              ),
            ),
          ),
        )
      : const SizedBox(height: 5);

  return ColoredBox(
    color: cs.surface,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            Center(child: imgShow(cover, cover2)),
            if (dur.isNotEmpty)
              Positioned(
                bottom: 3,
                right: 3,
                child: Container(
                  margin: const EdgeInsets.all(2),
                  color: Colors.black,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Text(
                    dur,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(5, 5, 5, 0),
          child: SizedBox(
            height: 28,
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(height: 1.1, fontSize: 12, color: cs.onSurface),
            ),
          ),
        ),
        cc,
        Padding(
          padding: const EdgeInsets.fromLTRB(5, 0, 5, 5),
          child: Row(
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
        ),
      ],
    ),
  );
}

Widget buildListVideoItem(BuildContext context, dynamic item) {
  return RepaintBoundary(
    child: GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/play', arguments: item),
      child: buildVideoItem(context, item),
    ),
  );
}

Widget buildSingleVideoItem(BuildContext context, dynamic item) {
  final cover = videoCover(item);
  final cover2 = videoCover2(item);
  final title = getVideoTitle(item);
  final pubTime = pubAt(item);
  final cid = getChannelId(item);
  final ctitle = getChannelTitle(item);
  final count = viewCount(item);
  if (title.isEmpty || cover.isEmpty) return const SizedBox.shrink();

  final cs = Theme.of(context).colorScheme;
  return RepaintBoundary(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, '/play', arguments: item),
        child: Container(
          color: cs.surface,
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 5,
                    horizontal: 5,
                  ),
                  child: imgShow(cover, cover2),
                ),
              ),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 100,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 54,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Text(
                              title,
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                height: 1.1,
                                fontSize: 12,
                                color: cs.onSurface,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 22,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: InkWell(
                              onTap: () => Navigator.pushNamed(
                                context,
                                '/channel',
                                arguments: cid,
                              ),
                              child: Text(
                                ctitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: cs.primary,
                                  fontSize: 12,
                                  height: 1,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 5),
                          child: Row(
                            children: [
                              Text(
                                pubTime,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                              if (count.isNotEmpty) ...[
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
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class VideoGridWidget extends StatelessWidget {
  const VideoGridWidget(this.list, {super.key, this.controller, this.primary});

  final List list;
  final ScrollController? controller;
  final bool? primary;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: primary == false,
      physics: primary == false
          ? const NeverScrollableScrollPhysics()
          : const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(10),
      controller: controller,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 0,
        crossAxisSpacing: 10,
        childAspectRatio: 0.98,
      ),
      itemCount: list.length,
      itemBuilder: (context, index) => buildListVideoItem(context, list[index]),
    );
  }
}
