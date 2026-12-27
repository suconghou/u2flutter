import 'package:material_ui/material_ui.dart';

import '../tv/home.dart';
import '../tv/tv.dart';
import '../widgets/home_drawer.dart';
import '../widgets/home_tab_view.dart';
import 'search_page.dart';

const _tabs = [(10, '音乐'), (1, '电影'), (15, '动物'), (20, '游戏'), (28, '科技')];

class MainPage extends StatelessWidget {
  const MainPage({super.key});

  @override
  Widget build(BuildContext context) {
    if (TvScope.of(context)) return const TvHome(_tabs);
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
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
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [for (final (_, title) in _tabs) Tab(text: title)],
          ),
        ),
        drawer: const HomeDrawer(),
        body: TabBarView(
          children: [
            for (final (id, _) in _tabs) HomeTabView(id, key: ValueKey(id)),
          ],
        ),
      ),
    );
  }
}
