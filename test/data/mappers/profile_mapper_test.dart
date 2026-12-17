import 'package:flutter_template/src/data/mappers/profile_mapper.dart';
import 'package:flutter_template/src/data/models/profile_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ProfileMapper maps every model field onto the entity', () {
    final model = ProfileModel(
      username: 'emilys',
      email: 'emily@x.dev',
      firstName: 'Emily',
      lastName: 'Johnson',
      image: 'https://x.dev/emily.png',
    );

    final entity = const ProfileMapper().toEntity(model);

    expect(entity.username, 'emilys');
    expect(entity.email, 'emily@x.dev');
    expect(entity.firstName, 'Emily');
    expect(entity.lastName, 'Johnson');
    expect(entity.imageUrl, 'https://x.dev/emily.png');
  });
}
