import 'package:material_ui/material_ui.dart';

import '../../api/index.dart';
import '../../stream/http.dart';
import '../../utils/data_helper.dart';
import '../../utils/video_info.dart';
import '../utils/toast.dart';
import '../widgets/dlna_device_list.dart';
import '../widgets/video_list_builder.dart';
import '../widgets/video_stream_player.dart';
import '../widgets/async_body.dart';

enum VideoAction { fav, dlna, favchannel }

class PlayPage extends StatefulWidget {
  const PlayPage({super.key});

  @override
  State<PlayPage> createState() => _PlayPageState();
}

class _PlayPageState extends State<PlayPage> {
  Object? _item;
  var _videoId = '';
  Future<String>? _mpd;
  final _playerKey = GlobalKey();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final item = ModalRoute.of(context)?.settings.arguments;
    final videoId = getVideoId(item);
    if (_item != null && videoId == _videoId) return;
    _item = item;
    _videoId = videoId;
    final live = duration(item) == '直播';
    _mpd = videoId.isEmpty || live
        ? null
        : LocalStreamProxy.instance.mpdUrl(videoId);
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    final videoId = _videoId;
    final title = getVideoTitle(item);
    final desc = getVideoDesc(item);
    final pubTime = pubAt(item);
    final count = viewCount(item);
    final dur = duration(item);
    final cid = getChannelId(item);
    final ctitle = getChannelTitle(item);
    if (videoId.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('播放')),
        body: const EmptyTip('无效视频'),
      );
    }
    if (dur == '直播') {
      return Scaffold(
        appBar: AppBar(title: Text(title), actions: [RightMenu(videoId, cid)]),
        body: const EmptyTip('暂不支持直播'),
      );
    }
    final player = AsyncBody<String>(
      key: _playerKey,
      future: _mpd!,
      onRetry: () => setState(() {
        _mpd = LocalStreamProxy.instance.mpdUrl(videoId);
      }),
      builder: (url) => VideoStreamPlayer(url, title, key: ValueKey(url)),
    );

    if (MediaQuery.orientationOf(context) == Orientation.landscape) {
      return Scaffold(body: SizedBox.expand(child: player));
    }

    final channelLink = cid.isNotEmpty && ctitle.isNotEmpty
        ? InkWell(
            onTap: () =>
                Navigator.pushNamed(context, '/channel', arguments: cid),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                ctitle,
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          )
        : const SizedBox(height: 2);

    Future fn() => api.relatedVideo(relatedToVideoId: videoId);

    return Scaffold(
      appBar: AppBar(title: Text(title), actions: [RightMenu(videoId, cid)]),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 15, 0, 10),
            child: Text(title, style: const TextStyle(fontSize: 18)),
          ),
          const SizedBox(height: 10),
          AspectRatio(aspectRatio: 16 / 9, child: player),
          ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 15, 0, 0),
              child: Column(
                children: [
                  Align(alignment: Alignment.topLeft, child: channelLink),
                  Row(
                    children: [
                      Flexible(child: Text('发布于$pubTime')),
                      const SizedBox(width: 8),
                      Text(
                        dur,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          count,
                          style: const TextStyle(fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 10),
                      child: Text(
                        desc,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: EdgeInsets.only(left: 10),
                      child: Text('相关视频', style: TextStyle(fontSize: 18)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  VideoListBuilder(fn),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RightMenu extends StatefulWidget {
  const RightMenu(this.videoId, this.cid, {super.key});
  final String videoId;
  final String cid;

  @override
  State<RightMenu> createState() => _RightMenuState();
}

class _RightMenuState extends State<RightMenu> {
  late Future<List<Set<String>>> _future = myFav();

  Future<List<Set<String>>> myFav() async => [
    await getFavVIds(),
    await getFavCIds(),
  ];

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }
        if (snapshot.hasError) {
          return IconButton(
            onPressed: () => toast('${snapshot.error}'),
            icon: const Icon(Icons.error_outline),
          );
        }
        final vids = snapshot.data![0];
        final cids = snapshot.data![1];
        final hasFav = vids.contains(widget.videoId);
        final hasFavCid = cids.contains(widget.cid);
        return PopupMenuButton<VideoAction>(
          onSelected: (result) async {
            switch (result) {
              case VideoAction.dlna:
                await showDlnaDeviceSheet(context, videoId: widget.videoId);
                return;
              case VideoAction.fav:
                if (hasFav) {
                  await delFavVIds(widget.videoId);
                  toast('已取消收藏');
                } else {
                  await addFavVIds(widget.videoId);
                  toast('已加入收藏');
                }
              case VideoAction.favchannel:
                if (hasFavCid) {
                  await delFavCIds(widget.cid);
                  toast('已取消收藏此频道');
                } else {
                  await addFavCIds(widget.cid);
                  toast('已收藏此频道');
                }
            }
            if (mounted) setState(() => _future = myFav());
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: VideoAction.dlna, child: Text('投屏助手')),
            PopupMenuItem(
              value: VideoAction.fav,
              child: Text(hasFav ? '取消收藏此视频' : '收藏此视频'),
            ),
            PopupMenuItem(
              value: VideoAction.favchannel,
              enabled: widget.cid.isNotEmpty,
              child: Text(hasFavCid ? '取消收藏此频道' : '收藏此频道'),
            ),
          ],
        );
      },
    );
  }
}
