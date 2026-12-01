import 'package:material_ui/material_ui.dart';

import '../../api/index.dart';
import '../../utils/data_helper.dart';
import '../../utils/video_info.dart';
import 'async_body.dart';

class FavChannelList extends StatefulWidget {
  const FavChannelList({super.key});

  @override
  State<FavChannelList> createState() => _FavChannelListState();
}

class _FavChannelListState extends State<FavChannelList> {
  late Future<List<dynamic>> _future = _load();

  Future<List<dynamic>> _load() async {
    final ids = (await getFavCIds()).toList();
    if (ids.isEmpty) return [];
    final results = <dynamic>[];
    const n = 6;
    for (var i = 0; i < ids.length; i += n) {
      final chunk = ids.sublist(i, i + n > ids.length ? ids.length : i + n);
      results.addAll(
        await Future.wait(
          chunk.map((id) async {
            try {
              final res = await api.channels(id);
              if (res != null &&
                  res['items'] is List &&
                  (res['items'] as List).isNotEmpty) {
                return res['items'][0];
              }
            } catch (_) {}
            return {
              'id': id,
              'snippet': {'title': '无法加载 $id'},
            };
          }),
        ),
      );
    }
    return results;
  }

  @override
  Widget build(BuildContext context) {
    return AsyncBody<List<dynamic>>(
      future: _future,
      onRetry: () => setState(() => _future = _load()),
      builder: (items) {
        if (items.isEmpty) return const EmptyTip('无数据');
        return ListView(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 5),
          children: [
            for (final item in items)
              _ChannelCard(
                item: item,
                onRemoved: () => setState(() => _future = _load()),
              ),
          ],
        );
      },
    );
  }
}

class _ChannelCard extends StatelessWidget {
  const _ChannelCard({required this.item, required this.onRemoved});
  final dynamic item;
  final VoidCallback onRemoved;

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
      onLongPress: () async {
        final ok = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('取消收藏'),
            content: Text(title),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('确认'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('取消'),
              ),
            ],
          ),
        );
        if (ok == true) {
          await delFavCIds(channelId);
          if (context.mounted) onRemoved();
        }
      },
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
