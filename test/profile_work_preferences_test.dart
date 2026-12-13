import 'package:dio/dio.dart';
import 'package:find_job_app/core/network/ApiClient.dart';
import 'package:find_job_app/features/profile/data/datasources/ProfileRemoteDataSource.dart';
import 'package:find_job_app/features/profile/data/models/ProfileModel.dart';
import 'package:find_job_app/features/profile/domain/entities/ProfileUpdate.dart';
import 'package:find_job_app/features/profile/domain/entities/WorkPreferences.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> profileJson(String? format) => {
  'id': 14,
  'user_id': 9,
  'username': 'candidate',
  'name': null,
  'desired_salary': null,
  'desired_format': format,
  'desired_grade': 2,
  'skills': [],
};

void main() {
  test('legacy work formats remain intact', () {
    for (final format in [
      null,
      'Гибрид',
      'Свободный формат · по договорённости',
    ]) {
      final profile = ProfileModel.fromJson(profileJson(format));
      expect(profile.desiredFormat, format);
      expect(profile.desiredSchedule, isNull);
      expect(
        ProfileModel.encodeDesiredFormat(
          profile.desiredFormat,
          profile.desiredSchedule,
        ),
        format,
      );
    }
  });

  test('schedule can round trip without a work format', () {
    final format = ProfileModel.encodeDesiredFormat(
      null,
      WorkSchedule.partTime,
    );
    final profile = ProfileModel.fromJson(profileJson(format));
    expect(profile.desiredFormat, isNull);
    expect(profile.desiredSchedule, WorkSchedule.partTime);
  });

  test('saving work preferences uses the existing profile API', () async {
    final api = ApiClient.create();
    addTearDown(api.dio.close);
    api.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.method, 'PUT');
          expect(options.path, '/profiles/14');
          final data = options.data as Map<String, dynamic>;
          expect(data['desired_format'], 'Удалённо · График: Гибкий');
          expect(data['desired_grade'], 2);
          handler.resolve(
            Response(
              requestOptions: options,
              data: profileJson(data['desired_format'] as String),
            ),
          );
        },
      ),
    );
    final profile = await ProfileRemoteDataSourceImpl(api).updateProfile(
      14,
      const ProfileUpdate(
        username: 'candidate',
        name: null,
        desiredSalary: null,
        desiredFormat: 'Удалённо',
        desiredSchedule: WorkSchedule.flexible,
        desiredGrade: 2,
      ),
    );
    expect(profile.desiredFormat, 'Удалённо');
    expect(profile.desiredSchedule, WorkSchedule.flexible);
  });
}
