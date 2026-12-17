import '../../core/base/result.dart';
import '../entities/profile_entity.dart';
import '../failures/business_failure.dart';
import '../repositories/profile_repository.dart';

final class GetProfileUseCase {
  GetProfileUseCase(this.repository);

  final ProfileRepository repository;

  Future<Result<ProfileEntity, BusinessFailure>> call() async {
    return repository.getProfile();
  }
}
