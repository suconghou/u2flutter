import 'package:material_ui/material_ui.dart';

import '../../api/index.dart';
import '../../utils/data_helper.dart';
import '../../utils/video_info.dart';
import 'async_body.dart';
import 'video_grid.dart';

class FavVideoList extends StatefulWidget {
  const FavVideoList({super.key});

  @override
  State<FavVideoList> createState() => _FavVideoListState();
}

class _FavVideoListState extends State<FavVideoList> {
  late Future<List<dynamic>> _future = _load();

  Future<List<dynamic>> _load() async {
    final ids = (await getFavVIds()).toList();
    if (ids.isEmpty) return [];
    final results = <dynamic>[];
    const n = 6;
    for (var i = 0; i < ids.length; i += n) {
      final chunk = ids.sublist(i, i + n > ids.length ? ids.length : i + n);
      results.addAll(
        await Future.wait(
          chunk.map((id) async {
            try {
              final res = await api.videoInfo(id);
              if (res != null &&
                  res['items'] is List &&
                  (res['items'] as List).isNotEmpty) {
                return res['items'][0];
              }
            } catch (_) {}
            return _brokenFav(id);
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
          padding: const EdgeInsets.only(top: 10),
          children: [
            for (final item in items)
              _FavVideoTile(
                item: item,
                onRemoved: () => setState(() => _future = _load()),
              ),
          ],
        );
      },
    );
  }
}

class _FavVideoTile extends StatelessWidget {
  const _FavVideoTile({required this.item, required this.onRemoved});
  final dynamic item;
  final VoidCallback onRemoved;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: () async {
        final id = getVideoId(item);
        final title = getVideoTitle(item);
        if (id.isEmpty) return;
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
          await delFavVIds(id);
          if (context.mounted) onRemoved();
        }
      },
      child: buildSingleVideoItem(context, item),
    );
  }
}

Map<String, dynamic> _brokenFav(String id) => {
  'id': id,
  'snippet': {'title': '无法加载 $id'},
};
