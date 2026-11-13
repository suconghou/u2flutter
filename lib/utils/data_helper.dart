import 'store.dart';

Future<Set<String>> getQueryHistory() => Store.getSet(PrefKeys.queryHistory);

Future<Set<String>> getFavVIds() => Store.getSet(PrefKeys.favVideoIds);

Future<Set<String>> getFavCIds() => Store.getSet(PrefKeys.favChannelIds);

Future<void> addQueryHistory(String q) async {
  await Store.setSet(PrefKeys.queryHistory, {q, ...await getQueryHistory()});
}

Future<void> delQueryHistory(String q) =>
    _update(PrefKeys.queryHistory, (ids) => ids.remove(q));

Future<void> addFavVIds(String id) =>
    _update(PrefKeys.favVideoIds, (ids) => ids.add(id));

Future<void> addFavCIds(String id) =>
    _update(PrefKeys.favChannelIds, (ids) => ids.add(id));

Future<void> delFavVIds(String id) =>
    _update(PrefKeys.favVideoIds, (ids) => ids.remove(id));

Future<void> delFavCIds(String id) =>
    _update(PrefKeys.favChannelIds, (ids) => ids.remove(id));

Future<void> _update(String key, void Function(Set<String> ids) change) async {
  final ids = await Store.getSet(key);
  change(ids);
  await Store.setSet(key, ids);
}
