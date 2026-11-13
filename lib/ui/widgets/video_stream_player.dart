import 'package:material_ui/material_ui.dart';
import 'package:u2flutter_player/u2flutter_player.dart';

class VideoStreamPlayer extends StatelessWidget {
  const VideoStreamPlayer(this.url, this.title, {super.key});

  final String url;
  final String title;

  @override
  Widget build(BuildContext context) {
    return VideoPlayerUI(opts: PlayerOpts(url), title: title);
  }
}
