import 'package:dart_mappable/dart_mappable.dart';

part 'login_model.mapper.dart';

/// The login reply also carries the user's details. The app reads those
/// from the profile endpoint, so this model keeps only the tokens.
@MappableClass(generateMethods: GenerateMethods.decode)
class LoginResponseModel with LoginResponseModelMappable {
  LoginResponseModel({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;

  static const fromJson = LoginResponseModelMapper.fromJson;
}

@MappableClass(generateMethods: GenerateMethods.encode)
class LoginRequestModel with LoginRequestModelMappable {
  LoginRequestModel({required this.username, required this.password});

  final String username;
  final String password;
}
