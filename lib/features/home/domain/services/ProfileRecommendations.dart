import 'package:find_job_app/core/utils/Result.dart';
import 'package:find_job_app/features/orders/domain/entities/OrderEntity.dart';
import 'package:find_job_app/features/orders/domain/entities/OrderFilters.dart';
import 'package:find_job_app/features/orders/domain/repositories/OrdersRepository.dart';
import 'package:find_job_app/features/profile/domain/entities/ProfileEntity.dart';
import 'package:find_job_app/features/vacancies/domain/entities/VacancyEntity.dart';
import 'package:find_job_app/features/vacancies/domain/entities/VacancyFilters.dart';
import 'package:find_job_app/features/vacancies/domain/repositories/VacanciesRepository.dart';

class ProfileRecommendations {
  const ProfileRecommendations(this._vacancies, this._orders);

  final VacanciesRepository _vacancies;
  final OrdersRepository _orders;
  static const _seedSkillCount = 3;

  Future<Result<List<VacancyEntity>>> findVacancies(
    ProfileEntity profile, {
    int limit = 10,
    bool includeSimilar = false,
  }) async {
    if (profile.skills.isEmpty) {
      return _vacancies.getVacancies(
        filters: VacancyFilters(
          salaryMin: profile.desiredSalary,
          grade: profile.desiredGrade,
        ),
        limit: limit,
      );
    }

    // The skills endpoint requires every requested skill. Query each seed
    // separately so a vacancy matching any of them can be included.
    final results = await Future.wait([
      for (final skill in profile.skills.take(_seedSkillCount))
        _vacancies.getVacanciesBySkills([skill.id]),
    ]);
    final candidates = <int, VacancyEntity>{};
    for (final result in results) {
      switch (result) {
        case Success(:final data):
          for (final vacancy in data) {
            candidates.putIfAbsent(vacancy.id, () => vacancy);
          }
        case Failed(:final failure):
          return Failed(failure);
      }
    }

    final fitting = candidates.values.where(
      (vacancy) => _fits(vacancy, profile),
    );
    final matches = fitting.where(
      (vacancy) => _matchesFormat(vacancy, profile.desiredFormat),
    );
    final picks = matches.isNotEmpty || !includeSimilar
        ? matches
        : fitting.isNotEmpty
        ? fitting
        : candidates.values;
    return Success(picks.take(limit).toList());
  }

  Future<Result<List<OrderEntity>>> findOrders(
    ProfileEntity profile, {
    int limit = 10,
  }) async {
    final terms = profile.skills
        .map((skill) => skill.name.trim())
        .where((name) => name.isNotEmpty)
        .toSet()
        .take(_seedSkillCount);
    final results = await Future.wait([
      for (final term in terms)
        _orders.getOrders(
          filters: OrderFilters(name: term),
          limit: limit,
        ),
    ]);
    final matches = <int, OrderEntity>{};
    for (final result in results) {
      switch (result) {
        case Success(:final data):
          for (final order in data) {
            matches.putIfAbsent(order.id, () => order);
          }
        case Failed(:final failure):
          return Failed(failure);
      }
    }
    final newest = matches.values.toList()
      ..sort(
        (a, b) => b.publicationTimestamp.compareTo(a.publicationTimestamp),
      );
    return Success(newest.take(limit).toList());
  }

  static bool _fits(VacancyEntity vacancy, ProfileEntity profile) {
    final grade = profile.desiredGrade;
    final salary = profile.desiredSalary;
    return (grade == null || vacancy.grade == null || vacancy.grade == grade) &&
        (salary == null || vacancy.salary == null || vacancy.salary! >= salary);
  }

  static bool _matchesFormat(VacancyEntity vacancy, String? desiredFormat) {
    final format = vacancy.format?.toLowerCase();
    if (format == null || format.isEmpty) return true;
    return switch (desiredFormat) {
      'Удалённо' => format.contains('удал'),
      'Гибрид' => format.contains('гибрид'),
      'В офисе' => format.contains('офис') || format.contains('мест'),
      _ => true,
    };
  }
}
