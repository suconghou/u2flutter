import 'package:material_ui/material_ui.dart';

import '../../api/index.dart';
import '../pages/paged_state.dart';
import 'channel_playlist.dart';
import 'video_grid.dart';
import 'async_body.dart';

enum ChannelTab { upload, favorite, playlist }

class ChannelTabView extends StatefulWidget {
  const ChannelTabView(this.ctype, this.channelId, {super.key});
  final ChannelTab ctype;
  final String channelId;

  @override
  State<ChannelTabView> createState() => _ChannelTabViewState();
}

class _ChannelTabViewState extends State<ChannelTabView>
    with AutomaticKeepAliveClientMixin, PagedListMixin {
  @override
  Future<dynamic> fetchPage(String pageToken) => switch (widget.ctype) {
    ChannelTab.playlist => api.playlistsInChannel(
      channelId: widget.channelId,
      pageToken: pageToken,
    ),
    ChannelTab.upload || ChannelTab.favorite => api.playlistItems(
      playlistId: widget.channelId,
      pageToken: pageToken,
    ),
  };

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return AsyncBody(
      future: firstLoad,
      onRetry: () => setState(() => firstLoad = refresh()),
      builder: (_) {
        final child = items.isEmpty
            ? const SizedBox(height: 160, child: EmptyTip('无数据'))
            : switch (widget.ctype) {
                ChannelTab.playlist => ChannelPlayList(items),
                ChannelTab.upload ||
                ChannelTab.favorite => VideoGridWidget(items, primary: false),
              };
        return pagedBody(child: child);
      },
    );
  }

  @override
  bool get wantKeepAlive => true;
}
