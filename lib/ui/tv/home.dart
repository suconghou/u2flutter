import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/index.dart';
import '../../model/video.dart';
import '../../utils/video_info.dart';
import '../pages/search_page.dart';
import 'tv.dart';
import 'video_actions.dart';
import 'video_grid.dart';

class TvHome extends StatefulWidget {
  const TvHome(this.categories, {super.key});
  final List<(int, String)> categories;

  @override
  State<TvHome> createState() => _TvHomeState();
}

class _TvHomeState extends State<TvHome> {
  int _index = 0;
  final _scroll = ScrollController();
  final _play = FocusNode(debugLabel: 'TV play');
  final _retry = FocusNode(debugLabel: 'TV retry');
  late final _tabs = [
    for (final (_, label) in widget.categories) FocusNode(debugLabel: label),
  ];
  late Future<PageData> _page = _load();

  Future<PageData> _load({bool refresh = false}) => api.mostPopularVideos(
    videoCategoryId: widget.categories[_index].$1,
    refresh: refresh,
  );

  @override
  void dispose() {
    _scroll.dispose();
    _play.dispose();
    _retry.dispose();
    for (final node in _tabs) {
      node.dispose();
    }
    super.dispose();
  }

  void _top() {
    if (_scroll.hasClients && _scroll.offset > 0) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 170),
        curve: Curves.easeOut,
      );
    }
  }

  void _change(int index, {bool refresh = false}) {
    _tabs[index].requestFocus();
    setState(() {
      _index = index;
      _page = _load(refresh: refresh);
    });
  }

  KeyEventResult _navKey(FocusNode node, KeyEvent event) {
    if (event.logicalKey != LogicalKeyboardKey.arrowDown) {
      return KeyEventResult.ignored;
    }
    final target = _play.context != null ? _play : _retry;
    if (target.context != null && event is KeyDownEvent) target.requestFocus();
    return KeyEventResult.handled;
  }

  Widget _content(Widget child) => Focus(
    canRequestFocus: false,
    child: Builder(
      builder: (context) {
        final browsing = Focus.of(context).hasFocus;
        return PopScope(
          canPop: !browsing,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && browsing) {
              _tabs[_index].requestFocus();
            }
          },
          child: child,
        );
      },
    ),
  );

  Future<void> _tools() async {
    final nav = Navigator.of(context);
    await showTvOptions(context, '更多', [
      (Icons.refresh, '刷新推荐', () async => _change(_index, refresh: true)),
      (Icons.link, '播放地址', () => nav.pushNamed<void>('/player')),
      (Icons.cast, '投屏助手', () => nav.pushNamed<void>('/share')),
      (
        Icons.settings_outlined,
        '系统设置',
        () async {
          await nav.pushNamed<void>('/settings');
          if (mounted) _change(_index);
        },
      ),
      (Icons.info_outline, '关于应用', () => nav.pushNamed<void>('/about')),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _header(context),
            Expanded(
              child: _content(
                FutureBuilder<PageData>(
                  future: _page,
                  builder: _recommendations,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final s = tvScale(context);
    final roomForName =
        MediaQuery.sizeOf(context).width >=
        740 * MediaQuery.textScalerOf(context).scale(15 * s) / 15;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        tvMargin(context),
        22 * s,
        tvMargin(context),
        10 * s,
      ),
      child: Row(
        children: [
          Image.asset('images/logo.png', width: 35 * s, height: 35 * s),
          if (roomForName) ...[
            SizedBox(width: 5 * s),
            Text(
              'U2Flutter',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                letterSpacing: -s,
                fontSize: 22 * s,
              ),
            ),
          ],
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 9 * s),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (index, category) in widget.categories.indexed)
                      TvButton(
                        label: category.$2,
                        plain: true,
                        autofocus: index == 0,
                        selected: index == _index,
                        node: _tabs[index],
                        onFocus: _top,
                        onKey: _navKey,
                        onTap: () => _change(index),
                      ),
                  ],
                ),
              ),
            ),
          ),
          TvButton(
            label: '搜索',
            icon: Icons.search,
            iconOnly: true,
            plain: true,
            onFocus: _top,
            onTap: () =>
                showSearch(context: context, delegate: SearchPageDelegate()),
          ),
          SizedBox(width: 6 * s),
          TvButton(
            label: '我的收藏',
            icon: Icons.favorite_border,
            iconOnly: true,
            plain: true,
            onFocus: _top,
            onTap: () => Navigator.pushNamed(context, '/favorites'),
          ),
          SizedBox(width: 6 * s),
          TvButton(
            label: '更多',
            icon: Icons.more_horiz,
            iconOnly: true,
            plain: true,
            onFocus: _top,
            onTap: _tools,
          ),
        ],
      ),
    );
  }

  Widget _recommendations(
    BuildContext context,
    AsyncSnapshot<PageData> snapshot,
  ) {
    final s = tvScale(context);
    if (snapshot.connectionState != ConnectionState.done) {
      return const Center(child: CircularProgressIndicator());
    }
    final items = snapshot.data?.items ?? const <VideoItem>[];
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              snapshot.hasError
                  ? Icons.cloud_off_outlined
                  : Icons.video_library_outlined,
              size: 46 * s,
              color: tvMuted,
            ),
            SizedBox(height: 15 * s),
            Text(
              snapshot.hasError ? '推荐加载失败，请检查网络或服务地址' : '暂无推荐',
              style: TextStyle(fontSize: 18 * s),
            ),
            SizedBox(height: 20 * s),
            TvButton(
              label: '重新加载',
              icon: Icons.refresh,
              node: _retry,
              onTap: () => _change(_index, refresh: true),
            ),
          ],
        ),
      );
    }
    return CustomScrollView(
      controller: _scroll,
      slivers: [
        SliverToBoxAdapter(
          child: _Spotlight(
            item: items.first,
            category: widget.categories[_index].$2,
            play: _play,
            onFocus: _top,
            onUp: () => _tabs[_index].requestFocus(),
          ),
        ),
        if (items.length > 1) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: tvMargin(context),
                vertical: 5 * s,
              ),
              child: Row(
                children: [
                  Text(
                    '热门推荐',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20 * s,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '长按确定查看更多操作',
                    style: TextStyle(fontSize: 13 * s, color: tvMuted),
                  ),
                ],
              ),
            ),
          ),
          TvVideoGrid(items.sublist(1)),
        ],
      ],
    );
  }
}

