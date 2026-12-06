class ProfileUpdate {
  const ProfileUpdate({
    required this.username,
    required this.name,
    required this.desiredSalary,
    required this.desiredFormat,
    required this.desiredGrade,
  });

  final String username;
  final String? name;
  final int? desiredSalary;
  final String? desiredFormat;
  final int? desiredGrade;
}
