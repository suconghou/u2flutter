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
  PositionParser? position;
  final videoUrl = TextEditingController();
  StreamSubscription<PositionParser>? positionSubscription;

  @override
  void initState() {
    super.initState();
    DlnaSession.instance.retain();
    widget.dev.positionPoller.start();
    positionSubscription = widget.dev.currPosition.stream.listen((v) {
      if (mounted) setState(() => position = v);
    });
  }

  @override
  void dispose() {
    widget.dev.positionPoller.stop();
    positionSubscription?.cancel();
    videoUrl.dispose();
    DlnaSession.instance.release();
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
    return SizedBox(
      height: (MediaQuery.sizeOf(context).height * 0.72).clamp(280.0, 430.0),
      width: MediaQuery.sizeOf(context).width * 0.86,
      child: ListView(
        children: [
          Text(
            widget.dev.info.friendlyName,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Text(
              widget.dev.info.URLBase,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          SizedBox(height: 160, child: _currUri()),
          _actions(),
        ],
      ),
    );
  }

  Widget _currUri() {
    if (position == null || position!.TrackURI.isEmpty) {
      return const Center(child: Text('暂无视频信息'));
    }
    final currUrl = position!.TrackURI;
    final shown = currUrl.length > 100
        ? '${currUrl.substring(0, 100)}...'
        : currUrl;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Card(
        elevation: 1,
        color: scheme.surfaceContainerHighest,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Align(
                alignment: Alignment.topLeft,
                child: Text('当前播放:', style: TextStyle(color: scheme.primary)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: InkWell(
                    onTap: () {
                      Clipboard.setData(
                        ClipboardData(text: position!.TrackURI),
                      );
                      toast('已复制');
                    },
                    child: Text(
                      shown,
                      style: TextStyle(fontSize: 12, color: scheme.tertiary),
                    ),
                  ),
                ),
              ),
              if (position!.AbsTime.isNotEmpty)
                Align(
                  alignment: Alignment.topLeft,
                  child: Text(
                    '${position!.AbsTime} / ${position!.TrackDuration}',
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _btn(String label, VoidCallback onPressed, {double width = 80}) {
    return SizedBox(
      width: width,
      height: 30,
      child: ElevatedButton(
        onPressed: onPressed,
        child: Text(label, style: const TextStyle(fontSize: 12)),
      ),
    );
  }

  Widget _actions() {
    final content = widget.videoId != null && widget.videoId!.isNotEmpty
        ? DlnaStreamItems(widget.dev, widget.videoId!)
        : Column(
            children: [
              TextField(
                controller: videoUrl,
                decoration: const InputDecoration(
                  icon: Icon(Icons.link),
                  labelText: 'http地址',
                ),
              ),
              OverflowBar(
                alignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: () async {
                      final v = videoUrl.text.trim();
                      if (v.isEmpty) {
                        toast('请输入http地址');
                        return;
                      }
                      try {
                        await widget.dev.setUrl(v);
                        await widget.dev.play();
                        if (!mounted) return;
                        Navigator.pop(context);
                      } catch (e) {
                        toast('$e');
                      }
                    },
                    child: const Text('确认'),
                  ),
                ],
              ),
            ],
          );

    return Column(
      children: [
        OverflowBar(
          alignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () => showModalBottomSheet(
                isScrollControlled: true,
                context: context,
                builder: (ctx) => SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      10,
                      10,
                      10,
                      MediaQuery.viewInsetsOf(ctx).bottom,
                    ),
                    child: content,
                  ),
                ),
              ),
              child: const Text('投屏'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        OverflowBar(
          alignment: MainAxisAlignment.center,
          children: [
            _btn('播放', () => _call(widget.dev.play)),
            _btn('暂停', () => _call(widget.dev.pause)),
            _btn('停止', () => _call(widget.dev.stop)),
          ],
        ),
        const SizedBox(height: 10),
        OverflowBar(
          alignment: MainAxisAlignment.center,
          children: [
            _btn('快进10秒', () => _seek(10), width: 100),
            _btn('快退10秒', () => _seek(-10), width: 100),
          ],
        ),
        const SizedBox(height: 10),
        OverflowBar(
          alignment: MainAxisAlignment.center,
          children: [
            _btn('快进30秒', () => _seek(30), width: 100),
            _btn('快退30秒', () => _seek(-30), width: 100),
          ],
        ),
      ],
    );
  }
}