class _Spotlight extends StatelessWidget {
  const _Spotlight({
    required this.item,
    required this.category,
    required this.play,
    required this.onFocus,
    required this.onUp,
  });
  final VideoItem item;
  final String category;
  final FocusNode play;
  final VoidCallback onFocus;
  final VoidCallback onUp;

  @override
  Widget build(BuildContext context) {
    final s = tvScale(context);
    final width = MediaQuery.sizeOf(context).width;
    final meta = [
      getChannelTitle(item),
      viewCount(item),
      pubAt(item),
      duration(item),
    ].where((v) => v.isNotEmpty).join('   ·   ');
    KeyEventResult key(FocusNode node, KeyEvent event) {
      if (event.logicalKey != LogicalKeyboardKey.arrowUp) {
        return KeyEventResult.ignored;
      }
      if (event is KeyDownEvent) onUp();
      return KeyEventResult.handled;
    }

    return Stack(
      children: [
        Positioned.fill(
          left: width * .35,
          child: Stack(
            fit: StackFit.expand,
            children: [
              TvCover(item, large: true),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      tvBackground,
                      Color(0xBF0D0E18),
                      Color(0x0D0D0E18),
                    ],
                    stops: [0, .2, .65],
                  ),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      tvBackground,
                      Colors.transparent,
                      Colors.transparent,
                      tvBackground,
                    ],
                    stops: [0, .18, .68, 1],
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.only(
            left: tvMargin(context),
            top: 26 * s,
            bottom: 29 * s,
          ),
          child: SizedBox(
            width: width * .48,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_awesome, size: 16 * s, color: tvAccent),
                    SizedBox(width: 7 * s),
                    Text(
                      '$category精选',
                      style: TextStyle(
                        fontSize: 14 * s,
                        fontWeight: FontWeight.w600,
                        color: tvAccent,
                        letterSpacing: s,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10 * s),
                Text(
                  getVideoTitle(item),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    height: 1.19,
                    color: Colors.white,
                    fontSize: 31 * s,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 12 * s),
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14 * s, color: tvMuted),
                ),
                SizedBox(height: 20 * s),
                Wrap(
                  spacing: 10 * s,
                  runSpacing: 8 * s,
                  children: [
                    TvButton(
                      label: '播放',
                      icon: Icons.play_arrow_rounded,
                      node: play,
                      selected: true,
                      onFocus: onFocus,
                      onKey: key,
                      onTap: () => Navigator.pushNamed(
                        context,
                        '/play',
                        arguments: item,
                      ),
                    ),
                    TvButton(
                      label: '更多操作',
                      icon: Icons.more_horiz,
                      onFocus: onFocus,
                      onKey: key,
                      onTap: () => showVideoActions(context, item),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
