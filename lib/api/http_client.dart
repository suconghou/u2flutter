import 'dart:async';
import 'dart:convert';
import 'dart:io';

HttpClient createHttpClient() => HttpClient()
  ..connectionTimeout = const Duration(seconds: 10)
  ..userAgent =
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_6) '
      'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/14.0 Safari/605.1.15';

Future<Stream<List<int>>> getBody(
  HttpClient client,
  Uri uri, {
  bool allowPartial = false,
  Duration headerTimeout = const Duration(seconds: 15),
  Duration bodyTimeout = const Duration(seconds: 15),
}) async {
  final req = await client.getUrl(uri);
  final HttpClientResponse res;
  try {
    res = await req.close().timeout(headerTimeout);
  } on TimeoutException {
    req.abort();
    rethrow;
  }
  if (res.statusCode != HttpStatus.ok &&
      !(allowPartial && res.statusCode == HttpStatus.partialContent)) {
    // An error response can stall indefinitely without sending its body.
    await res.listen(null).cancel();
    throw _HttpStatusError(res.statusCode);
  }
  return res.timeout(bodyTimeout);
}

class _HttpStatusError extends HttpException {
  _HttpStatusError(this.status) : super('请求失败（HTTP $status）');
  final int status;
}

Future<Object?> getJson(HttpClient client, Uri uri) async {
  final body = await getBody(client, uri);
  return jsonDecode(await body.transform(utf8.decoder).join());
}

/// Try each mirror once, then retry transient failures once after the others.
Future<T> withMirrors<T>(
  List<Uri> mirrors,
  Future<T> Function(Uri base) request, {
  int start = 0,
  bool Function()? canRetry,
}) async {
  if (mirrors.isEmpty) throw StateError('未配置视频解析服务');
  final queue = [
    for (var i = 0; i < mirrors.length; i++)
      mirrors[(start + i) % mirrors.length],
  ];
  for (var i = 0; ; i++) {
    try {
      return await request(queue[i]);
    } catch (error) {
      if (canRetry?.call() == false ||
          error is FileSystemException ||
          error is StateError) {
        rethrow;
      }
      final transient = switch (error) {
        _HttpStatusError(:final status) =>
          status == HttpStatus.requestTimeout || status >= 500,
        IOException() || TimeoutException() => true,
        _ => false,
      };
      if (i < mirrors.length && transient) queue.add(queue[i]);
      if (i == queue.length - 1) rethrow;
    }
  }
}
