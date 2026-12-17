import '../../core/base/result.dart';
import '../../core/base/unit.dart';
import '../failures/business_failure.dart';
import '../repositories/authentication_repository.dart';

final class LoginUseCase {
  LoginUseCase(this.repository);

  final AuthenticationRepository repository;

  Future<Result<Unit, BusinessFailure>> call({
    required String username,
    required String password,
    required bool shouldRemember,
  }) async {
    return repository.login(
      username: username,
      password: password,
      shouldRemember: shouldRemember,
    );
  }
}

final class LogoutUseCase {
  LogoutUseCase(this.repository);

  final AuthenticationRepository repository;

  Future<Result<Unit, BusinessFailure>> call() async {
    return repository.logout();
  }
}

final class RestoreSessionUseCase {
  RestoreSessionUseCase(this.repository);

  final AuthenticationRepository repository;

  Future<Result<Unit, BusinessFailure>> call() async {
    return repository.restoreSession();
  }
}
