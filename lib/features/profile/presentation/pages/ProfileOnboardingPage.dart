import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:find_job_app/core/di/InjectionContainer.dart';
import 'package:find_job_app/core/theme/AppColors.dart';
import 'package:find_job_app/core/utils/Result.dart';
import 'package:find_job_app/core/widgets/FindJobArches.dart';
import 'package:find_job_app/core/widgets/FindJobBrand.dart';
import 'package:find_job_app/core/widgets/LoadingIndicator.dart';
import 'package:find_job_app/features/auth/presentation/widgets/RegistrationFormScaffold.dart';
import 'package:find_job_app/features/home/domain/services/ProfileRecommendations.dart';
import 'package:find_job_app/features/orders/domain/entities/OrderEntity.dart';
import 'package:find_job_app/features/profile/domain/entities/ProfileEntity.dart';
import 'package:find_job_app/features/profile/domain/entities/ProfileUpdate.dart';
import 'package:find_job_app/features/profile/domain/entities/WorkPreferences.dart';
import 'package:find_job_app/features/profile/domain/repositories/ProfileRepository.dart';
import 'package:find_job_app/features/profile/presentation/widgets/OnboardingWelcome.dart';
import 'package:find_job_app/features/vacancies/domain/entities/SkillEntity.dart';
import 'package:find_job_app/features/vacancies/domain/entities/VacancyEntity.dart';
import 'package:find_job_app/features/vacancies/presentation/widgets/VacancyCard.dart';

enum _Step { welcome, skills, work, grade, done }

typedef _Matches = (Result<List<VacancyEntity>>, Result<List<OrderEntity>>);

class ProfileOnboardingPage extends StatefulWidget {
  const ProfileOnboardingPage({super.key, required this.userId});

  final int userId;

  @override
  State<ProfileOnboardingPage> createState() => _ProfileOnboardingPageState();
}

class _ProfileOnboardingPageState extends State<ProfileOnboardingPage> {
  final _profiles = sl<ProfileRepository>();
  final _search = TextEditingController();
  final _selected = <int, SkillEntity>{};
  late Future<Result<List<SkillEntity>>> _catalog = _profiles.getSkills();
  late final _recommendations = ProfileRecommendations(sl(), sl());
  late Future<_Matches> _matches;
  late ProfileEntity _savedProfile;
  _Step _step = _Step.welcome;
  String? _format;
  WorkSchedule? _schedule;
  int? _grade;
  bool _welcomed = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _goTo(_Step step) {
    FocusScope.of(context).unfocus();
    setState(() {
      _step = step;
      _error = null;
    });
  }

  void _back() {
    if (!_saving) _goTo(_Step.values[_step.index - 1]);
  }

