import '../../core/base/result.dart';
import '../../core/base/unit.dart';
import '../failures/business_failure.dart';

abstract interface class AuthenticationRepository {
  /// Signs the user in and stores the session. With [shouldRemember]
  /// the session survives a restart; see [restoreSession].
  Future<Result<Unit, BusinessFailure>> login({
    required String username,
    required String password,
    required bool shouldRemember,
  });

  Future<bool> rememberMe({bool? rememberMe});

  Future<Result<Unit, BusinessFailure>> logout();

  /// Called once at startup. Honors the remember-me choice recorded at
  /// login: when the remembered-session flag (`CacheKey.isLoggedIn`) is
  /// not set, any tokens left from a previous run are cleared so the
  /// session does not silently survive a restart the user opted out of.
  Future<Result<Unit, BusinessFailure>> restoreSession();
}
