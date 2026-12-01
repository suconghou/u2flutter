import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Future<HttpServer> _server(Future<void> Function(HttpResponse) write) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((req) async {
    final res = req.response;
    res.deadline = const Duration(minutes: 5);
    await write(res);
  });
  return server;
}

Future<String> _probe(HttpServer server) async {
  final client = HttpClient();
  final req = await client.getUrl(
    Uri.parse('http://127.0.0.1:${server.port}/x'),
  );
  final res = await req.close();
  final bytes = <int>[];
  final sw = Stopwatch()..start();
  final out = await res
      .timeout(const Duration(seconds: 6))
      .forEach(bytes.addAll)
      .then((_) => 'EOF(${bytes.length}B)')
      .onError<TimeoutException>((e, _) => 'TIMEOUT')
      .catchError((Object e) => 'ERROR:${e.runtimeType}');
  client.close(force: true);
  return '$out after=${sw.elapsedMilliseconds}ms';
}

void main() {
  test('分片流中断后 deadline=zero 让客户端立刻断开', () async {
    final server = await _server((res) async {
      res.statusCode = 206;
      res.contentLength = 10;
      res.add([1, 2, 3]);
      await res.flush();
      res.deadline = Duration.zero;
    });
    final result = await _probe(server);
    await server.close(force: true);
    expect(result, startsWith('ERROR:HttpException'));
    expect(result, isNot(contains('TIMEOUT')));
  });

  test('不设置 deadline=zero 时客户端会一直等到超时', () async {
    final server = await _server((res) async {
      res.statusCode = 206;
      res.contentLength = 10;
      res.add([1, 2, 3]);
      await res.flush();
    });
    final result = await _probe(server);
    await server.close(force: true);
    expect(result, startsWith('TIMEOUT'));
  });
}