  Future<void> _save() async {
    if (_saving || _grade == null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final current = await _profiles.getProfileByUser(widget.userId);
      if (!mounted) return;
      if (current case Failed(:final failure)) {
        setState(() => _error = failure.message);
        return;
      }
      final profile = (current as Success<ProfileEntity>).data;
      final preferred = await _profiles.updateProfile(
        profile.id,
        ProfileUpdate(
          username: profile.username,
          name: profile.name,
          desiredSalary: profile.desiredSalary,
          desiredFormat: _format,
          desiredSchedule: _schedule,
          desiredGrade: _grade,
        ),
      );
      if (!mounted) return;
      if (preferred case Failed(:final failure)) {
        setState(() => _error = failure.message);
        return;
      }

      final refreshed = (preferred as Success<ProfileEntity>).data;
      final saved = await _profiles.setSkills(
        profile.id,
        {
          ...refreshed.skills.map((skill) => skill.id),
          ..._selected.keys,
        }.toList(),
      );
      if (!mounted) return;
      switch (saved) {
        case Success(:final data):
          _savedProfile = data;
          _matches = _findMatches();
          _goTo(_Step.done);
        case Failed(:final failure):
          setState(() => _error = failure.message);
      }
    } catch (_) {
      if (mounted)
        setState(
          () => _error = 'Не удалось сохранить ответы. Попробуй ещё раз.',
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<_Matches> _findMatches() => (
    _recommendations.findVacancies(_savedProfile),
    _recommendations.findOrders(_savedProfile),
  ).wait;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving && (_step == _Step.welcome || _step == _Step.done),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !_saving && _step != _Step.welcome && _step != _Step.done)
        _back();
    },
    child: AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      child: KeyedSubtree(
        key: ValueKey(_step),
        child: switch (_step) {
          _Step.welcome => OnboardingWelcome(
            animate: !_welcomed,
            onStart: () {
              _welcomed = true;
              _goTo(_Step.skills);
            },
          ),
          _Step.skills => _question(
            title: 'Что ты умеешь?',
            description: 'Выбери навыки для своей подборки.',
            content: _skillChoices(),
            footer: '${_selected.length} выбрано',
            onNext: _selected.isEmpty ? null : () => _goTo(_Step.work),
          ),
          _Step.work => _question(
            title: 'Как тебе удобно\nработать?',
            content: _workChoices(),
            onNext: _format == null || _schedule == null
                ? null
                : () => _goTo(_Step.grade),
          ),
          _Step.grade => _question(
            title: 'Какой у тебя\nуровень?',
            content: _gradeChoices(),
            onNext: _grade == null || _saving ? null : _save,
            action: _saving ? 'Сохраняем…' : 'Сохранить',
          ),
          _Step.done => _result(),
        },
      ),
    ),
  );

  Widget _question({
    required String title,
    required Widget content,
    required VoidCallback? onNext,
    String? description,
    String? footer,
    String action = 'Дальше',
  }) => Scaffold(
    backgroundColor: AppColors.card,
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: ListView(
          key: ValueKey(_step),
          padding: EdgeInsets.zero,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            ColoredBox(
              color: AppColors.secondary,
              child: SafeArea(
                bottom: false,
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Positioned(
                      right: -44,
                      bottom: -30,
                      width: 140,
                      height: 110,
                      child: const FindJobArches(showDots: false),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton.filled(
                                tooltip: 'Назад',
                                onPressed: _saving ? null : _back,
                                style: IconButton.styleFrom(
                                  backgroundColor: AppColors.card,
                                  foregroundColor: AppColors.primary,
                                ),
                                icon: const Icon(Icons.arrow_back_rounded),
                              ),
                              const FindJobBrand(showMark: false),
                            ],
                          ),
                          const SizedBox(height: 15),
                          Row(
                            spacing: 6,
                            children: [
                              for (var index = 1; index <= 3; index++)
                                Expanded(
                                  child: Container(
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(
                                        alpha: index <= _step.index ? 1 : .22,
                                      ),
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Шаг ${_step.index} из 3',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(title, style: findJobHeadline(context, 36)),
                          if (description != null) ...[
                            const SizedBox(height: 14),
                            Text(
                              description,
                              style: registrationDescriptionStyle.copyWith(
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 26,
                  child: ColoredBox(color: AppColors.secondary),
                ),
                Material(
                  color: AppColors.card,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(26),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                    child: content,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 6, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error case final error?) ...[
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (footer != null) ...[
                  Text(footer, style: TextStyle(color: AppColors.muted)),
                  const SizedBox(height: 8),
                ],
                RegistrationActionButton(label: action, onPressed: onNext),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _skillChoices() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TextField(
        controller: _search,
        textInputAction: TextInputAction.search,
        decoration: const InputDecoration(
          hintText: 'Найти навык',
          prefixIcon: Icon(Symbols.search),
        ),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => FocusScope.of(context).unfocus(),
      ),
      const SizedBox(height: 24),
      FutureBuilder<Result<List<SkillEntity>>>(
        future: _catalog,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: LinearProgressIndicator(),
            );
          }
          if (snapshot.data case Success(:final data)) {
            final query = _search.text.trim().toLowerCase();
            final choices = query.isEmpty
                ? {
                    ..._selected,
                    for (final skill in data.take(12)) skill.id: skill,
                  }.values
                : data.where(
                    (skill) => skill.name.toLowerCase().contains(query),
                  );
            if (choices.isEmpty) return const Text('Навыки не найдены');
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  query.isEmpty ? 'Навыки' : 'Результаты поиска',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final skill in choices)
                      _chip(skill.name, _selected.containsKey(skill.id), (
                        selected,
                      ) {
                        setState(() {
                          if (selected) {
                            _selected[skill.id] = skill;
                          } else {
                            _selected.remove(skill.id);
                          }
                        });
                      }),
                  ],
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Не удалось загрузить навыки.'),
              TextButton(
                onPressed: () =>
                    setState(() => _catalog = _profiles.getSkills()),
                child: const Text('Повторить'),
              ),
            ],
          );
        },
      ),
    ],
  );

  Widget _workChoices() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text(
        'Формат работы',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 12),
      for (final (index, format) in profileWorkFormats.indexed) ...[
        _choice(
          format,
          _format == format,
          () => setState(() => _format = format),
          icon: const [
            Symbols.laptop_chromebook,
            Symbols.sync_alt,
            Symbols.apartment,
          ][index],
        ),
        const SizedBox(height: 8),
      ],
      const SizedBox(height: 16),
      const Text('График', style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final schedule in WorkSchedule.values)
            _chip(
              schedule.label,
              _schedule == schedule,
              (selected) =>
                  setState(() => _schedule = selected ? schedule : null),
            ),
        ],
      ),
    ],
  );

  Widget _gradeChoices() {
    const descriptions = [
      'Начинаю и ищу стажировку',
      'Уже делаю первые проекты',
      'Работаю самостоятельно',
      'Веду сложные проекты',
      'Руковожу командой',
    ];
    return Column(
      spacing: 8,
      children: [
        for (final (index, label) in VacancyCard.grades.indexed)
          _choice(
            label,
            _grade == index,
            _saving ? null : () => setState(() => _grade = index),
            description: descriptions[index],
          ),
      ],
    );
  }

  Widget _chip(String label, bool selected, ValueChanged<bool> onSelected) =>
      FilterChip(
        shape: const StadiumBorder(),
        side: BorderSide(
          color: selected
              ? AppColors.primary.withValues(alpha: .45)
              : AppColors.border,
        ),
        selectedColor: AppColors.secondary,
        label: Text(label),
        selected: selected,
        onSelected: onSelected,
      );

  Widget _choice(
    String title,
    bool selected,
    VoidCallback? onTap, {
    IconData? icon,
    String? description,
  }) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected ? AppColors.tertiary : AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected
              ? AppColors.primary.withValues(alpha: .45)
              : AppColors.border,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                if (icon != null) ...[
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 20, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (description != null)
                        Text(
                          description,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.muted,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 22,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _result() => Scaffold(
    backgroundColor: AppColors.secondary,
    body: SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 88, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 34,
                    backgroundColor: AppColors.salary.withValues(alpha: .12),
                    child: Icon(
                      Icons.check_rounded,
                      size: 34,
                      color: AppColors.salary,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Отлично!',
                  textAlign: TextAlign.center,
                  style: findJobHeadline(context, 50),
                ),
                const SizedBox(height: 14),
                FutureBuilder<_Matches>(
                  future: _matches,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const FindJobLoading(
                        message: 'Ищем вакансии и заказы',
                      );
                    }
                    final vacancies = snapshot.data?.$1;
                    final orders = snapshot.data?.$2;
                    final vacancyCount =
                        vacancies is Success<List<VacancyEntity>>
                        ? vacancies.data.length
                        : null;
                    final orderCount = orders is Success<List<OrderEntity>>
                        ? orders.data.length
                        : null;
                    final hasMatches =
                        (vacancyCount ?? 0) + (orderCount ?? 0) > 0;
                    final hasError = vacancyCount == null || orderCount == null;
                    return Column(
                      children: [
                        Text(
                          hasMatches
                              ? 'Подборка готова.'
                              : hasError
                              ? 'Профиль готов.'
                              : 'Пока нет совпадений.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        if (hasMatches) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Нашёл совпадения по твоим ответам.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.muted),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Row(
                          spacing: 12,
                          children: [
                            Expanded(
                              child: _resultCard(
                                'Вакансии',
                                vacancyCount,
                                Symbols.work,
                              ),
                            ),
                            Expanded(
                              child: _resultCard(
                                'Заказы',
                                orderCount,
                                Symbols.assignment,
                              ),
                            ),
                          ],
                        ),
                        if (hasError)
                          TextButton(
                            onPressed: () =>
                                setState(() => _matches = _findMatches()),
                            child: const Text('Повторить подбор'),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 22),
                Text(
                  'Ответы сохранены в профиле.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
            child: RegistrationActionButton(
              label: 'На главную',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _resultCard(String label, int? count, IconData icon) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.border),
    ),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.tertiary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppColors.primary, size: 20),
            ),
          ),
          Text(count?.toString() ?? '—', style: findJobHeadline(context, 38)),
          Text(
            label,
            style: TextStyle(
              color: AppColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}
