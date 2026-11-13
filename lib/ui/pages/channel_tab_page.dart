import 'package:material_ui/material_ui.dart';

import '../../utils/video_info.dart';
import '../widgets/channel_tab_view.dart';

class ChannelTabPage extends StatelessWidget {
  const ChannelTabPage(this.item, {super.key});

  final dynamic item;
  static const _tabs = ['上传的', '收藏的', '播放列表'];

  @override
  Widget build(BuildContext context) {
    final channelId = item['id'] as String? ?? '';
    final title = getVideoTitle(item);
    final pubTime = pubAt(item);
    final desc = getVideoDesc(item);
    final count = viewCount(item);
    final subCount = getSubscriberCount(item);
    final videoNum = getVideoCount(item);
    final uploadId = getChannelUploadId(item);
    final favId = getChannelFavoriteId(item);

    final uploadList = uploadId.isNotEmpty
        ? ChannelTabView(ChannelTab.upload, uploadId)
        : const Center(child: Text('无数据'));
    final favList = favId.isNotEmpty
        ? ChannelTabView(ChannelTab.favorite, favId)
        : const Center(child: Text('无数据'));

    final scheme = Theme.of(context).colorScheme;
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          bottom: TabBar(tabs: [for (final f in _tabs) Tab(text: f)]),
        ),
        endDrawer: Drawer(
          child: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 40, bottom: 20),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 22),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: ListBody(
                  children: [
                    Text('创建于$pubTime', style: const TextStyle(fontSize: 14)),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          count,
                          style: TextStyle(color: scheme.error, fontSize: 14),
                        ),
                        Text(
                          subCount,
                          style: TextStyle(color: scheme.primary, fontSize: 14),
                        ),
                        Text(
                          videoNum,
                          style: TextStyle(
                            color: scheme.tertiary,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    Text(desc, style: const TextStyle(fontSize: 14)),
                  ],
                ),
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            uploadList,
            favList,
            ChannelTabView(ChannelTab.playlist, channelId),
          ],
        ),
      ),
    );
  }
}
