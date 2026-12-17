import '../../core/base/result.dart';
import '../../domain/entities/profile_entity.dart';
import '../../domain/failures/business_failure.dart';
import '../../domain/repositories/profile_repository.dart';
import '../base/repository.dart';
import '../mappers/profile_mapper.dart';
import '../models/profile_model.dart';
import '../services/network/rest_client.dart';

final class ProfileRepositoryImpl extends Repository
    implements ProfileRepository {
  ProfileRepositoryImpl({required this.remote, required super.crashReporter});

  final RestClient remote;

  static const _profileMapper = ProfileMapper();

  @override
  Future<Result<ProfileEntity, BusinessFailure>> getProfile() async {
    return asyncGuard(() async {
      final response = await remote.currentUser();
      final model = ProfileModel.fromJson(response.data);

      return _profileMapper.toEntity(model);
    });
  }
}
