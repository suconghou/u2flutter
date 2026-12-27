import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

const tvBackground = Color(0xFF0D0E18);
const tvAccent = Color(0xFFB9B3FF);
const tvMuted = Color(0xFFBCBECE);

/// Only installed for TV launches. A phone in landscape keeps the touch UI.
class TvScope extends InheritedWidget {
  const TvScope({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TvScope>() != null;

  @override
  bool updateShouldNotify(TvScope oldWidget) => false;
}

double tvScale(BuildContext context) =>
    (MediaQuery.sizeOf(context).width / 1000).clamp(0.8, 1.75);

double tvMargin(BuildContext context) =>
    MediaQuery.sizeOf(context).width * .045;

ThemeData tvTheme() {
  final colors = ColorScheme.fromSeed(
    seedColor: tvAccent,
    brightness: Brightness.dark,
    primary: tvAccent,
    surface: tvBackground,
    surfaceContainerHigh: const Color(0xFF232536),
  );
  return ThemeData(
    colorScheme: colors,
    scaffoldBackgroundColor: tvBackground,
    focusColor: const Color(0x666F65EB),
    appBarTheme: const AppBarTheme(
      backgroundColor: tvBackground,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: 66,
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: tvAccent,
      unselectedLabelColor: tvMuted,
      overlayColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? const Color(0xFF443E78)
            : null,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? const Color(0xFF5246BA)
              : null,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? const Color(0xFF413980)
              : null,
        ),
      ),
    ),
  );
}

bool tvSelect(LogicalKeyboardKey key) =>
    key == LogicalKeyboardKey.select ||
    key == LogicalKeyboardKey.enter ||
    key == LogicalKeyboardKey.numpadEnter ||
    key == LogicalKeyboardKey.gameButtonA ||
    key == LogicalKeyboardKey.gameButtonSelect ||
    key == LogicalKeyboardKey.space;

/// A single traversal target shared by D-pad, keyboard and pointer input.
class TvFocus extends StatefulWidget {
  const TvFocus({
    super.key,
    required this.onTap,
    required this.builder,
    this.autofocus = false,
    this.onMore,
    this.onFocus,
    this.node,
    this.onKey,
  });

  final VoidCallback onTap;
  final VoidCallback? onMore;
  final VoidCallback? onFocus;
  final bool autofocus;
  final FocusNode? node;
  final FocusOnKeyEventCallback? onKey;
  final Widget Function(bool active) builder;

  @override
  State<TvFocus> createState() => _TvFocusState();
}

class _TvFocusState extends State<TvFocus> {
  bool _focused = false;
  bool _hover = false;
  Timer? _hold;

  @override
  void dispose() {
    _hold?.cancel();
    super.dispose();
  }

  void _onFocus(bool value) {
    setState(() => _focused = value);
    if (!value) {
      _hold?.cancel();
      return;
    }
    if (widget.onFocus != null) {
      widget.onFocus!();
    } else {
      Scrollable.ensureVisible(
        context,
        alignment: 0.45,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
      );
    }
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (tvSelect(key)) {
      if (event is KeyDownEvent) {
        if (widget.onMore == null) {
          widget.onTap();
        } else {
          _hold?.cancel();
          _hold = Timer(const Duration(milliseconds: 550), () {
            if (mounted && _focused) widget.onMore?.call();
          });
        }
      } else if (event is KeyRepeatEvent && (_hold?.isActive ?? false)) {
        _hold!.cancel();
        widget.onMore?.call();
      } else if (event is KeyUpEvent && (_hold?.isActive ?? false)) {
        _hold!.cancel();
        widget.onTap();
      }
      return KeyEventResult.handled;
    }
    if (widget.onMore != null && key == LogicalKeyboardKey.contextMenu) {
      if (event is KeyDownEvent) widget.onMore!();
      return KeyEventResult.handled;
    }
    return widget.onKey?.call(node, event) ?? KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: widget.node,
    autofocus: widget.autofocus,
    descendantsAreFocusable: false,
    onFocusChange: _onFocus,
    onKeyEvent: _key,
    child: Semantics(
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onLongPress: widget.onMore,
          child: widget.builder(_focused || _hover),
        ),
      ),
    ),
  );
}

class TvButton extends StatelessWidget {
  const TvButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.iconOnly = false,
    this.selected = false,
    this.autofocus = false,
    this.node,
    this.onFocus,
    this.onKey,
    this.plain = false,
  });

  final String label;
  final IconData? icon;
  final bool iconOnly;
  final bool selected;
  final bool autofocus;
  final bool plain;
  final FocusNode? node;
  final VoidCallback onTap;
  final VoidCallback? onFocus;
  final FocusOnKeyEventCallback? onKey;

  @override
  Widget build(BuildContext context) {
    final s = tvScale(context);
    return TvFocus(
      onTap: onTap,
      onFocus: onFocus,
      node: node,
      onKey: onKey,
      autofocus: autofocus,
      builder: (active) {
        final color = active
            ? tvBackground
            : selected
            ? tvAccent
            : Colors.white;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 130),
          height: 39 * s,
          constraints: BoxConstraints(minWidth: 39 * s),
          padding: EdgeInsets.symmetric(horizontal: (iconOnly ? 0 : 15) * s),
          decoration: BoxDecoration(
            color: active
                ? Colors.white
                : selected
                ? const Color(0xFF302D53)
                : plain
                ? Colors.transparent
                : const Color(0xFF272939),
            borderRadius: BorderRadius.circular(30 * s),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null)
                Icon(
                  icon,
                  size: 21 * s,
                  color: color,
                  semanticLabel: iconOnly ? label : null,
                ),
              if (icon != null && !iconOnly) SizedBox(width: 7 * s),
              if (!iconOnly)
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15 * s,
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
