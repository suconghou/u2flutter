import 'package:dlna_dart/dlna.dart';

class DlnaSession {
  DlnaSession._();
  static final instance = DlnaSession._();

  final _searcher = DLNAManager();
  DeviceManager? manager;
  Future<DeviceManager>? _starting;
  int _refs = 0;

  Future<DeviceManager> retain() async {
    _refs++;
    try {
      if (manager != null) return manager!;
      _starting ??= _start();
      return await _starting!;
    } catch (_) {
      _starting = null;
      release();
      rethrow;
    }
  }

  Future<DeviceManager> _start() async {
    final started = await _searcher.start();
    manager = started;
    return started;
  }

  void release() {
    if (_refs == 0) return;
    _refs--;
    if (_refs > 0) return;
    _searcher.stop();
    manager = null;
    _starting = null;
  }
}
