import 'package:flutter_template/src/core/base/result.dart';
import 'package:flutter_template/src/data/repositories/profile_repository_impl.dart';
import 'package:flutter_template/src/domain/entities/profile_entity.dart';
import 'package:flutter_template/src/domain/failures/business_failure.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/base/fake_crash_reporter.dart';
import '../services/network/fake_rest_client.dart';

void main() {
  late FakeRestClient remote;
  late ProfileRepositoryImpl repository;

  setUp(() {
    remote = FakeRestClient();
    repository = ProfileRepositoryImpl(
      remote: remote,
      crashReporter: FakeCrashReporter(),
    );
  });

  group('ProfileRepositoryImpl.getProfile', () {
    test('maps the current user onto the profile', () async {
      remote.currentUserBody = {
        'id': 1,
        'username': 'emilys',
        'email': 'emily@x.dev',
        'firstName': 'Emily',
        'lastName': 'Johnson',
        'gender': 'female',
        'image': 'https://x.dev/emily.png',
      };

      final result = await repository.getProfile();

      final profile = (result as Success<ProfileEntity, BusinessFailure>).data;
      expect(profile.username, 'emilys');
      expect(profile.email, 'emily@x.dev');
      expect(profile.fullName, 'Emily Johnson');
      expect(profile.imageUrl, 'https://x.dev/emily.png');
    });

    test('an unreachable server is an Unreachable failure', () async {
      remote.currentUserThrows = connectionError();

      final result = await repository.getProfile();

      final failure = (result as Error<ProfileEntity, BusinessFailure>).error;
      expect(failure, isA<Unreachable>());
    });

    test('a reply with a missing field is an Unexpected failure', () async {
      remote.currentUserBody = {'username': 'emilys'};

      final result = await repository.getProfile();

      final failure = (result as Error<ProfileEntity, BusinessFailure>).error;
      expect(failure, isA<Unexpected>());
    });
  });
}
