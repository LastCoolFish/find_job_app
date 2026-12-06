import 'package:find_job_app/core/error/Exceptions.dart';
import 'package:find_job_app/core/error/Failures.dart';
import 'package:find_job_app/core/utils/Result.dart';
import 'package:find_job_app/features/profile/data/datasources/ProfileRemoteDataSource.dart';
import 'package:find_job_app/features/profile/domain/entities/ProfileEntity.dart';
import 'package:find_job_app/features/profile/domain/entities/ProfileUpdate.dart';
import 'package:find_job_app/features/profile/domain/entities/UserEntity.dart';
import 'package:find_job_app/features/profile/domain/repositories/ProfileRepository.dart';
import 'package:find_job_app/features/vacancies/domain/entities/SkillEntity.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileRemoteDataSource remoteDataSource;

  ProfileRepositoryImpl(this.remoteDataSource);

  @override
  Future<Result<ProfileEntity>> getProfileByUser(int userId) =>
      _guard(() => remoteDataSource.getProfileByUser(userId));

  @override
  Future<Result<ProfileEntity>> updateProfile(
    int profileId,
    ProfileUpdate update,
  ) => _guard(() => remoteDataSource.updateProfile(profileId, update));

  @override
  Future<Result<UserEntity>> getUser(int userId) =>
      _guard(() => remoteDataSource.getUser(userId));

  @override
  Future<Result<List<SkillEntity>>> getSkills() =>
      _guard(() => remoteDataSource.getSkills());

  @override
  Future<Result<ProfileEntity>> setSkills(int profileId, List<int> skillIds) =>
      _guard(() => remoteDataSource.setSkills(profileId, skillIds));

  /// Turns data-layer exceptions into a Result.
  Future<Result<T>> _guard<T>(Future<T> Function() request) async {
    try {
      return Success(await request());
    } on NetworkException catch (e) {
      return Failed(NetworkFailure(e.message));
    } on ServerException catch (e) {
      return Failed(ServerFailure(e.message));
    }
  }
}
