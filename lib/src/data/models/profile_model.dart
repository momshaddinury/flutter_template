import 'package:dart_mappable/dart_mappable.dart';

part 'profile_model.mapper.dart';

@MappableClass(generateMethods: GenerateMethods.decode)
class ProfileModel with ProfileModelMappable {
  ProfileModel({
    required this.username,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.image,
  });

  final String username;
  final String email;
  final String firstName;
  final String lastName;
  final String image;

  static const fromJson = ProfileModelMapper.fromJson;
}
