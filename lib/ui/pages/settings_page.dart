import 'package:material_ui/material_ui.dart';

import '../../api/index.dart';
import '../../stream/http.dart';
import '../../utils/store.dart';
import '../utils/toast.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final videoUrl = TextEditingController();
  final baseUrl = TextEditingController();
  late final Future<void> _init = _load();

  Future<void> _load() async {
    final v = await Store.getString(PrefKeys.videoUrl) ?? '';
    final b = await Store.getString(PrefKeys.baseUrl) ?? '';
    if (!mounted) return;
    videoUrl.text = v;
    baseUrl.text = b;
  }

  @override
  void dispose() {
    videoUrl.dispose();
    baseUrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final apiText = baseUrl.text.trim();
    final videoText = videoUrl.text.trim();
    if (apiText.isEmpty) {
      await Store.remove(PrefKeys.baseUrl);
    } else {
      await Store.setString(PrefKeys.baseUrl, apiText);
    }
    if (videoText.isEmpty) {
      await Store.remove(PrefKeys.videoUrl);
    } else {
      await Store.setString(PrefKeys.videoUrl, videoText);
    }
    await api.reloadConfig();
    await LocalStreamProxy.instance.reset();
    if (mounted) toast('保存成功');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('系统设置')),
      body: FutureBuilder(
        future: _init,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => toast('${snapshot.error}'),
                child: const Text('加载失败'),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 20),
            children: [
              const Text('配置为空,则使用系统默认值'),
              TextField(
                controller: baseUrl,
                decoration: const InputDecoration(
                  icon: Icon(Icons.api),
                  labelText: '内容API服务',
                ),
              ),
              TextField(
                controller: videoUrl,
                decoration: const InputDecoration(
                  icon: Icon(Icons.analytics),
                  labelText: '视频解析服务',
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: SizedBox(
                  height: 40,
                  child: ElevatedButton(
                    onPressed: _save,
                    child: const Text('保存'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
