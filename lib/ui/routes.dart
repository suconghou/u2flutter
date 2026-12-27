import 'package:material_ui/material_ui.dart';

import 'pages/about_page.dart';
import 'pages/c_list_videos.dart';
import 'pages/channel_page.dart';
import 'pages/favorites_page.dart';
import 'pages/main_page.dart';
import 'pages/play_page.dart';
import 'pages/player_page.dart';
import 'pages/settings_page.dart';
import 'pages/share_page.dart';
import 'widgets/video_list_builder.dart';

final Map<String, WidgetBuilder> routes = {
  '/': (_) => const MainPage(),
  '/favorites': (_) => const FavoritesPage(),
  '/share': (_) => const SharePage(),
  '/channel': (_) => const ChannelPage(),
  '/listvideos': (_) => const CListVideos(),
  '/play': (_) => const PlayPage(),
  '/related': (context) {
    final id = ModalRoute.of(context)?.settings.arguments;
    return Scaffold(
      appBar: AppBar(title: const Text('相关视频')),
      body: id is String && id.isNotEmpty
          ? CustomScrollView(slivers: [RelatedVideos(id)])
          : const Center(child: Text('无效视频')),
    );
  },
  '/player': (_) => const PlayerPage(),
  '/about': (_) => const AboutPage(),
  '/settings': (_) => const SettingsPage(),
};
