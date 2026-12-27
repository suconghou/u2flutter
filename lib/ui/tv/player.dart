import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../model/video.dart';
import 'tv.dart';
import 'video_actions.dart';

/// TV is always fullscreen. Back leaves the route without rotating the device.
class TvPlayer extends StatefulWidget {
  const TvPlayer(this.url, this.title, {super.key, this.item});
  final String url;
  final String title;
  final VideoItem? item;

  @override
  State<TvPlayer> createState() => _TvPlayerState();
}

class _TvPlayerState extends State<TvPlayer> with WidgetsBindingObserver {
  VideoPlayerController? _player;
  late VideoPlayerValue _last;
  Timer? _startup;
  Timer? _hide;
  Timer? _seek;
  Duration? _preview;
  bool _visible = true;
  bool _wake = false;
  bool _inMenu = false;
  bool _playOnResume = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void didUpdateWidget(TvPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.url != oldWidget.url) {
      _release();
      _start();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _release();
    super.dispose();
  }

  Future<void> _start() async {
    final url = Uri.parse(widget.url);
    final path = url.path.toLowerCase();
    final controller = VideoPlayerController.networkUrl(
      url,
      formatHint: path.endsWith('.mpd')
          ? VideoFormat.dash
          : path.endsWith('.m3u8')
          ? VideoFormat.hls
          : null,
    );
    _player = controller;
    _last = controller.value;
    _visible = true;
    controller.addListener(_onValue);
    _startup = Timer(const Duration(seconds: 30), () => _fail(controller));
    try {
      await controller.initialize();
    } catch (_) {
      _fail(controller);
      return;
    }
    if (controller != _player) return;
    _startup?.cancel();
    _play();
  }

