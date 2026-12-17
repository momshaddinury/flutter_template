import '../../core/base/result.dart';
import '../entities/profile_entity.dart';
import '../failures/business_failure.dart';

abstract interface class ProfileRepository {
  /// The profile of the signed-in user.
  Future<Result<ProfileEntity, BusinessFailure>> getProfile();
}
