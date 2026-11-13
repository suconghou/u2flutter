class CacheItem<T> {
  CacheItem(this.value, this.expire);
  final T value;
  final int expire;
}

class CacheManager {
  final _cache = <String, CacheItem<Object?>>{};

  void set(String key, Object? value, [int ttl = 3600]) {
    _cache[key] = CacheItem(
      value,
      DateTime.now().millisecondsSinceEpoch + ttl * 1000,
    );
  }

  T? get<T>(String key) {
    final item = _cache[key];
    if (item == null) return null;
    if (item.expire > DateTime.now().millisecondsSinceEpoch) {
      return item.value as T?;
    }
    expire();
    return null;
  }

  void clear() => _cache.clear();

  void expire() {
    final t = DateTime.now().millisecondsSinceEpoch;
    _cache.removeWhere((_, v) => v.expire < t);
  }
}