  // The plugin pauses active playback. Defer new autoplay requests that
  // complete while the app is already in the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _playOnResume) _play();
  }

  void _play() {
    final player = _player;
    if (player == null || _inMenu) return;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _playOnResume = lifecycle != null && lifecycle != AppLifecycleState.resumed;
    if (_playOnResume) return;
    _reveal();
    unawaited(_command(player, player.play));
  }

  void _onValue() {
    final player = _player;
    if (player == null) return;
    final value = player.value;
    if (value.hasError) {
      _fail(player);
      return;
    }
    final previous = _last;
    _last = value;
    if (previous.isPlaying != value.isPlaying) _setWake(value.isPlaying);
    // Only the progress indicator and its time label need position ticks.
    if (previous.isInitialized != value.isInitialized ||
        previous.isPlaying != value.isPlaying ||
        previous.isBuffering != value.isBuffering ||
        previous.aspectRatio != value.aspectRatio) {
      setState(() {});
    }
  }

  void _setWake(bool enabled) {
    if (_wake == enabled) return;
    _wake = enabled;
    unawaited(WakelockPlus.toggle(enable: enabled));
  }

  void _release() {
    _startup?.cancel();
    _hide?.cancel();
    _seek?.cancel();
    _preview = null;
    _playOnResume = false;
    _inMenu = false;
    final player = _player;
    _player = null;
    player?.removeListener(_onValue);
    unawaited(player?.dispose());
    _setWake(false);
  }

  void _fail(VideoPlayerController player) {
    if (player != _player) return;
    setState(_release);
  }

  void _reveal() {
    _hide?.cancel();
    if (!_visible) setState(() => _visible = true);
    _hide = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _visible = false);
    });
  }

  Future<void> _command(
    VideoPlayerController player,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } on PlatformException {
      _fail(player);
    }
  }

  void _toggle({bool? play}) {
    final player = _player;
    if (player == null) {
      if (play == false) return;
      setState(() {
        _start();
      });
      return;
    }
    if (!player.value.isInitialized || _inMenu) return;
    if (play ?? !player.value.isPlaying) {
      _play();
    } else {
      _playOnResume = false;
      unawaited(_command(player, player.pause));
    }
  }

  void _skip(int seconds) {
    final player = _player;
    if (player == null || _inMenu) return;
    final value = player.value;
    if (!value.isInitialized || value.duration <= Duration.zero) return;
    final target = ((_preview ?? value.position) + Duration(seconds: seconds))
        .inMilliseconds
        .clamp(0, value.duration.inMilliseconds);
    _reveal();
    final position = Duration(milliseconds: target);
    setState(() => _preview = position);
    // Coalesce remote repeats into a single seek.
    _seek?.cancel();
    _seek = Timer(const Duration(milliseconds: 180), () async {
      await _command(player, () => player.seekTo(position));
      if (player == _player && identical(position, _preview)) {
        setState(() => _preview = null);
      }
    });
  }

  Future<void> _options() async {
    final item = widget.item;
    final player = _player;
    if (item == null ||
        player == null ||
        _inMenu ||
        !player.value.isInitialized) {
      return;
    }
    _inMenu = true;
    final resume = player.value.isPlaying;
    try {
      if (resume) await _command(player, player.pause);
      if (mounted && player == _player) await showVideoActions(context, item);
    } finally {
      if (player == _player) {
        _inMenu = false;
        if (resume) _play();
      }
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final once = event is KeyDownEvent;
    if (tvSelect(key) || key == LogicalKeyboardKey.mediaPlayPause) {
      if (once) _toggle();
    } else if (key == LogicalKeyboardKey.mediaPlay ||
        key == LogicalKeyboardKey.mediaPause) {
      if (once) _toggle(play: key == LogicalKeyboardKey.mediaPlay);
    } else if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.mediaRewind) {
      _skip(-10);
    } else if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.mediaFastForward) {
      _skip(10);
    } else if (key == LogicalKeyboardKey.arrowDown) {
      _reveal();
    } else if (key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.contextMenu) {
      _reveal();
      if (once) _options();
    } else if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.gameButtonB) {
      if (once) Navigator.maybePop(context);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      descendantsAreFocusable: false,
      onKeyEvent: _onKey,
      child: GestureDetector(
        onTap: _toggle,
        onLongPress: _options,
        child: ColoredBox(color: Colors.black, child: _surface(context)),
      ),
    );
  }

  Widget _surface(BuildContext context) {
    final player = _player;
    if (player == null) {
      return Center(
        child: Text(
          '播放失败，按确定重试',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20 * tvScale(context),
          ),
        ),
      );
    }
    final value = player.value;
    if (!value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: AspectRatio(
            aspectRatio: value.aspectRatio,
            child: VideoPlayer(player),
          ),
        ),
        if (value.isBuffering) const Center(child: CircularProgressIndicator()),
        if (_visible || !value.isPlaying || _preview != null)
          _Controls(
            player: player,
            title: widget.title,
            preview: _preview,
            hasOptions: widget.item != null,
          ),
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.player,
    required this.title,
    required this.preview,
    required this.hasOptions,
  });

  final VideoPlayerController player;
  final String title;
  final Duration? preview;
  final bool hasOptions;

  @override
  Widget build(BuildContext context) {
    final s = tvScale(context);
    final playing = player.value.isPlaying;
    return Align(
      alignment: Alignment.bottomCenter,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Color(0xDD090912), Color(0xFA090912)],
          ),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            tvMargin(context),
            55 * s,
            tvMargin(context),
            29 * s,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 22 * s,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 15 * s),
              Row(
                children: [
                  Icon(
                    playing ? Icons.pause : Icons.play_arrow,
                    color: Colors.white,
                    size: 26 * s,
                  ),
                  SizedBox(width: 10 * s),
                  Expanded(child: _progress(s)),
                  SizedBox(width: 15 * s),
                  ValueListenableBuilder(
                    valueListenable: player,
                    builder: (_, value, _) => Text(
                      '${_time(preview ?? value.position)} / ${_time(value.duration)}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15 * s,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10 * s),
              Text(
                '←  后退 10 秒      确定  ${playing ? '暂停' : '播放'}      →  前进 10 秒${hasOptions ? '      ↑  更多操作' : ''}',
                style: TextStyle(color: tvMuted, fontSize: 14 * s),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _progress(double s) {
    final position = preview;
    if (position == null || player.value.duration.inMilliseconds == 0) {
      return VideoProgressIndicator(
        player,
        allowScrubbing: true,
        padding: EdgeInsets.symmetric(vertical: 10 * s),
        colors: const VideoProgressColors(
          playedColor: tvAccent,
          bufferedColor: Colors.white38,
          backgroundColor: Colors.white24,
        ),
      );
    }
    return LinearProgressIndicator(
      value: position.inMilliseconds / player.value.duration.inMilliseconds,
      color: tvAccent,
    );
  }

  String _time(Duration value) => [
    if (value.inHours > 0) value.inHours,
    value.inMinutes % 60,
    value.inSeconds % 60,
  ].map((part) => part.toString().padLeft(2, '0')).join(':');
}
