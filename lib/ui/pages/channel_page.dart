import 'package:material_ui/material_ui.dart';

import '../../api/index.dart';
import '../../model/video.dart';
import '../widgets/async_body.dart';
import 'channel_tab_page.dart';

class ChannelPage extends StatefulWidget {
  const ChannelPage({super.key});

  @override
  State<ChannelPage> createState() => _ChannelPageState();
}

class _ChannelPageState extends State<ChannelPage> {
  String? _cid;
  late Future<PageData> _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final argument = ModalRoute.of(context)?.settings.arguments;
    final cid = argument is String ? argument : '';
    if (_cid != cid) {
      _cid = cid;
      _future = cid.isEmpty
          ? Future.value(const PageData([]))
          : api.channels(cid);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PageData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            !snapshot.hasError) {
          final items = snapshot.data!.items;
          if (items.isNotEmpty) {
            return ChannelTabPage(items[0]);
          }
          return Scaffold(
            appBar: AppBar(title: const Text('频道')),
            body: const EmptyTip('无数据'),
          );
        }
        return Scaffold(
          appBar: AppBar(title: const Text('频道')),
          body: snapshot.hasError
              ? Center(
                  child: TextButton(
                    onPressed: () => setState(() {
                      _future = api.channels(_cid ?? '');
                    }),
                    child: const Text('加载失败，点击重试'),
                  ),
                )
              : const Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}
