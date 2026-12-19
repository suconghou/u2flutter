import 'store.dart';

Future<Set<String>> getQueryHistory() => Store.getSet(PrefKeys.queryHistory);

Future<Set<String>> getFavVIds() => Store.getSet(PrefKeys.favVideoIds);

Future<Set<String>> getFavCIds() => Store.getSet(PrefKeys.favChannelIds);

Future<void> addQueryHistory(String q) =>
    Store.updateSet(PrefKeys.queryHistory, (ids) => {q, ...ids});

Future<void> delQueryHistory(String q) =>
    Store.updateSet(PrefKeys.queryHistory, (ids) => ids..remove(q));

Future<void> addFavVIds(String id) =>
    Store.updateSet(PrefKeys.favVideoIds, (ids) => ids..add(id));

Future<void> addFavCIds(String id) =>
    Store.updateSet(PrefKeys.favChannelIds, (ids) => ids..add(id));

Future<void> delFavVIds(String id) =>
    Store.updateSet(PrefKeys.favVideoIds, (ids) => ids..remove(id));

Future<void> delFavCIds(String id) =>
    Store.updateSet(PrefKeys.favChannelIds, (ids) => ids..remove(id));
