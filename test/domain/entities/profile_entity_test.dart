import 'package:flutter_template/src/domain/entities/profile_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fullName joins the first and last name', () {
    const profile = ProfileEntity(
      username: 'emilys',
      email: 'emily@x.dev',
      firstName: 'Emily',
      lastName: 'Johnson',
      imageUrl: 'https://x.dev/emily.png',
    );

    expect(profile.fullName, 'Emily Johnson');
  });
}
