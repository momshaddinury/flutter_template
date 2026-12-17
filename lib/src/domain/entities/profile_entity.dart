/// The signed-in user as the profile screen shows them.
final class ProfileEntity {
  const ProfileEntity({
    required this.username,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.imageUrl,
  });

  final String username;
  final String email;
  final String firstName;
  final String lastName;
  final String imageUrl;

  String get fullName => '$firstName $lastName';
}
