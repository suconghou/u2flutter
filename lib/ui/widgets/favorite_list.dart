import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../model/video.dart';
import '../../utils/favorites.dart';
import '../../utils/video_info.dart';
import '../tv/tv.dart';
import '../tv/video_grid.dart';
import '../utils/toast.dart';
import 'async_body.dart';

typedef Favorite = ({String id, VideoItem item});

class FavoriteList extends StatefulWidget {
  const FavoriteList({
    super.key,
    required this.favorites,
    required this.fetch,
    required this.itemBuilder,
    required this.padding,
  });

  final Favorites favorites;
  final Future<PageData> Function(String) fetch;
  final Widget Function(BuildContext, VideoItem) itemBuilder;
  final EdgeInsets padding;

  @override
  State<FavoriteList> createState() => _FavoriteListState();
}

class _FavoriteListState extends State<FavoriteList> {
  late Future<List<Favorite>> _future;
  final _details = <String, VideoItem>{};
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    widget.favorites.addListener(_reload);
    _future = _load();
  }

  @override
  void didUpdateWidget(FavoriteList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.favorites == widget.favorites) return;
    oldWidget.favorites.removeListener(_reload);
    widget.favorites.addListener(_reload);
    _details.clear();
    _future = _load();
  }

  @override
  void dispose() {
    widget.favorites.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  Future<List<Favorite>> _load() async {
    final generation = ++_generation;
    bool current() => mounted && generation == _generation;

    final ids = await widget.favorites.ids();
    if (!current()) return [];
    _details.removeWhere((id, _) => !ids.contains(id));
    final keys = ids.toList();
    final results = List<Favorite?>.filled(keys.length, null);
    var next = 0;

    // Preserve order, reuse successful responses and stop assigning work
    // when the tab is disposed or a newer set of IDs arrives.
    Future<void> worker() async {
      while (current() && next < keys.length) {
        final index = next++;
        final id = keys[index];
        var item = _details[id];
        if (item == null) {
          try {
            item = (await widget.fetch(id)).items.firstOrNull;
          } catch (_) {
            // Failed entries remain removable and can retry on the next load.
          }
          if (!current()) return;
          if (item != null) _details[id] = item;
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

  Future<void> _remove(Favorite entry) async {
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
            autofocus: TvScope.of(context),
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
        ],
      ),
    );
    if (!mounted || ok != true) return;
    try {
      await widget.favorites.setSaved(entry.id, false);
    } catch (_) {
      if (mounted) toast('取消收藏失败');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AsyncBody<List<Favorite>>(
      future: _future,
      onRetry: _reload,
      builder: (items) {
        if (items.isEmpty) return const EmptyTip('无数据');
        if (TvScope.of(context)) {
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    tvMargin(context),
                    14,
                    tvMargin(context),
                    4,
                  ),
                  child: const Text(
                    '长按确定取消收藏',
                    style: TextStyle(color: tvMuted),
                  ),
                ),
              ),
              TvVideoGrid(
                [for (final entry in items) entry.item],
                collection: widget.favorites == Favorites.channels
                    ? TvCollection.channels
                    : TvCollection.videos,
                onRemove: (index) => _remove(items[index]),
              ),
            ],
          );
        }
        return ListView.builder(
          padding: widget.padding,
          itemCount: items.length,
          itemBuilder: (context, index) {
            final entry = items[index];
            return GestureDetector(
              key: ValueKey(entry.id),
              onLongPress: () => _remove(entry),
              child: widget.itemBuilder(context, entry.item),
            );
          },
        );
      },
    );
  }
}
