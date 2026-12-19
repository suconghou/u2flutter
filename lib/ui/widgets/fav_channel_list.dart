import 'package:material_ui/material_ui.dart';

import '../../api/index.dart';
import '../../model/video.dart';
import '../../utils/data_helper.dart';
import '../../utils/video_info.dart';
import 'favorite_list.dart';

class FavChannelList extends StatelessWidget {
  const FavChannelList({super.key});

  @override
  Widget build(BuildContext context) => FavoriteList(
    ids: getFavCIds,
    fetch: api.channels,
    remove: delFavCIds,
    itemBuilder: (context, item) => _ChannelCard(item: item),
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 5),
  );
}

class _ChannelCard extends StatelessWidget {
  const _ChannelCard({required this.item});
  final VideoItem item;

  @override
  Widget build(BuildContext context) {
    final channelId = '${item['id'] ?? ''}';
    final title = getVideoTitle(item);
    final pubTime = pubAt(item);
    final desc = getVideoDesc(item);
    final count = viewCount(item);
    final subCount = getSubscriberCount(item);
    final videoNum = getVideoCount(item);
    final scheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: () =>
          Navigator.pushNamed(context, '/channel', arguments: channelId),
      child: Card(
        elevation: 1,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                '创建于$pubTime',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (count.isNotEmpty) Chip(label: Text(count)),
                  if (subCount.isNotEmpty) Chip(label: Text(subCount)),
                  Chip(label: Text(videoNum)),
                ],
              ),
              if (desc.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    desc,
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
