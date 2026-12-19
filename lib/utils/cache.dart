/// Shares concurrent loads. Only successful results count towards the LRU limit.
class AsyncCache<T> {
  AsyncCache({this.capacity = 128, this.ttl = const Duration(hours: 1)})
    : assert(capacity > 0);

  final int capacity;
  final Duration ttl;
  final _items = <String, ({T value, DateTime expires})>{};
  final _pending = <String, Future<T>>{};

  Future<T> get(String key, Future<T> Function() load, {bool refresh = false}) {
    final pending = _pending[key];
    if (pending != null) return pending;
    if (!refresh) {
      final item = _items.remove(key);
      if (item != null && item.expires.isAfter(DateTime.now())) {
        _items[key] = item;
        return Future.value(item.value);
      }
    }

    late final Future<T> task;
    task = Future.sync(load)
        .then((value) {
          // An old request may finish after clear() and a new load of the same key.
          if (identical(_pending[key], task)) {
            _items.remove(key);
            _items[key] = (value: value, expires: DateTime.now().add(ttl));
            if (_items.length > capacity) _items.remove(_items.keys.first);
          }
          return value;
        })
        .whenComplete(() {
          if (identical(_pending[key], task)) _pending.remove(key);
        });
    return _pending[key] = task;
  }

  void invalidate(String key) {
    _pending.remove(key);
    _items.remove(key);
  }

  void clear() {
    _pending.clear();
    _items.clear();
  }
}
