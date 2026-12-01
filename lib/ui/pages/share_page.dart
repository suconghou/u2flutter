import 'package:material_ui/material_ui.dart';

import '../widgets/dlna_device_list.dart';

class SharePage extends StatelessWidget {
  const SharePage({super.key});

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      appBar: AppBar(title: const Text('投屏助手')),
      body: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 8 + bottom),
        child: const DlnaDeviceList(),
      ),
    );
  }
}
