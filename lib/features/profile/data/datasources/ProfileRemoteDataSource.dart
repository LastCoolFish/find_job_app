import 'package:dio/dio.dart';
import 'package:find_job_app/core/error/Exceptions.dart';
import 'package:find_job_app/core/network/ApiClient.dart';
import 'package:find_job_app/features/profile/data/models/ProfileModel.dart';
import 'package:find_job_app/features/profile/data/models/UserModel.dart';
import 'package:find_job_app/features/profile/domain/entities/ProfileUpdate.dart';
import 'package:find_job_app/features/vacancies/data/models/SkillModel.dart';

abstract class ProfileRemoteDataSource {
  /// `GET /profiles/by-user/{userId}`
  Future<ProfileModel> getProfileByUser(int userId);
  Future<ProfileModel> updateProfile(int profileId, ProfileUpdate update);

  /// `GET /users/{userId}`
  Future<UserModel> getUser(int userId);

  Future<List<SkillModel>> getSkills();

  Future<ProfileModel> setSkills(int profileId, List<int> skillIds);
}

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  final ApiClient apiClient;

  ProfileRemoteDataSourceImpl(this.apiClient);

  @override
  Future<ProfileModel> getProfileByUser(int userId) =>
      _get('/profiles/by-user/$userId', ProfileModel.fromJson);

  @override
  Future<ProfileModel> updateProfile(
    int profileId,
    ProfileUpdate update,
  ) async {
    final format = ProfileModel.encodeDesiredFormat(
      update.desiredFormat,
      update.desiredSchedule,
    );
    if (format != null && format.runes.length > 75) {
      throw const ServerException(
        'Чтобы сохранить график, выберите один из стандартных форматов работы.',
      );
    }
    try {
      final response = await apiClient.dio.put<Map<String, dynamic>>(
        '/profiles/$profileId',
        data: {
          'username': update.username,
          'name': update.name,
          'desired_salary': update.desiredSalary,
          'desired_format': format,
          'desired_grade': update.desiredGrade,
        },
        options: Options(extra: {'requiresAuth': true}),
      );
      final data = response.data;
      if (data == null) {
        throw const ServerException('Сервер не вернул обновлённый профиль.');
      }
      return ProfileModel.fromJson(data);
    } on DioException catch (error) {
      switch (error.type) {
        case DioExceptionType.connectionError:
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.sendTimeout:
          throw const NetworkException(
            'Не удалось связаться с сервером. Проверьте подключение.',
          );
        default:
          throw ServerException(switch (error.response?.statusCode) {
            409 => 'Этот ник уже занят.',
            422 => 'Сервер не принял данные. Проверьте заполненные поля.',
            401 || 403 =>
              'Сервер отклонил изменение профиля. Проверьте вход в аккаунт.',
            _ => 'Не удалось сохранить профиль. Попробуйте ещё раз.',
          });
      }
    } on FormatException {
      throw const ServerException(
        'Сервер вернул профиль в неизвестном формате.',
      );
    } on TypeError {
      throw const ServerException(
        'Сервер вернул профиль в неизвестном формате.',
      );
    }
  }

  @override
  Future<UserModel> getUser(int userId) =>
      _get('/users/$userId', UserModel.fromJson);

  @override
  Future<ProfileModel> setSkills(int profileId, List<int> skillIds) async {
    try {
      final response = await apiClient.dio.put(
        '/profiles/$profileId/skills',
        data: {'skill_ids': skillIds},
        options: Options(extra: {'requiresAuth': true}),
      );
      return ProfileModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionError) {
        throw const NetworkException();
      }
      throw ServerException(e.message ?? 'Server error');
    }
  }

  @override
  Future<List<SkillModel>> getSkills() async {
    try {
      final response = await apiClient.dio.get('/skills');
      return unwrapList(response.data)
          .map((item) => SkillModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionError) {
        throw const NetworkException();
      }
      throw ServerException(e.message ?? 'Server error');
    }
  }

  Future<T> _get<T>(String path, T Function(Map<String, dynamic>) parse) async {
    try {
      final response = await apiClient.dio.get(
        path,
        options: path.startsWith('/users/')
            ? Options(extra: {'requiresAuth': true})
            : null,
      );
      return parse(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionError) {
        throw const NetworkException();
      }
      throw ServerException(e.message ?? 'Server error');
    }
  }
}
