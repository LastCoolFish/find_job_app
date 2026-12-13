import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:find_job_app/core/theme/AppColors.dart';
import 'package:find_job_app/core/utils/Result.dart';
import 'package:find_job_app/core/widgets/FindJobAppBar.dart';
import 'package:find_job_app/core/widgets/InitialsAvatar.dart';
import 'package:find_job_app/core/widgets/SectionCard.dart';
import 'package:find_job_app/features/profile/domain/entities/ProfileEntity.dart';
import 'package:find_job_app/features/profile/domain/entities/ProfileUpdate.dart';
import 'package:find_job_app/features/profile/domain/entities/WorkPreferences.dart';
import 'package:find_job_app/features/profile/domain/repositories/ProfileRepository.dart';
import 'package:find_job_app/features/vacancies/presentation/widgets/VacancyCard.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({
    super.key,
    required this.profile,
    required this.repository,
  });

  final ProfileEntity profile;
  final ProfileRepository repository;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.name);
  late final _username = TextEditingController(text: widget.profile.username);
  late final _salary = TextEditingController(
    text: widget.profile.desiredSalary?.toString(),
  );
  late String _format = widget.profile.desiredFormat ?? '';
  late WorkSchedule? _schedule = widget.profile.desiredSchedule;
  late int? _grade = widget.profile.desiredGrade;
  bool _saving = false;
  bool _validate = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _salary.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_form.currentState!.validate()) {
      setState(() => _validate = true);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final name = _name.text.trim();
    final Result<ProfileEntity> result = await widget.repository.updateProfile(
      widget.profile.id,
      ProfileUpdate(
        username: _username.text.trim(),
        name: name.isEmpty ? null : name,
        desiredSalary: int.tryParse(_salary.text),
        desiredFormat: _format.isEmpty ? null : _format,
        desiredSchedule: _schedule,
        desiredGrade: _grade,
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    result.when(
      success: (profile) => Navigator.of(context).pop(profile),
      failure: (failure) => setState(() => _error = failure.message),
    );
  }

  @override
  Widget build(BuildContext context) {
    final savedFormat = widget.profile.desiredFormat;
    final savedGrade = widget.profile.desiredGrade;
    final grades = VacancyCard.grades;
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: const FindJobAppBar(title: 'Редактировать профиль'),
        body: SafeArea(
          top: false,
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Form(
                key: _form,
                autovalidateMode: _validate
                    ? AutovalidateMode.onUserInteraction
                    : AutovalidateMode.disabled,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    SectionCard(
                      title: 'О себе',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ListenableBuilder(
                            listenable: Listenable.merge([_name, _username]),
                            builder: (context, _) {
                              final name = _name.text.trim();
                              final username = _username.text.trim();
                              return Row(
                                children: [
                                  InitialsAvatar(
                                    name: name.isEmpty
                                        ? (username.isEmpty
                                              ? widget.profile.username
                                              : username)
                                        : name,
                                    size: 56,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      username.isEmpty
                                          ? widget.profile.username
                                          : username,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleLarge,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _name,
                            enabled: !_saving,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(labelText: 'Имя'),
                            validator: (value) =>
                                (value ?? '').trim().runes.length > 150
                                ? 'Имя должно быть не длиннее 150 символов.'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _username,
                            enabled: !_saving,
                            autocorrect: false,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(labelText: 'Ник'),
                            validator: (value) {
                              final username = (value ?? '').trim();
                              if (username.isEmpty) return 'Укажите ник.';
                              if (username.runes.length > 50) {
                                return 'Ник должен быть не длиннее 50 символов.';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    SectionCard(
                      title: 'Что ищу',
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _salary,
                            enabled: !_saving,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Желаемая зарплата',
                              suffixText: '₽',
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) return null;
                              final salary = int.tryParse(value);
                              return salary == null ||
                                      salary < 0 ||
                                      salary > 2147483647
                                  ? 'Укажите сумму от 0 до 2 147 483 647 ₽.'
                                  : null;
                            },
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _format,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Формат работы',
                            ),
                            onChanged: _saving
                                ? null
                                : (value) => _format = value ?? '',
                            items: [
                              const DropdownMenuItem(
                                value: '',
                                child: Text('Не указан'),
                              ),
                              for (final format in profileWorkFormats)
                                DropdownMenuItem(
                                  value: format,
                                  child: Text(format),
                                ),
                              if (savedFormat != null &&
                                  savedFormat.isNotEmpty &&
                                  !profileWorkFormats.contains(savedFormat))
                                DropdownMenuItem(
                                  value: savedFormat,
                                  child: Text(
                                    savedFormat,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<WorkSchedule>(
                            initialValue: _schedule,
                            isExpanded: true,
                            hint: const Text('Не указан'),
                            decoration: const InputDecoration(
                              labelText: 'График',
                            ),
                            onChanged: _saving
                                ? null
                                : (value) => _schedule = value,
                            items: [
                              const DropdownMenuItem<WorkSchedule>(
                                child: Text('Не указан'),
                              ),
                              for (final schedule in WorkSchedule.values)
                                DropdownMenuItem(
                                  value: schedule,
                                  child: Text(
                                    schedule.label,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<int>(
                            initialValue: _grade,
                            isExpanded: true,
                            hint: const Text('Не указан'),
                            decoration: const InputDecoration(
                              labelText: 'Грейд',
                            ),
                            onChanged: _saving
                                ? null
                                : (value) => _grade = value,
                            items: [
                              const DropdownMenuItem<int>(
                                child: Text('Не указан'),
                              ),
                              for (final (index, label) in grades.indexed)
                                DropdownMenuItem(
                                  value: index,
                                  child: Text(label),
                                ),
                              if (savedGrade != null &&
                                  (savedGrade < 0 ||
                                      savedGrade >= grades.length))
                                DropdownMenuItem(
                                  value: savedGrade,
                                  child: Text('$savedGrade'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: ColoredBox(
          color: AppColors.card,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Align(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_error case final error?) ...[
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            error,
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      FilledButton(
                        onPressed: _saving ? null : _save,
                        child: Text(_saving ? 'Сохраняем…' : 'Сохранить'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
