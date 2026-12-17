import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/base/result.dart';
import '../../../../core/di/dependency_injection.dart';
import '../../../../domain/entities/profile_entity.dart';

part 'profile_provider.g.dart';

@riverpod
Future<ProfileEntity> profile(Ref ref) async {
  final result = await ref.watch(getProfileUseCaseProvider).call();

  return switch (result) {
    Success(:final data) => data,
    // WHY: Riverpod makes an AsyncError only when the provider throws, so
    // the page reads one state instead of a Result inside AsyncData.
    Error(:final error) => throw error,
  };
}
