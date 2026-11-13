import 'package:material_ui/material_ui.dart';

import '../widgets/fav_channel_list.dart';
import '../widgets/fav_video_list.dart';

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('我的收藏'),
          bottom: const TabBar(
            tabs: [
              Tab(text: '视频'),
              Tab(text: '频道'),
            ],
          ),
        ),
        body: ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: const TabBarView(children: [FavVideoList(), FavChannelList()]),
        ),
      ),
    );
  }
}
