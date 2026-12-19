import 'package:dlna_dart/dlna.dart';

class DlnaSession {
  DlnaSession([DLNAManager? searcher]) : _searcher = searcher ?? DLNAManager();
  static final instance = DlnaSession();

  final DLNAManager _searcher;
  Future<DeviceManager>? _active;
  int _refs = 0;

  DlnaLease retain() {
    final ready = _active ??= _searcher.start();
    _refs++;
    return DlnaLease._(ready, () {
      if (--_refs != 0) return;
      _active = null;
      _searcher.stop();
    });
  }
}

/// A widget can be disposed before discovery has finished starting.
class DlnaLease {
  DlnaLease._(this.ready, this._release);

  final Future<DeviceManager> ready;
  void Function()? _release;

  void release() {
    _release?.call();
    _release = null;
  }
}
