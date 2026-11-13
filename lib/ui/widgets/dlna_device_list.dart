import 'dart:async';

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
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.42,
            child: DlnaDeviceList(videoId: videoId),
          ),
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
  DeviceManager? m;
  StreamSubscription<Map<String, DLNADevice>>? _sub;
  Map<String, DLNADevice> deviceList = {};

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      m = await DlnaSession.instance.retain();
      if (!mounted) {
        DlnaSession.instance.release();
        return;
      }
      _sub = m!.devices.stream.listen((dlist) {
        if (mounted) setState(() => deviceList = Map.of(dlist));
      });
      await _pullToRefresh();
    } catch (e) {
      if (mounted) toast('$e');
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    DlnaSession.instance.release();
    super.dispose();
  }

  Future<void> _pullToRefresh() async {
    final current = m?.deviceList;
    if (current == null) return;
    if (mounted) setState(() => deviceList = Map.of(current));
  }

  @override
  Widget build(BuildContext context) {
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
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () {
          if (!support) {
            toast('该设备不支持投屏');
            return;
          }
          showDialog(
            context: context,
            useRootNavigator: true,
            builder: (_) => SimpleDialog(
              children: [DlnaDialog(device, videoId: widget.videoId)],
            ),
          );
        },
        child: Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 16, left: 16, bottom: 30),
                child: CircleAvatar(child: Icon(icon)),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        top: 8,
                        left: 16,
                        right: 16,
                      ),
                      child: Text(
                        subtitle,
                        softWrap: false,
                        maxLines: 2,
                        overflow: TextOverflow.fade,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
