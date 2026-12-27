import 'package:material_ui/material_ui.dart';

import '../../model/video.dart';
import '../../utils/favorites.dart';
import '../../utils/video_info.dart';
import '../utils/favorite_actions.dart';
import '../utils/toast.dart';
import '../widgets/dlna_device_list.dart';

typedef TvOption = (IconData, String, Future<void> Function());

Future<void> showTvOptions(
  BuildContext context,
  String title,
  List<TvOption> options,
) async {
  final selected = await showDialog<int>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
      children: [
        for (final (index, option) in options.indexed)
          ListTile(
            leading: Icon(option.$1),
            title: Text(option.$2),
            autofocus: index == 0,
            focusColor: const Color(0xFF554CAA),
            onTap: () => Navigator.pop(context, index),
          ),
      ],
    ),
  );
  if (context.mounted && selected != null) await options[selected].$3();
}

Future<void> showVideoActions(BuildContext context, VideoItem item) async {
  final id = getVideoId(item);
  final channel = getChannelId(item);
  if (id.isEmpty && channel.isEmpty) {
    toast('无效视频');
    return;
  }
  final saved = await readFavoriteStatus(id, channel);
  if (!context.mounted) return;
  if (saved == null) toast('无法读取收藏');
  final nav = Navigator.of(context);
  await showTvOptions(context, getVideoTitle(item), [
    if (channel.isNotEmpty)
      (
        Icons.account_circle_outlined,
        '进入频道',
        () => nav.pushNamed<void>('/channel', arguments: channel),
      ),
    if (id.isNotEmpty && saved != null)
      (
        saved.video ? Icons.favorite : Icons.favorite_border,
        saved.video ? '取消收藏视频' : '收藏视频',
        () => toggleFavorite(Favorites.videos, id, saved.video),
      ),
    if (channel.isNotEmpty && saved != null)
      (
        Icons.subscriptions_outlined,
        saved.channel ? '取消收藏频道' : '收藏频道',
        () => toggleFavorite(Favorites.channels, channel, saved.channel),
      ),
    if (id.isNotEmpty) ...[
      (
        Icons.video_library_outlined,
        '相关视频',
        () => nav.pushNamed<void>('/related', arguments: id),
      ),
      (Icons.cast, '投屏助手', () => showDlnaDeviceSheet(context, videoId: id)),
    ],
  ]);
}
