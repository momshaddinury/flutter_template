import '../../domain/entities/profile_entity.dart';
import '../models/profile_model.dart';

/// Crosses the model ↔ entity seam for the profile. The model keeps the
/// server's field names; the entity takes the names the app uses.
class ProfileMapper {
  const ProfileMapper();

  ProfileEntity toEntity(ProfileModel model) {
    return ProfileEntity(
      username: model.username,
      email: model.email,
      firstName: model.firstName,
      lastName: model.lastName,
      imageUrl: model.image,
    );
  }
}
