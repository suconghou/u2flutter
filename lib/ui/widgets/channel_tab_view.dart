import 'package:material_ui/material_ui.dart';

import '../../api/index.dart';
import '../../model/video.dart';
import '../pages/paged_state.dart';
import 'channel_playlist.dart';
import 'video_grid.dart';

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
  Future<PageData> fetchPage(String pageToken, {required bool refresh}) =>
      switch (widget.ctype) {
        ChannelTab.playlist => api.playlistsInChannel(
          channelId: widget.channelId,
          pageToken: pageToken,
          refresh: refresh,
        ),
        ChannelTab.upload || ChannelTab.favorite => api.playlistItems(
          playlistId: widget.channelId,
          pageToken: pageToken,
          refresh: refresh,
        ),
      };

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return pagedBody(
      sliverBuilder: widget.ctype == ChannelTab.playlist
          ? ChannelPlayList.new
          : VideoGrid.new,
    );
  }

  @override
  bool get wantKeepAlive => true;
}
