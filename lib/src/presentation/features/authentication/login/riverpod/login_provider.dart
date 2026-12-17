import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../../core/base/result.dart';
import '../../../../../core/di/dependency_injection.dart';
import '../../../../core/application_state/session_status_provider/session_status_provider.dart';

part 'login_provider.g.dart';

@riverpod
class Login extends _$Login {
  @override
  AsyncValue<void> build() {
    return const AsyncValue.data(null);
  }

  Future<void> login({
    required String username,
    required String password,
    required bool shouldRemember,
  }) async {
    if (state.isLoading) return;

    state = const AsyncValue.loading();

    final result = await ref
        .read(loginUseCaseProvider)
        .call(
          username: username,
          password: password,
          shouldRemember: shouldRemember,
        );

    if (!ref.mounted) return;

    switch (result) {
      case Success():
        state = const AsyncValue.data(null);
        ref.invalidate(sessionStatusProvider);
      case Error(:final error):
        state = AsyncValue.error(error, StackTrace.current);
    }
  }
}
