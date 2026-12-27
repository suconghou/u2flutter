import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../tv/player.dart';
import '../tv/tv.dart';
import '../utils/toast.dart';
import '../widgets/video_stream_player.dart';

enum _FrameRatio {
  standard('4:3', 4 / 3),
  wide('16:9', 16 / 9),
  widescreen('16:10', 16 / 10);

  const _FrameRatio(this.label, this.value);
  final String label;
  final double value;
}

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key});

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  static const _historyLimit = 20;

  final _urlController = TextEditingController();
  final _urls = <String>[];
  var _url = '';
  var _ratio = _FrameRatio.wide;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  bool _playable(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty) return false;
    return uri.scheme == 'http' || uri.scheme == 'https';
  }

  void _remember(String value) {
    _urls.remove(value);
    _urls.insert(0, value);
    if (_urls.length > _historyLimit) {
      _urls.removeRange(_historyLimit, _urls.length);
    }
  }

  void _play(String raw) {
    final value = raw.trim();
    if (!_playable(value)) {
      toast('请输入 http 或 https 地址');
      return;
    }
    _urlController.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    _remember(value);
    if (TvScope.of(context)) {
      setState(() => _url = value);
      FocusScope.of(context).unfocus();
      Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) =>
              Scaffold(body: TvPlayer(value, Uri.parse(value).host)),
        ),
      );
      return;
    }
    if (_url != value) {
      setState(() => _url = value);
      return;
    }
    setState(() => _url = '');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _url = value);
    });
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (!mounted) return;
    if (text.isEmpty) {
      toast('剪贴板是空的');
      return;
    }
    _urlController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> _copy(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    toast('已复制');
  }

  void _remove(String value) {
    setState(() {
      _urls.remove(value);
      if (_url == value) _url = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tv = TvScope.of(context);
    final player = _url.isEmpty
        ? const ColoredBox(
            color: Colors.black,
            child: Center(
              child: Text('输入地址后播放', style: TextStyle(color: Colors.white70)),
            ),
          )
        : VideoStreamPlayer(_url, '', key: ValueKey(_url));

    if (!tv && MediaQuery.orientationOf(context) == Orientation.landscape) {
      return Scaffold(
        resizeToAvoidBottomInset: false,
        body: SizedBox.expand(child: player),
      );
    }

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(title: const Text('播放地址')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final ideal = constraints.maxWidth / _ratio.value;
          final playerHeight = math
              .min(ideal, math.max(0, constraints.maxHeight - 220))
              .toDouble();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!tv) SizedBox(height: playerHeight, child: player),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.only(
                    left: tv ? constraints.maxWidth * .12 : 0,
                    right: tv ? constraints.maxWidth * .12 : 0,
                    bottom: MediaQuery.paddingOf(context).bottom,
                  ),
                  children: [
                    if (!tv)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: SegmentedButton<_FrameRatio>(
                          showSelectedIcon: false,
                          segments: [
                            for (final item in _FrameRatio.values)
                              ButtonSegment(
                                value: item,
                                label: Text(item.label),
                              ),
                          ],
                          selected: {_ratio},
                          onSelectionChanged: (value) =>
                              setState(() => _ratio = value.first),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: TextField(
                        controller: _urlController,
                        autofocus: tv,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.go,
                        autocorrect: false,
                        enableSuggestions: false,
                        scrollPadding: const EdgeInsets.all(80),
                        decoration: InputDecoration(
                          hintText: '输入 http 或 https 播放地址',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            tooltip: '粘贴',
                            onPressed: _paste,
                            icon: const Icon(Icons.content_paste_outlined),
                          ),
                        ),
                        onSubmitted: _play,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: FilledButton.icon(
                        onPressed: () => _play(_urlController.text),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('播放'),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
                      child: Row(
                        children: [
                          Text('最近播放', style: theme.textTheme.titleSmall),
                          const Spacer(),
                          TextButton(
                            onPressed: _urls.isEmpty
                                ? null
                                : () => setState(() {
                                    _urls.clear();
                                    _url = '';
                                  }),
                            child: const Text('清空'),
                          ),
                        ],
                      ),
                    ),
                    if (_urls.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Text(
                          '播放过的地址会留在这里',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      for (final item in _urls)
                        ListTile(
                          selected: item == _url,
                          title: Text(
                            item,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => _play(item),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: '复制',
                                onPressed: () => _copy(item),
                                icon: const Icon(Icons.copy_outlined, size: 20),
                              ),
                              IconButton(
                                tooltip: '删除',
                                onPressed: () => _remove(item),
                                icon: const Icon(Icons.close, size: 20),
                              ),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
