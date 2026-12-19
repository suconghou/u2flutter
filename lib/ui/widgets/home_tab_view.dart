import 'package:material_ui/material_ui.dart';

import '../../api/index.dart';
import '../../model/video.dart';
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
  late Future<PageData> _refresh;

  @override
  void initState() {
    super.initState();
    _refresh = _fetch();
  }

  Future<PageData> _fetch({bool refresh = false}) => api.mostPopularVideos(
    videoCategoryId: widget.videoCategoryId,
    refresh: refresh,
  );

  Future<void> refresh() async {
    final next = _fetch(refresh: true);
    setState(() {
      _refresh = next;
    });
    try {
      await next;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return AsyncBody<PageData>(
      future: _refresh,
      onRetry: refresh,
      builder: (data) => RefreshIndicator(
        onRefresh: refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (data.items.isEmpty)
              const SliverFillRemaining(child: EmptyTip('无数据'))
            else
              VideoGrid(data.items),
          ],
        ),
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}
