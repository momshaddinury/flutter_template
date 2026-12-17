import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_template/src/core/base/result.dart';
import 'package:flutter_template/src/core/di/dependency_injection.dart';
import 'package:flutter_template/src/domain/entities/profile_entity.dart';
import 'package:flutter_template/src/domain/failures/business_failure.dart';
import 'package:flutter_template/src/domain/repositories/profile_repository.dart';
import 'package:flutter_template/src/presentation/features/profile/riverpod/profile_provider.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeProfileRepository implements ProfileRepository {
  _FakeProfileRepository(this.result);

  final Result<ProfileEntity, BusinessFailure> result;

  @override
  Future<Result<ProfileEntity, BusinessFailure>> getProfile() async => result;
}

void main() {
  const emily = ProfileEntity(
    username: 'emilys',
    email: 'emily@x.dev',
    firstName: 'Emily',
    lastName: 'Johnson',
    imageUrl: 'https://x.dev/emily.png',
  );

  ProviderContainer containerWith(
    Result<ProfileEntity, BusinessFailure> result,
  ) {
    return ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [
        profileRepositoryProvider.overrideWithValue(
          _FakeProfileRepository(result),
        ),
      ],
    );
  }

  group('profileProvider', () {
    test('shows loading, then the profile', () async {
      final container = containerWith(const Success(emily));
      final profile = container.listen(profileProvider, (_, _) {});

      expect(profile.read().isLoading, isTrue);

      await pumpEventQueue();

      expect(profile.read().value, emily);
    });

    test('shows loading, then the failure', () async {
      const failure = BusinessFailure.unreachable();
      final container = containerWith(const Error(failure));
      final profile = container.listen(profileProvider, (_, _) {});

      expect(profile.read().isLoading, isTrue);

      await pumpEventQueue();

      expect(profile.read(), isA<AsyncError<ProfileEntity>>());
      expect(profile.read().error, failure);
    });
  });
}
