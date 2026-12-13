import 'package:find_job_app/features/profile/domain/entities/WorkPreferences.dart';

class ProfileUpdate {
  const ProfileUpdate({
    required this.username,
    required this.name,
    required this.desiredSalary,
    required this.desiredFormat,
    this.desiredSchedule,
    required this.desiredGrade,
  });

  final String username;
  final String? name;
  final int? desiredSalary;
  final String? desiredFormat;
  final WorkSchedule? desiredSchedule;
  final int? desiredGrade;
}
