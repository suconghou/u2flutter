import 'dart:async';

import 'package:dlna_dart/dlna.dart';
import 'package:dlna_dart/xmlParser.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../utils/toast.dart';
import 'dlna_stream_items.dart';
import 'dlna_session.dart';

class DlnaDialog extends StatefulWidget {
  const DlnaDialog(this.dev, {super.key, this.videoId});
  final DLNADevice dev;
  final String? videoId;

  @override
  State<DlnaDialog> createState() => _DlnaDialogState();
}

class _DlnaDialogState extends State<DlnaDialog> {
  late final DlnaLease _lease;
  PositionParser? position;
  StreamSubscription<PositionParser>? positionSubscription;

  @override
  void initState() {
    super.initState();
    _lease = DlnaSession.instance.retain();
    unawaited(_call(() => _lease.ready));
    widget.dev.positionPoller.start();
    positionSubscription = widget.dev.currPosition.stream.listen((v) {
      if (mounted) setState(() => position = v);
    });
  }

  @override
  void dispose() {
    widget.dev.positionPoller.stop();
    positionSubscription?.cancel();
    _lease.release();
    super.dispose();
  }

  Future<void> _call(Future<void> Function() fn) async {
    try {
      await fn();
    } catch (e) {
      toast('$e');
    }
  }

  Future<void> _seek(int delta) async {
    try {
      final curr = await widget.dev.position();
      if (!mounted) return;
      setState(() => position = PositionParser(curr));
      await widget.dev.seekByCurrent(curr, delta);
    } catch (e) {
      toast('$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.dev.info.friendlyName,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          widget.dev.info.URLBase,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        _currUri(),
        const SizedBox(height: 12),
        _actions(),
      ],
    );
  }

  Widget _currUri() {
    final theme = Theme.of(context);
    if (position == null || position!.TrackURI.isEmpty) {
      return Text(
        '暂无正在播放的内容',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }
    final currUrl = position!.TrackURI;
    final shown = currUrl.length > 80
        ? '${currUrl.substring(0, 80)}...'
        : currUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('当前播放', style: TextStyle(color: theme.colorScheme.primary)),
        const SizedBox(height: 4),
        InkWell(
          onTap: () {
            Clipboard.setData(ClipboardData(text: position!.TrackURI));
            toast('已复制');
          },
          child: Text(shown, maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
        if (position!.AbsTime.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('${position!.AbsTime} / ${position!.TrackDuration}'),
        ],
      ],
    );
  }

  Widget _btn(String label, VoidCallback onPressed) {
    return FilledButton.tonal(
      onPressed: onPressed,
      style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
      child: Text(label),
    );
  }

  Widget _buttonRow(List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: children,
      ),
    );
  }

  void _openCastSheet() {
    final videoId = widget.videoId;
    final hasVideo = videoId != null && videoId.isNotEmpty;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              8 + MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: hasVideo
                ? DlnaStreamItems(widget.dev, videoId)
                : _UrlCastBody(dev: widget.dev),
          ),
        );
      },
    );
  }

  Widget _actions() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FilledButton(onPressed: _openCastSheet, child: const Text('投屏')),
        _buttonRow([
          _btn('播放', () => _call(widget.dev.play)),
          _btn('暂停', () => _call(widget.dev.pause)),
          _btn('停止', () => _call(widget.dev.stop)),
        ]),
        _buttonRow([
          _btn('快进10秒', () => _seek(10)),
          _btn('快退10秒', () => _seek(-10)),
        ]),
        _buttonRow([
          _btn('快进30秒', () => _seek(30)),
          _btn('快退30秒', () => _seek(-30)),
        ]),
      ],
    );
  }
}

class _UrlCastBody extends StatefulWidget {
  const _UrlCastBody({required this.dev});
  final DLNADevice dev;

  @override
  State<_UrlCastBody> createState() => _UrlCastBodyState();
}

class _UrlCastBodyState extends State<_UrlCastBody> {
  final _url = TextEditingController();

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final value = _url.text.trim();
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      toast('请输入 http 或 https 地址');
      return;
    }
    try {
      await widget.dev.setUrl(value);
      await widget.dev.play();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      toast('$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('投屏地址', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        TextField(
          controller: _url,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.go,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(
            hintText: 'http 或 https',
            prefixIcon: Icon(Icons.link),
            border: OutlineInputBorder(),
          ),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: _submit, child: const Text('开始投屏')),
      ],
    );
  }
}
