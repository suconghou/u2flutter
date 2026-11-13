import 'package:material_ui/material_ui.dart';

import 'video_grid.dart';
import 'async_body.dart';

class VideoListBuilder extends StatefulWidget {
  const VideoListBuilder(this.refresh, {super.key});
  final Future<dynamic> Function() refresh;

  @override
  State<VideoListBuilder> createState() => _VideoListBuilderState();
}

class _VideoListBuilderState extends State<VideoListBuilder> {
  late Future<dynamic> _refresh;

  @override
  void initState() {
    super.initState();
    _refresh = widget.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return AsyncBody(
      future: _refresh,
      onRetry: () => setState(() => _refresh = widget.refresh()),
      builder: (data) {
        final list = data['items'];
        if (list is List) {
          return Column(
            children: [
              for (final item in list) buildSingleVideoItem(context, item),
            ],
          );
        }
        return Center(child: Text('$data'));
      },
    );
  }
}
