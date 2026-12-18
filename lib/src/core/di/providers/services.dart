import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/services/cache/cache_service.dart';
import '../../../data/services/cache/shared_preferences_service.dart';
import '../../../data/services/network/rest_client.dart';
import 'externals.dart';

part 'services.g.dart';

@Riverpod(keepAlive: true)
CacheService cacheService(Ref ref) {
  return SharedPreferencesService(
    ref.watch(sharedPreferencesProvider).requireValue,
  );
}

@Riverpod(keepAlive: true)
RestClient restClientService(Ref ref) {
  return RestClient(ref.watch(networkStackProvider).transport);
}
