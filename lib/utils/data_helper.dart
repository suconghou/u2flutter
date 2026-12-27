import 'store.dart';

Future<Set<String>> getQueryHistory() => Store.getSet(PrefKeys.queryHistory);

Future<void> addQueryHistory(String q) =>
    Store.updateSet(PrefKeys.queryHistory, (ids) => {q, ...ids});

Future<void> delQueryHistory(String q) =>
    Store.updateSet(PrefKeys.queryHistory, (ids) => ids..remove(q));
