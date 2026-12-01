import 'package:dlna_dart/dlna.dart';
import 'package:material_ui/material_ui.dart';

import '../../stream/http.dart';
import '../utils/toast.dart';

const _qualities = [(1, '标清'), (2, '高清'), (3, '仅音频'), (4, '仅视频')];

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
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('选择画质', style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        for (final (type, label) in _qualities)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(label),
            trailing: const Icon(Icons.cast),
            onTap: () async {
              try {
                final url = await LocalStreamProxy.instance.remoteWebm(
                  videoId,
                  prefer: preferFor(type),
                );
                debugPrint('DLNA cast url: $url');
                await dev.setUrl(url);
                await dev.play();
                if (context.mounted) Navigator.pop(context);
              } catch (e, st) {
                debugPrint('DLNA cast failed: $e');
                debugPrint('$st');
                toast('$e');
              }
            },
          ),
      ],
    );
  }
}
