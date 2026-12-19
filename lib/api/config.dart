import '../utils/store.dart';

const defaultApiBase = 'https://r.suconghou.cn/video/api/v3/';
const defaultStreamBase = 'http://43.172.68.245/stream/video/';

class ServiceConfig {
  ServiceConfig._(this.apiBase, this.mirrors);

  final Uri apiBase;
  final List<Uri> mirrors;

  static Future<ServiceConfig> load() async => parse(
    await Store.getString(PrefKeys.baseUrl) ?? '',
    await Store.getString(PrefKeys.videoUrl) ?? '',
  );

  static ServiceConfig parse(String api, String video) {
    final mirrors = video
        .split(';')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty);
    return ServiceConfig._(
      _base(api.trim().isEmpty ? defaultApiBase : api.trim()),
      mirrors.isEmpty
          ? [Uri.parse(defaultStreamBase)]
          : mirrors.map(_base).toSet().toList(),
    );
  }

  static Uri _base(String text) {
    final uri = Uri.tryParse(text);
    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw const FormatException('请输入 http 或 https 地址');
    }
    return uri.replace(path: '${uri.path.replaceFirst(RegExp(r'/+$'), '')}/');
  }
}

Uri serviceUrl(
  Uri base,
  String path, [
  Map<String, String> params = const {},
]) => base.replace(
  path: '${base.path}${path.startsWith('/') ? path.substring(1) : path}',
  queryParameters: params.isEmpty ? null : {...base.queryParameters, ...params},
);
