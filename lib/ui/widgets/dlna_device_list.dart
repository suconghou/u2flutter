import 'dart:async';
import 'dart:math' as math;

import 'package:dlna_dart/dlna.dart';
import 'package:material_ui/material_ui.dart';

import '../utils/toast.dart';
import 'dlna_dialog.dart';
import 'dlna_session.dart';

Future<void> showDlnaDeviceSheet(BuildContext context, {String? videoId}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      final bottom = MediaQuery.paddingOf(context).bottom;
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 8 + bottom),
        child: SizedBox(
          height: math
              .min(360, MediaQuery.sizeOf(context).height * 0.45)
              .toDouble(),
          child: DlnaDeviceList(videoId: videoId),
        ),
      );
    },
  );
}

class DlnaDeviceList extends StatefulWidget {
  const DlnaDeviceList({super.key, this.videoId});
  final String? videoId;

  @override
  State<DlnaDeviceList> createState() => _DlnaDeviceListState();
}

class _DlnaDeviceListState extends State<DlnaDeviceList> {
  DlnaLease? _lease;
  DeviceManager? _manager;
  bool _failed = false;
  StreamSubscription<Map<String, DLNADevice>>? _sub;
  Map<String, DLNADevice> deviceList = {};

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final lease = _lease = DlnaSession.instance.retain();
    try {
      final manager = await lease.ready;
      if (!mounted) return;
      _manager = manager;
      _sub = manager.devices.stream.listen((dlist) {
        if (mounted) setState(() => deviceList = Map.of(dlist));
      });
      await _pullToRefresh();
    } catch (e) {
      lease.release();
      if (!mounted) return;
      setState(() => _failed = true);
      toast('$e');
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _lease?.release();
    super.dispose();
  }

  Future<void> _pullToRefresh() async {
    final current = _manager?.deviceList;
    if (current == null) return;
    if (mounted) setState(() => deviceList = Map.of(current));
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return Center(
        child: TextButton(
          onPressed: () {
            setState(() => _failed = false);
            _init();
          },
          child: const Text('设备搜索失败，点击重试'),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _pullToRefresh,
      child: deviceList.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 80),
                Center(child: CircularProgressIndicator()),
                SizedBox(height: 16),
                Center(child: Text('正在搜索投屏设备…')),
              ],
            )
          : ListView(
              children: [
                for (final e in deviceList.entries) _buildItem(e.key, e.value),
              ],
            ),
    );
  }

  Widget _buildItem(String uri, DLNADevice device) {
    final title = device.info.friendlyName;
    final subtitle = '$uri\n${device.info.deviceType}';
    final s = subtitle.toLowerCase();
    final support =
        s.contains('mediarenderer') ||
        s.contains('avtransport') ||
        s.contains('mediaserver');
    final scheme = Theme.of(context).colorScheme;
    final icon = support ? Icons.wifi : Icons.router;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: support
                ? scheme.primaryContainer
                : scheme.surfaceContainerHighest,
            child: Icon(icon, color: scheme.onPrimaryContainer),
          ),
          title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          onTap: () {
            if (!support) {
              toast('该设备不支持投屏');
              return;
            }
            showDialog(
              context: context,
              useRootNavigator: true,
              builder: (_) => Dialog(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                  child: DlnaDialog(device, videoId: widget.videoId),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
