import 'package:material_ui/material_ui.dart';

import '../../model/video.dart';
import '../utils/toast.dart';
import '../widgets/async_body.dart';
import '../widgets/loading_status.dart';

mixin PagedListMixin<T extends StatefulWidget> on State<T> {
  final _items = <VideoItem>[];
  final _seenTokens = <String>{};
  final _scroll = ScrollController();
  String _next = '';
  bool _loading = false;
  bool _loadError = false;
  bool _refreshFollowingPages = false;
  int _generation = 0;
  late Future<void> _firstLoad;

  Future<PageData> fetchPage(String token, {required bool refresh});

  @override
  void initState() {
    super.initState();
    _firstLoad = _refresh(force: false);
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.hasClients &&
        !_loadError &&
        _scroll.position.extentAfter < 100) {
      _loadMore();
    }
  }

  void _append(PageData data) {
    _items.addAll(data.items);
    final token = data.nextPageToken;
    _next = token.isNotEmpty && _seenTokens.add(token) ? token : '';
    if (_next.isNotEmpty && data.items.isNotEmpty) {
      // A short first page may not generate any scroll events.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onScroll();
      });
    }
  }

  Future<void> _refresh({bool force = true}) async {
    final generation = ++_generation;
    _loading = true;
    try {
      final data = await fetchPage('', refresh: force);
      if (!mounted || generation != _generation) return;
      setState(() {
        _items.clear();
        _seenTokens.clear();
        // Some services reuse page tokens after the list has changed.
        _refreshFollowingPages = force;
        _loadError = false;
        _append(data);
      });
    } finally {
      if (generation == _generation) _loading = false;
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _next.isEmpty) return;
    final generation = _generation;
    setState(() {
      _loading = true;
      _loadError = false;
    });
    try {
      final data = await fetchPage(_next, refresh: _refreshFollowingPages);
      if (!mounted || generation != _generation) return;
      setState(() => _append(data));
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _loadError = true);
      }
    } finally {
      if (generation == _generation) _loading = false;
    }
  }

  Future<void> _pullRefresh() async {
    try {
      await _refresh();
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      toast('刷新失败');
    }
  }

  Widget pagedBody({
    required Widget Function(List<VideoItem> items) sliverBuilder,
    String emptyText = '无数据',
  }) {
    return AsyncBody<void>(
      future: _firstLoad,
      onRetry: () => setState(() {
        _firstLoad = _refresh();
      }),
      builder: (_) => RefreshIndicator(
        onRefresh: _pullRefresh,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (_items.isEmpty)
              SliverToBoxAdapter(
                child: SizedBox(height: 160, child: EmptyTip(emptyText)),
              )
            else
              sliverBuilder(_items),
            if (_items.isNotEmpty || _next.isNotEmpty)
              SliverToBoxAdapter(
                child: LoadMoreFooter(
                  nomore: _next.isEmpty,
                  loading: _loading,
                  error: _loadError,
                  onRetry: _loadMore,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
