import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_template/src/core/base/result.dart';
import 'package:flutter_template/src/core/base/unit.dart';
import 'package:flutter_template/src/core/di/dependency_injection.dart';
import 'package:flutter_template/src/core/gen/l10n/app_localizations.dart';
import 'package:flutter_template/src/domain/failures/business_failure.dart';
import 'package:flutter_template/src/domain/repositories/authentication_repository.dart';
import 'package:flutter_template/src/domain/repositories/router_repository.dart';
import 'package:flutter_template/src/presentation/core/application_state/session_status_provider/session_status_provider.dart';
import 'package:flutter_template/src/presentation/core/theme/theme.dart';
import 'package:flutter_template/src/presentation/core/widgets/failure_view.dart';
import 'package:flutter_test/flutter_test.dart';

/// A session whose tokens are still stored, the way they are when the
/// server refuses a request the app thought it could make.
class _StoredSession implements AuthenticationRepository, RouterRepository {
  bool _hasSession = true;

  @override
  Future<bool> hasSession() async => _hasSession;

  @override
  Future<Result<Unit, BusinessFailure>> logout() async {
    _hasSession = false;

    return const Success(Unit.value);
  }

  @override
  Future<Result<Unit, BusinessFailure>> login({
    required String username,
    required String password,
    required bool shouldRemember,
  }) async {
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
  Future<void> pumpFailureView(
    WidgetTester tester, {
    required Object error,
    VoidCallback? onRetry,
    ProviderContainer? container,
  }) {
    return tester.pumpWidget(
      UncontrolledProviderScope(
        container: container ?? ProviderContainer.test(),
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Theme(
              data: context.lightTheme,
              child: Scaffold(
                body: FailureView(error: error, onRetry: onRetry),
              ),
            ),
          ),
        ),
      ),
    );
  }

  group('FailureView', () {
    testWidgets('renders the mapped copy for a BusinessFailure', (
      tester,
    ) async {
      await pumpFailureView(tester, error: const BusinessFailure.unreachable());

      expect(
        find.text('Cannot reach the server. Please check your connection.'),
        findsOneWidget,
      );
    });

    testWidgets('a retry action with a callback shows the retry button', (
      tester,
    ) async {
      var retried = false;
      await pumpFailureView(
        tester,
        error: const BusinessFailure.unreachable(),
        onRetry: () => retried = true,
      );

      await tester.tap(find.text('Try again'));

      expect(retried, isTrue);
    });

    testWidgets('an unauthenticated failure offers sign-in instead of retry', (
      tester,
    ) async {
      await pumpFailureView(
        tester,
        error: const BusinessFailure.unauthenticated(),
      );

      expect(find.text('Sign in again'), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
    });

    testWidgets('"Sign in again" ends a session whose tokens are still '
        'stored', (tester) async {
      final session = _StoredSession();
      final container = ProviderContainer.test(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(session),
          routerRepositoryProvider.overrideWithValue(session),
        ],
      );
      expect(
        await container.read(sessionStatusProvider.future),
        SessionStatus.authenticated,
      );
      await pumpFailureView(
        tester,
        error: const BusinessFailure.unauthenticated(),
        container: container,
      );

      await tester.tap(find.text('Sign in again'));
      await tester.pump();
      final status = await container.read(sessionStatusProvider.future);
      // Riverpod schedules its clean-up of that read on a timer.
      await tester.pump(Duration.zero);

      expect(status, SessionStatus.unauthenticated);
    });

    testWidgets('a non-BusinessFailure error degrades to the generic copy', (
      tester,
    ) async {
      await pumpFailureView(tester, error: StateError('raw'));

      expect(find.text('Something went wrong.'), findsOneWidget);
    });
  });
}
