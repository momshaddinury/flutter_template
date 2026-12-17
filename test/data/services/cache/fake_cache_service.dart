import 'package:flutter_template/src/data/services/cache/cache_service.dart';

/// In-memory [CacheService]. Set [saveThrows] to make every save fail.
class FakeCacheService implements CacheService {
  final Map<CacheKey, Object?> _data = {};

  Object? saveThrows;

  @override
  Future<void> save<T>(CacheKey key, T value) async {
    if (saveThrows != null) throw saveThrows!;
    _data[key] = value;
  }

  @override
  T? get<T>(CacheKey key) => _data[key] as T?;

  @override
  Future<void> remove(List<CacheKey> keys) async {
    keys.forEach(_data.remove);
  }

  @override
  Future<void> clear() async {
    _data.clear();
  }
}
