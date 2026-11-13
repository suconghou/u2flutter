import 'package:shared_preferences/shared_preferences.dart';

abstract final class PrefKeys {
  static const baseUrl = 'baseurl';
  static const videoUrl = 'videourl';
  static const queryHistory = 'query_history';
  static const favVideoIds = 'fav_vids';
  static const favChannelIds = 'fav_cids';
}

class Store {
  static SharedPreferences? _prefs;

  static Future<SharedPreferences> get _db async =>
      _prefs ??= await SharedPreferences.getInstance();

  static Future<bool> setString(String key, String value) async =>
      (await _db).setString(key, value);

  static Future<bool> setSet(String key, Set<String> value) async =>
      (await _db).setStringList(key, value.toList());

  static Future<String?> getString(String key) async =>
      (await _db).getString(key);

  static Future<Set<String>> getSet(String key) async =>
      (await _db).getStringList(key)?.toSet() ?? {};

  static Future<bool> remove(String key) async => (await _db).remove(key);
}
