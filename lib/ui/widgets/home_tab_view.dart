import 'package:material_ui/material_ui.dart';

import '../../api/index.dart';
import 'video_grid.dart';
import 'async_body.dart';

class HomeTabView extends StatefulWidget {
  const HomeTabView(this.videoCategoryId, {super.key});
  final int videoCategoryId;

  @override
  State<HomeTabView> createState() => _HomeTabViewState();
}

class _HomeTabViewState extends State<HomeTabView>
    with AutomaticKeepAliveClientMixin {
  late Future _refresh;

  @override
  void initState() {
    super.initState();
    _refresh = _fetch();
  }

  Future _fetch() =>
      api.mostPopularVideos(videoCategoryId: widget.videoCategoryId);

  Future<void> refresh() async {
    final next = _fetch();
    setState(() => _refresh = next);
    try {
      await next;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return AsyncBody(
      future: _refresh,
      onRetry: () {
        refresh();
      },
      builder: (data) {
        final child = data['items'] is List
            ? VideoGridWidget(data['items'])
            : const EmptyTip('数据错误');
        return RefreshIndicator(onRefresh: refresh, child: child);
      },
    );
  }

  @override
  bool get wantKeepAlive => true;
}
