import 'package:shared_preferences/shared_preferences.dart';

abstract final class PrefKeys {
  static const baseUrl = 'baseurl';
  static const videoUrl = 'videourl';
  static const queryHistory = 'query_history';
  static const favVideoIds = 'fav_vids';
  static const favChannelIds = 'fav_cids';
}

class Store {
  static Future<SharedPreferences> get _db => SharedPreferences.getInstance();

  static Future<void> saveSetting(String key, String value) async {
    final prefs = await _db;
    final saved = value.isEmpty
        ? await prefs.remove(key)
        : await prefs.setString(key, value);
    if (!saved) throw StateError('保存设置失败');
  }

  static Future<void> updateSet(
    String key,
    Set<String> Function(Set<String>) update,
  ) async {
    final prefs = await _db;
    // SharedPreferences updates its in-memory copy synchronously. Keep the
    // read and write together so concurrent changes do not lose one another.
    final values = prefs.getStringList(key)?.toSet() ?? <String>{};
    final saved = await prefs.setStringList(key, update(values).toList());
    if (!saved) throw StateError('保存失败');
  }

  static Future<String?> getString(String key) async =>
      (await _db).getString(key);

  static Future<Set<String>> getSet(String key) async =>
      (await _db).getStringList(key)?.toSet() ?? {};
}
