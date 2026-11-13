import 'package:material_ui/material_ui.dart';

import '../widgets/dlna_device_list.dart';

class SharePage extends StatelessWidget {
  const SharePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('投屏助手')),
      body: const Padding(
        padding: EdgeInsets.fromLTRB(10, 20, 10, 20),
        child: DlnaDeviceList(),
      ),
    );
  }
}
