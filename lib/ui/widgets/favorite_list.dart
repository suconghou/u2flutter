import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../model/video.dart';
import '../../utils/video_info.dart';
import '../utils/toast.dart';
import 'async_body.dart';

typedef Favorite = ({String id, VideoItem item});

Future<List<Favorite>> loadFavorites(
  Set<String> ids,
  Future<PageData> Function(String id) fetch,
) async {
  final keys = ids.toList();
  final results = List<Favorite?>.filled(keys.length, null);
  var next = 0;

  // Keep at most six requests active without waiting for the slowest of each batch.
  Future<void> worker() async {
    while (next < keys.length) {
      final index = next++;
      final id = keys[index];
      VideoItem? item;
      try {
        item = (await fetch(id)).items.firstOrNull;
      } catch (_) {
        // Keep inaccessible entries visible so they can still be removed.
      }
      results[index] = (
        id: id,
        item:
            item ??
            {
              'id': id,
              'snippet': {'title': '无法加载 $id'},
            },
      );
    }
  }

  await Future.wait(List.generate(math.min(6, keys.length), (_) => worker()));
  return results.nonNulls.toList();
}

class FavoriteList extends StatefulWidget {
  const FavoriteList({
    super.key,
    required this.ids,
    required this.fetch,
    required this.remove,
    required this.itemBuilder,
    required this.padding,
  });

  final Future<Set<String>> Function() ids;
  final Future<PageData> Function(String) fetch;
  final Future<void> Function(String) remove;
  final Widget Function(BuildContext, VideoItem) itemBuilder;
  final EdgeInsets padding;

  @override
  State<FavoriteList> createState() => _FavoriteListState();
}

class _FavoriteListState extends State<FavoriteList> {
  late Future<List<Favorite>> _future = _load();

  Future<List<Favorite>> _load() async =>
      loadFavorites(await widget.ids(), widget.fetch);

  Future<void> _remove(Favorite entry, List<Favorite> items) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('取消收藏'),
        content: Text(getVideoTitle(entry.item)),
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
    if (!mounted || ok != true) return;
    try {
      await widget.remove(entry.id);
    } catch (_) {
      if (mounted) toast('取消收藏失败');
      return;
    }
    if (mounted) {
      setState(() => items.removeWhere((item) => item.id == entry.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AsyncBody<List<Favorite>>(
      future: _future,
      onRetry: () => setState(() {
        _future = _load();
      }),
      builder: (items) {
        if (items.isEmpty) return const EmptyTip('无数据');
        return ListView.builder(
          padding: widget.padding,
          itemCount: items.length,
          itemBuilder: (context, index) {
            final entry = items[index];
            return GestureDetector(
              key: ValueKey(entry.id),
              onLongPress: () => _remove(entry, items),
              child: widget.itemBuilder(context, entry.item),
            );
          },
        );
      },
    );
  }
}
