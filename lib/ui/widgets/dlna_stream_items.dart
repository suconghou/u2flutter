import 'package:dlna_dart/dlna.dart';
import 'package:material_ui/material_ui.dart';

import '../../stream/http.dart';
import '../utils/toast.dart';

const _qualities = [(1, '标清'), (2, '高清'), (3, '仅音频模式'), (4, '仅视频模式')];

class DlnaStreamItems extends StatelessWidget {
  const DlnaStreamItems(this.dev, this.videoId, {super.key});
  final DLNADevice dev;
  final String videoId;

  String preferFor(int type) => switch (type) {
    1 => '18,59,22,37',
    2 => '37,22,59,18',
    3 => '251,250,140,599',
    _ => '247,244,243,136,135',
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (type, label) in _qualities)
          InkWell(
            onTap: () async {
              try {
                final url = await LocalStreamProxy.instance.remoteWebm(
                  videoId,
                  prefer: preferFor(type),
                );
                await dev.setUrl(url);
                await dev.play();
              } catch (e) {
                toast('$e');
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 5),
              child: Align(alignment: Alignment.centerLeft, child: Text(label)),
            ),
          ),
      ],
    );
  }
}
