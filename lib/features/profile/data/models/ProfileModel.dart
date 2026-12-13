import 'package:find_job_app/features/profile/domain/entities/ProfileEntity.dart';
import 'package:find_job_app/features/profile/domain/entities/WorkPreferences.dart';
import 'package:find_job_app/features/vacancies/data/models/SkillModel.dart';

class ProfileModel extends ProfileEntity {
  const ProfileModel({
    required super.id,
    required super.userId,
    required super.username,
    required super.name,
    required super.desiredSalary,
    required super.desiredFormat,
    super.desiredSchedule,
    required super.desiredGrade,
    required super.skills,
  });

  static const _schedulePrefix = 'График: ';
  static const _scheduleSeparator = ' · $_schedulePrefix';

  // The profile API currently has a single free-text field for how the user
  // wants to work. A labelled suffix keeps the schedule synced and readable
  // in older versions of the app.
  static String? encodeDesiredFormat(String? format, WorkSchedule? schedule) {
    if (schedule == null) return format;
    if (format == null || format.isEmpty)
      return '$_schedulePrefix${schedule.label}';
    return '$format$_scheduleSeparator${schedule.label}';
  }

  static (String?, WorkSchedule?) _decodeDesiredFormat(String? stored) {
    if (stored == null) return (null, null);
    final separator = stored.lastIndexOf(_scheduleSeparator);
    final scheduleLabel = separator >= 0
        ? stored.substring(separator + _scheduleSeparator.length)
        : stored.startsWith(_schedulePrefix)
        ? stored.substring(_schedulePrefix.length)
        : null;
    final schedule = WorkSchedule.values
        .where((value) => value.label == scheduleLabel)
        .firstOrNull;
    if (schedule == null) return (stored, null);
    return (separator < 0 ? null : stored.substring(0, separator), schedule);
  }

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    final (format, schedule) = _decodeDesiredFormat(
      json['desired_format'] as String?,
    );
    return ProfileModel(
      id: json['id'] as int,
      userId: json['user_id'] as int,
      username: json['username'] as String,
      name: json['name'] as String?,
      desiredSalary: json['desired_salary'] as int?,
      desiredFormat: format,
      desiredSchedule: schedule,
      desiredGrade: json['desired_grade'] as int?,
      skills: (json['skills'] as List<dynamic>)
          .map((e) => SkillModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
