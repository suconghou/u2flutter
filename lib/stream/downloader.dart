import 'dart:async';
import 'dart:collection';
import 'dart:io';

import '../api/config.dart';
import '../api/http_client.dart';
import 'filestore.dart';

class SegmentDownloader {
  SegmentDownloader(this.client, this.mirrors, this.files);

  final HttpClient client;
  final List<Uri> mirrors;
  final FileCacheManager files;
  final _slots = _DownloadSlots(4);
  final _inflight = <String, Future<void>>{};
  bool _closed = false;

  void close() {
    _closed = true;
    client.close(force: true);
  }

  Future<Stream<List<int>>> fetch(String path) async {
    final cache = files.cache(path);
    if (await cache.ok) return cache.openRead();

    // Only the first reader streams live. Followers read the completed file.
    final running = _inflight[path];
    if (running != null) {
      await running;
      return cache.openRead();
    }

    final outbound = _Outbound();
    final task = _download(path, cache, outbound);
    _inflight[path] = task;
    unawaited(_finish(path, task, outbound));
    return outbound.controller.stream;
  }

  Future<void> _finish(
    String path,
    Future<void> task,
    _Outbound outbound,
  ) async {
    try {
      await task;
    } catch (error, stack) {
      if (!outbound.cancelled) outbound.controller.addError(error, stack);
    } finally {
      _inflight.remove(path);
      await outbound.controller.close();
    }
  }

  Future<void> _download(
    String path,
    FileCache cache,
    _Outbound outbound,
  ) async {
    await _slots.acquire();
    try {
      var forwarded = false;
      await withMirrors(
        mirrors,
        (mirror) async {
          if (_closed) throw StateError('播放服务已关闭');
          final body = await getBody(
            client,
            serviceUrl(mirror, path),
            allowPartial: true,
            headerTimeout: const Duration(seconds: 12),
            bodyTimeout: const Duration(seconds: 20),
          );
          await cache.writeFromStream(body, (chunk) async {
            forwarded = true;
            await outbound.send(chunk);
          });
        },
        start: path.hashCode,
        // Restarting after writing to the player would duplicate bytes.
        canRetry: () => !_closed && !forwarded,
      );
      unawaited(files.evictIfNeeded());
    } finally {
      _slots.release();
    }
  }
}

class _Outbound {
  _Outbound() {
    controller = StreamController<List<int>>(
      onPause: () => _paused = true,
      onResume: () {
        _paused = false;
        final waiter = _resume;
        _resume = null;
        if (waiter != null && !waiter.isCompleted) waiter.complete();
      },
      onCancel: () {
        cancelled = true;
        final waiter = _resume;
        _resume = null;
        if (waiter != null && !waiter.isCompleted) waiter.complete();
      },
    );
  }

  late final StreamController<List<int>> controller;
  var cancelled = false;
  var _paused = false;
  Completer<void>? _resume;

  Future<void> send(List<int> chunk) async {
    if (cancelled || controller.isClosed) return;
    controller.add(chunk);
    if (!_paused) return;
    final waiter = _resume ??= Completer<void>();
    await waiter.future;
  }
}

class _DownloadSlots {
  _DownloadSlots(this.max);
  final int max;
  var _used = 0;
  final _waiters = Queue<Completer<void>>();

  Future<void> acquire() {
    if (_used < max) {
      _used++;
      return Future.value();
    }
    final waiter = Completer<void>();
    _waiters.add(waiter);
    return waiter.future;
  }

  void release() {
    if (_waiters.isNotEmpty) {
      _waiters.removeFirst().complete();
      return;
    }
    if (_used > 0) _used--;
  }
}
