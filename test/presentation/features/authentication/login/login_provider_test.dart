import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_template/src/core/base/result.dart';
import 'package:flutter_template/src/core/base/unit.dart';
import 'package:flutter_template/src/core/di/dependency_injection.dart';
import 'package:flutter_template/src/domain/failures/business_failure.dart';
import 'package:flutter_template/src/domain/repositories/authentication_repository.dart';
import 'package:flutter_template/src/domain/repositories/router_repository.dart';
import 'package:flutter_template/src/presentation/core/application_state/session_status_provider/session_status_provider.dart';
import 'package:flutter_template/src/presentation/features/authentication/login/riverpod/login_provider.dart';
import 'package:flutter_test/flutter_test.dart';

/// Keeps one fact, whether a session exists, and answers both
/// repositories from it, the way the stored tokens do in the app.
class _FakeSession implements AuthenticationRepository, RouterRepository {
  _FakeSession({this.loginFailure});

  final BusinessFailure? loginFailure;

  /// Completes when the test lets the login request finish.
  final Completer<void> loginGate = Completer();

  bool _hasSession = false;

  @override
  Future<Result<Unit, BusinessFailure>> login({
    required String username,
    required String password,
    required bool shouldRemember,
  }) async {
    await loginGate.future;
    final failure = loginFailure;
    if (failure != null) return Error(failure);
    _hasSession = true;

    return const Success(Unit.value);
  }

  @override
  Future<bool> hasSession() async => _hasSession;

  @override
  Future<Result<Unit, BusinessFailure>> logout() async {
    _hasSession = false;

    return const Success(Unit.value);
  }

  @override
  Future<Result<Unit, BusinessFailure>> restoreSession() async {
    return const Success(Unit.value);
  }

  @override
  Future<bool> rememberMe({bool? rememberMe}) async => rememberMe ?? false;

  @override
  bool isOnboardingCompleted() => true;

  @override
  void saveOnboardingAsCompleted() {}
}

void main() {
  ProviderContainer containerWith(_FakeSession session) {
    return ProviderContainer.test(
      overrides: [
        authenticationRepositoryProvider.overrideWithValue(session),
        routerRepositoryProvider.overrideWithValue(session),
      ],
    );
  }

  Future<void> login(ProviderContainer container) {
    return container
        .read(loginProvider.notifier)
        .login(
          username: 'emilys',
          password: 'emilyspass',
          shouldRemember: true,
        );
  }

  group('loginProvider', () {
    test('shows loading, then signs the user in', () async {
      final session = _FakeSession();
      final container = containerWith(session);
      final state = container.listen(loginProvider, (_, _) {});
      final status = container.listen(sessionStatusProvider, (_, _) {});
      await pumpEventQueue();
      expect(status.read().value, SessionStatus.unauthenticated);

      final pending = login(container);

      expect(state.read().isLoading, isTrue);

      session.loginGate.complete();
      await pending;
      await pumpEventQueue();

      expect(state.read(), isA<AsyncData<void>>());
      expect(status.read().value, SessionStatus.authenticated);
    });

    test('shows the failure and leaves the user signed out', () async {
      const failure = BusinessFailure.unauthenticated();
      final session = _FakeSession(loginFailure: failure);
      final container = containerWith(session);
      final state = container.listen(loginProvider, (_, _) {});
      final status = container.listen(sessionStatusProvider, (_, _) {});

      final pending = login(container);
      session.loginGate.complete();
      await pending;
      await pumpEventQueue();

      expect(state.read().error, failure);
      expect(status.read().value, SessionStatus.unauthenticated);
    });
  });
}
