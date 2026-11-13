import 'package:material_ui/material_ui.dart';

import '../../model/video.dart';
import '../utils/toast.dart';
import '../widgets/async_body.dart';
import '../widgets/loading_status.dart';

mixin PagedListMixin<T extends StatefulWidget> on State<T> {
  List<dynamic> items = [];
  String nextPageToken = '';
  bool loading = false;
  bool nomore = false;
  bool loadError = false;
  int _gen = 0;
  late Future<void> firstLoad;
  final scrollController = ScrollController();

  Future<dynamic> fetchPage(String pageToken);

  @override
  void initState() {
    super.initState();
    firstLoad = refresh();
    scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!scrollController.hasClients || loadError || loading) return;
    if (scrollController.position.extentAfter < 100 &&
        nextPageToken.isNotEmpty) {
      loadMore();
    }
  }

  PageData parsePage(dynamic res) {
    final raw = res is Map ? res['items'] : null;
    final token = res is Map ? res['nextPageToken'] : null;
    return PageData(
      raw is List ? List<dynamic>.from(raw) : <dynamic>[],
      token is String ? token : '',
    );
  }

  Future<void> refresh() async {
    final gen = ++_gen;
    loading = true;
    loadError = false;
    try {
      final data = parsePage(await fetchPage(''));
      if (!mounted || gen != _gen) return;
      setState(() {
        items = data.list;
        nextPageToken = data.pageToken;
        nomore = nextPageToken.isEmpty;
        loadError = false;
      });
    } finally {
      if (gen == _gen) loading = false;
    }
  }

  Future<void> loadMore({bool retry = false}) async {
    if (loading || nextPageToken.isEmpty) return;
    if (loadError && !retry) return;
    final token = nextPageToken;
    final gen = _gen;
    loading = true;
    loadError = false;
    if (mounted) setState(() {});
    try {
      final data = parsePage(await fetchPage(token));
      if (!mounted || gen != _gen) return;
      setState(() {
        items = [...items, ...data.list];
        nextPageToken = data.pageToken;
        nomore = nextPageToken.isEmpty;
        loadError = false;
      });
    } catch (e) {
      debugPrint('$e');
      if (!mounted || gen != _gen) return;
      setState(() => loadError = true);
    } finally {
      if (gen == _gen) loading = false;
    }
  }

  Future<void> _pullRefresh() async {
    try {
      await refresh();
    } catch (_) {
      if (mounted) toast('刷新失败');
    }
  }

  Widget _footer() => LoadMoreFooter(
    nomore: nomore,
    error: loadError,
    onRetry: () => loadMore(retry: true),
  );

  Widget pagedBody({required Widget child}) {
    return RefreshIndicator(
      onRefresh: _pullRefresh,
      child: ListView(
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        children: [child, _footer()],
      ),
    );
  }

  Widget pagedBuilder({
    required Widget Function(BuildContext context, dynamic item) itemBuilder,
    String emptyText = '无结果',
  }) {
    final empty = items.isEmpty;
    return RefreshIndicator(
      onRefresh: _pullRefresh,
      child: ListView.builder(
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: empty ? 1 : items.length + 1,
        itemBuilder: (context, index) {
          if (empty) {
            return loadError
                ? _footer()
                : SizedBox(height: 160, child: EmptyTip(emptyText));
          }
          if (index == items.length) return _footer();
          return itemBuilder(context, items[index]);
        },
      ),
    );
  }
}
