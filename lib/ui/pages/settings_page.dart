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
  final _videoUrl = TextEditingController();
  final _baseUrl = TextEditingController();
  late Future<void> _init = _load();
  var _saving = false;

  Future<void> _load() async {
    final video = await Store.getString(PrefKeys.videoUrl) ?? '';
    final base = await Store.getString(PrefKeys.baseUrl) ?? '';
    if (!mounted) return;
    _videoUrl.text = video;
    _baseUrl.text = base;
  }

  @override
  void dispose() {
    _videoUrl.dispose();
    _baseUrl.dispose();
    super.dispose();
  }

  String? _invalidUrl(String value, {required bool many}) {
    if (value.isEmpty) return null;
    final parts = many
        ? value
              .split(';')
              .map((item) => item.trim())
              .where((item) => item.isNotEmpty)
        : [value];
    for (final part in parts) {
      final uri = Uri.tryParse(part);
      final scheme = uri?.scheme;
      if (uri == null ||
          uri.host.isEmpty ||
          (scheme != 'http' && scheme != 'https')) {
        return '请输入 http 或 https 地址';
      }
    }
    return null;
  }

  Future<void> _save() async {
    if (_saving) return;
    final apiText = _baseUrl.text.trim();
    final videoText = _videoUrl.text.trim();
    final error =
        _invalidUrl(apiText, many: false) ?? _invalidUrl(videoText, many: true);
    if (error != null) {
      toast(error);
      return;
    }
    setState(() => _saving = true);
    try {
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
    } catch (e) {
      if (mounted) toast('$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _restore() {
    _baseUrl.clear();
    _videoUrl.clear();
    toast('已恢复为内置地址，点保存后生效');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      appBar: AppBar(title: const Text('系统设置')),
      body: FutureBuilder<void>(
        future: _init,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() => _init = _load()),
                child: const Text('加载失败，点击重试'),
              ),
            );
          }
          return ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
            children: [
              Text('服务地址', style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                '留空使用内置服务。视频解析可填写多个地址，用英文分号隔开。',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _baseUrl,
                keyboardType: TextInputType.url,
                autocorrect: false,
                enableSuggestions: false,
                scrollPadding: const EdgeInsets.all(96),
                decoration: const InputDecoration(
                  labelText: '内容 API',
                  hintText: defaultApiBase,
                  helperText: '目录、搜索和频道',
                  prefixIcon: Icon(Icons.cloud_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _videoUrl,
                keyboardType: TextInputType.url,
                autocorrect: false,
                enableSuggestions: false,
                minLines: 2,
                maxLines: 4,
                scrollPadding: const EdgeInsets.all(96),
                decoration: const InputDecoration(
                  labelText: '视频解析',
                  hintText: defaultStreamBase,
                  helperText: '播放和投屏使用的镜像',
                  prefixIcon: Icon(Icons.movie_outlined),
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_saving ? '正在保存' : '保存'),
              ),
              const SizedBox(height: 4),
              TextButton(onPressed: _restore, child: const Text('恢复内置地址')),
            ],
          );
        },
      ),
    );
  }
}
