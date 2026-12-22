import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/repositories/authentication_repository_impl.dart';
import '../../../data/repositories/locale_repository_impl.dart';
import '../../../data/repositories/profile_repository_impl.dart';
import '../../../data/repositories/router_repository_impl.dart';
import '../../../domain/repositories/authentication_repository.dart';
import '../../../domain/repositories/locale_repository.dart';
import '../../../domain/repositories/profile_repository.dart';
import '../../../domain/repositories/router_repository.dart';
import 'externals.dart';
import 'services.dart';

part 'repositories.g.dart';

@Riverpod(keepAlive: true)
AuthenticationRepository authenticationRepository(Ref ref) {
  return AuthenticationRepositoryImpl(
    remote: ref.watch(restClientServiceProvider),
    local: ref.watch(cacheServiceProvider),
    tokens: ref.watch(tokenManagerProvider),
    crashReporter: ref.watch(crashReporterProvider),
  );
}

@Riverpod(keepAlive: true)
RouterRepository routerRepository(Ref ref) {
  return RouterRepositoryImpl(
    cacheService: ref.watch(cacheServiceProvider),
    tokens: ref.watch(tokenManagerProvider),
  );
}

@Riverpod(keepAlive: true)
LocaleRepository localeRepository(Ref ref) {
  return LocaleRepositoryImpl(ref.watch(cacheServiceProvider));
}

@Riverpod(keepAlive: true)
ProfileRepository profileRepository(Ref ref) {
  return ProfileRepositoryImpl(
    remote: ref.watch(restClientServiceProvider),
    crashReporter: ref.watch(crashReporterProvider),
  );
}
