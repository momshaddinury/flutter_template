import 'package:dio/dio.dart';
import 'package:flutter_template/src/core/base/result.dart';
import 'package:flutter_template/src/core/base/unit.dart';
import 'package:flutter_template/src/data/repositories/authentication_repository_impl.dart';
import 'package:flutter_template/src/data/services/cache/cache_service.dart';
import 'package:flutter_template/src/data/services/network/auth/token_manager.dart';
import 'package:flutter_template/src/domain/failures/business_failure.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/base/fake_crash_reporter.dart';
import '../services/cache/fake_cache_service.dart';
import '../services/network/fake_rest_client.dart';
import '../services/network/helpers.dart';

void main() {
  late FakeRestClient remote;
  late FakeCacheService local;
  late TokenManager tokens;
  late AuthenticationRepositoryImpl repository;

  setUp(() {
    remote = FakeRestClient()
      ..loginBody = {
        'username': 'emilys',
        'accessToken': 'a.tok',
        'refreshToken': 'r.tok',
      };
    local = FakeCacheService();
    tokens = TokenManager(
      store: FakeTokenStore(),
      transport: Dio(),
      refreshEndpoint: testRefreshPath,
    );
    repository = AuthenticationRepositoryImpl(
      remote: remote,
      local: local,
      tokens: tokens,
      crashReporter: FakeCrashReporter(),
    );
  });

  Future<Result<Unit, BusinessFailure>> login({required bool shouldRemember}) {
    return repository.login(
      username: 'emilys',
      password: 'emilyspass',
      shouldRemember: shouldRemember,
    );
  }

  group('AuthenticationRepositoryImpl.login', () {
    test('sends the credentials and stores the tokens', () async {
      final result = await login(shouldRemember: false);

      expect(result, isA<Success<Unit, BusinessFailure>>());
      expect(remote.loginRequests.single, {
        'username': 'emilys',
        'password': 'emilyspass',
      });
      expect(await tokens.accessToken, 'a.tok');
      expect(await tokens.refreshToken, 'r.tok');
    });

    test('marks the session as remembered only when asked', () async {
      await login(shouldRemember: false);
      expect(local.get<bool>(CacheKey.isLoggedIn), isNull);

      await login(shouldRemember: true);
      expect(local.get<bool>(CacheKey.isLoggedIn), isTrue);
    });

    test('a refused login is a failure and stores no tokens', () async {
      remote.loginThrows = connectionError();

      final result = await login(shouldRemember: true);

      final failure = (result as Error<Unit, BusinessFailure>).error;
      expect(failure, isA<Unreachable>());
      expect(await tokens.refreshToken, isNull);
      expect(local.get<bool>(CacheKey.isLoggedIn), isNull);
    });

    test('clears the tokens when the session cannot be saved', () async {
      local.saveThrows = Exception('disk full');

      final result = await login(shouldRemember: true);

      expect(result, isA<Error<Unit, BusinessFailure>>());
      expect(await tokens.refreshToken, isNull);
    });
  });

  group('AuthenticationRepositoryImpl.restoreSession', () {
    test('keeps the tokens of a remembered session', () async {
      await login(shouldRemember: true);

      await repository.restoreSession();

      expect(await tokens.refreshToken, 'r.tok');
    });

    test('clears the tokens of a session that was not remembered', () async {
      await login(shouldRemember: false);

      await repository.restoreSession();

      expect(await tokens.refreshToken, isNull);
    });
  });
}
