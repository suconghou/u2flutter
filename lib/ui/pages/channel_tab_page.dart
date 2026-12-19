import 'package:material_ui/material_ui.dart';

import '../../model/video.dart';
import '../../utils/video_info.dart';
import '../widgets/channel_tab_view.dart';

class ChannelTabPage extends StatelessWidget {
  const ChannelTabPage(this.item, {super.key});

  final VideoItem item;
  static const _tabs = ['上传的', '收藏的', '播放列表'];

  @override
  Widget build(BuildContext context) {
    final channelId = '${item['id'] ?? ''}';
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
          width: 280,
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                Text('创建于$pubTime'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (count.isNotEmpty)
                      Chip(
                        label: Text(count),
                        visualDensity: VisualDensity.compact,
                      ),
                    if (subCount.isNotEmpty)
                      Chip(
                        label: Text(subCount),
                        visualDensity: VisualDensity.compact,
                      ),
                    Chip(
                      label: Text(videoNum),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                if (desc.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(desc, style: TextStyle(color: scheme.onSurfaceVariant)),
                ],
              ],
            ),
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
