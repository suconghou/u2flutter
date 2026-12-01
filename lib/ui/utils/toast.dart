import 'package:material_ui/material_ui.dart';

final navigatorKey = GlobalKey<NavigatorState>();
final toastOverlayKey = GlobalKey<OverlayState>();

OverlayEntry? _entry;
int _seq = 0;

void toast(String msg) {
  debugPrint('toast: $msg');
  final overlay = toastOverlayKey.currentState;
  if (overlay == null) return;

  _entry?.remove();
  _entry = null;
  final seq = ++_seq;

  final entry = OverlayEntry(
    builder: (context) {
      final width = MediaQuery.sizeOf(context).width;
      return IgnorePointer(
        child: Material(
          color: Colors.transparent,
          child: SafeArea(
            child: Align(
              alignment: const Alignment(0, 0.15),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: width * 0.78),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.82),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Text(
                      msg,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  _entry = entry;
  overlay.insert(entry);
  Future<void>.delayed(const Duration(seconds: 2), () {
    if (seq != _seq) return;
    entry.remove();
    if (_entry == entry) _entry = null;
  });
}
