import 'package:material_ui/material_ui.dart';

import 'search_page.dart';
import '../widgets/home_drawer.dart';
import '../widgets/home_tab_view.dart';

const _tabs = [(10, '音乐'), (1, '电影'), (15, '动物'), (20, '游戏'), (28, '科技')];

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage>
    with SingleTickerProviderStateMixin {
  late final TabController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('首页'),
        actions: [
          IconButton(
            onPressed: () =>
                showSearch(context: context, delegate: SearchPageDelegate()),
            icon: const Icon(Icons.search),
          ),
        ],
        bottom: TabBar(
          controller: _controller,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [for (final t in _tabs) Tab(text: t.$2)],
        ),
      ),
      drawer: const HomeDrawer(),
      body: TabBarView(
        controller: _controller,
        children: [
          for (final t in _tabs) HomeTabView(t.$1, key: ValueKey(t.$1)),
        ],
      ),
    );
  }
}
