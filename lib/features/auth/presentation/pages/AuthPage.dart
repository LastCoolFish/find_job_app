import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:find_job_app/app/AuthNavigation.dart';
import 'package:find_job_app/features/auth/domain/repositories/AuthRepository.dart';
import 'package:find_job_app/core/config/EnvConfig.dart';
import 'package:find_job_app/core/di/InjectionContainer.dart';
import 'package:find_job_app/core/network/ApiClient.dart';
import 'package:find_job_app/features/auth/data/datasources/AuthRemoteDataSource.dart';
import 'package:find_job_app/core/theme/AppColors.dart';
import 'package:find_job_app/core/widgets/FindJobArches.dart';
import 'package:find_job_app/core/widgets/FindJobBrand.dart';
import 'package:find_job_app/features/auth/presentation/pages/ConfirmRegistrationEmailPage.dart';
import 'package:find_job_app/features/auth/presentation/widgets/AuthFormScaffold.dart';
import 'package:find_job_app/features/auth/presentation/widgets/RegistrationFormScaffold.dart';
import 'package:find_job_app/features/notifications/data/PushRegistrationService.dart';
import 'package:find_job_app/features/profile/presentation/pages/ProfileOnboardingPage.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, this.onComplete});

  final ValueChanged<String>? onComplete;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage>
    with SingleTickerProviderStateMixin {
  late final _drag = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  bool _opening = false;
  double _dragDistance = 0;

  void _updateSwipe(DragUpdateDetails details) {
    if (_opening) return;
    final height = MediaQuery.sizeOf(context).height;
    _dragDistance = (_dragDistance - details.delta.dy).clamp(0.0, height);
    if (!MediaQuery.disableAnimationsOf(context)) {
      _drag.value = _dragDistance / height;
    }
  }

  void _cancelSwipe() {
    _dragDistance = 0;
    _drag.animateBack(0, curve: Curves.easeOutCubic);
  }

  void _finishSwipe(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final threshold = (MediaQuery.sizeOf(context).height * .12).clamp(35, 72);
    if (velocity < -350 || (_dragDistance >= threshold && velocity <= 0)) {
      _openForm(context, register: true);
    } else {
      _cancelSwipe();
    }
  }

  @override
  void dispose() {
    _drag.dispose();
    super.dispose();
  }

  Future<void> _openForm(BuildContext context, {required bool register}) async {
    if (_opening) return;
    _opening = true;
    final start = register ? 1.0 - _drag.value : 1.0;
    _dragDistance = 0;
    _drag.value = 0;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final email = await Navigator.of(context).push<String>(
      PageRouteBuilder<String>(
        pageBuilder: (_, _, _) =>
            _AccountForm(register: register, onComplete: widget.onComplete),
        transitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 340),
        reverseTransitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 260),
        transitionsBuilder: (context, animation, _, child) {
          if (MediaQuery.disableAnimationsOf(context)) return child;
          return SlideTransition(
            position: Tween(
              begin: register ? Offset(0, start) : const Offset(1, 0),
              end: Offset.zero,
            ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(animation),
            child: child,
          );
        },
      ),
    );
    _opening = false;
    if (!context.mounted || email == null) return;
    Navigator.of(context).pop(email);
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      _welcome(context),
      AnimatedBuilder(
        animation: _drag,
        builder: (context, child) {
          if (_drag.value == 0) return const SizedBox.shrink();
          return FractionalTranslation(
            translation: Offset(0, 1 - _drag.value),
            child: child,
          );
        },
        child: const IgnorePointer(
          child: ExcludeSemantics(
            child: ExcludeFocus(child: _AccountForm(register: true)),
          ),
        ),
      ),
    ],
  );

  Widget _welcome(BuildContext context) => Scaffold(
    appBar: AppBar(title: const FindJobBrand()),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final needsScroll =
                  constraints.maxHeight < 560 ||
                  MediaQuery.textScalerOf(context).scale(1) > 1.25;
              final artwork = ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: ColoredBox(
                  color: AppColors.secondary,
                  child: SizedBox(
                    height: (constraints.maxHeight * .42)
                        .clamp(65.0, 330.0)
                        .toDouble(),
                    child: const FindJobArches(showSwipeArrow: true),
                  ),
                ),
              );
              final content = SingleChildScrollView(
                physics: needsScroll
                    ? null
                    : const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Создать аккаунт',
                      style: findJobHeadline(context, 40),
                    ),
                    const SizedBox(height: 14),
                    const Text('Вакансии и заказы в одном месте'),
                    const SizedBox(height: 26),
                    needsScroll ? _swipeArea(artwork) : artwork,
                    const SizedBox(height: 20),
                    Semantics(
                      button: true,
                      label: 'Открыть регистрацию',
                      child: TextButton.icon(
                        onPressed: () => _openForm(context, register: true),
                        icon: const Icon(
                          Icons.keyboard_double_arrow_up_rounded,
                        ),
                        label: const Text('Свайпни вверх для регистрации'),
                      ),
                    ),
                    const Divider(),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Уже есть аккаунт?',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonal(
                          onPressed: () => _openForm(context, register: false),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.secondary,
                            foregroundColor: AppColors.primary,
                            minimumSize: const Size(64, 34),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            tapTargetSize: MaterialTapTargetSize.padded,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Войти'),
                        ),
                      ],
                    ),
                  ],
                ),
              );
              return needsScroll ? content : _swipeArea(content);
            },
          ),
        ),
      ),
    ),
  );

  Widget _swipeArea(Widget child) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onVerticalDragUpdate: _updateSwipe,
    onVerticalDragCancel: _cancelSwipe,
    onVerticalDragEnd: _finishSwipe,
    child: child,
  );
}

class _AccountForm extends StatefulWidget {
  const _AccountForm({required this.register, this.onComplete});

  final bool register;
  final ValueChanged<String>? onComplete;

  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm> {
  static const _createdButLoginFailed =
      'Аккаунт создан, но войти не удалось. Попробуйте войти вручную.';
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _emailCodes = <String, RegistrationEmailCode>{};
  bool _hidePassword = true;
  bool _submitting = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<bool> _confirmRegistration(String email, String password) async {
    final remote = AuthRemoteDataSource(sl<ApiClient>());
    Future<RegistrationEmailCode> requestCode() async {
      final code = await remote.requestRegistrationCode(email);
      _emailCodes[email] = code;
      return code;
    }

    final previous = _emailCodes[email];
    final now = DateTime.now();
    final challenge =
        previous != null &&
            (previous.expiresAt.isAfter(now) ||
                previous.resendAfter.isAfter(now))
        ? previous
        : await requestCode();
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return false;
    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ConfirmRegistrationEmailPage(
          email: email,
          initialCode: challenge,
          onResend: requestCode,
          onConfirm: (id, code) => remote.register(
            email: email,
            password: password,
            verificationId: id,
            code: code,
          ),
        ),
      ),
    );
    return confirmed == true;
  }

  Future<void> _submit() async {
    if (_submitting ||
        ModalRoute.of(context)?.isCurrent != true ||
        !_form.currentState!.validate()) {
      return;
    }
    final email = widget.register
        ? _email.text.trim().toLowerCase()
        : _email.text.trim();
    final password = _password.text;
    if (widget.register) FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    var registered = false;
    try {
      if (widget.register) {
        registered = await _confirmRegistration(email, password);
        if (!registered || !mounted) return;
      }
      await sl<AuthRepository>().login(email, password);
      final response = await sl<ApiClient>().dio.get<Map<String, dynamic>>(
        '/auth/me',
        options: Options(extra: {'requiresAuth': true}),
      );
      EnvConfig.currentUserId = response.data!['id'] as int;
      resetLoginRedirect();
      unawaited(sl<PushRegistrationService>().registerAfterLogin());
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (registered) {
        final userId = EnvConfig.currentUserId;
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => ProfileOnboardingPage(userId: userId),
          ),
        );
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      }
      final complete = widget.onComplete;
      if (complete == null) {
        Navigator.of(context).pop(email);
      } else {
        complete(email);
      }
    } on DioException catch (error) {
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      final message = registered
          ? _createdButLoginFailed
          : switch ((widget.register, error.response?.statusCode)) {
              (true, 409) => 'Пользователь с такой почтой уже существует.',
              (true, 429) =>
                'Код недавно отправили. Попробуй запросить его позже.',
              (true, 422) => 'Проверь адрес электронной почты.',
              (true, 503) => 'Не удалось отправить код. Попробуй ещё раз.',
              (false, 401) => 'Неверная почта или пароль.',
              (_, 403) => 'Аккаунт заблокирован.',
              _ =>
                'Не удалось выполнить запрос. Проверьте данные и соединение.',
            };
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
      if (registered) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      final message = registered
          ? _createdButLoginFailed
          : widget.register
          ? 'Не удалось отправить код. Попробуй ещё раз.'
          : 'Не удалось сохранить сессию. Попробуйте ещё раз.';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
      if (registered) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final register = widget.register;
    const registrationFieldPadding = EdgeInsets.symmetric(
      horizontal: 17,
      vertical: 17,
    );
    final form = Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            register ? 'Регистрация' : 'Вход в аккаунт',
            style: register
                ? findJobHeadline(context, 42)
                : Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 27,
                    fontWeight: FontWeight.w600,
                  ),
          ),
          if (register) ...[
            const SizedBox(height: 26),
            Text(
              'Введите почту и придумайте пароль',
              style: registrationDescriptionStyle.copyWith(
                color: AppColors.muted,
              ),
            ),
          ],
          SizedBox(height: register ? 50 : 28),
          _accountField(
            'Электронная почта',
            TextFormField(
              controller: _email,
              style: register ? registrationDescriptionStyle : null,
              readOnly: register && _submitting,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: register ? null : 'Электронная почта',
                contentPadding: register ? registrationFieldPadding : null,
                floatingLabelBehavior: FloatingLabelBehavior.always,
                hintText: 'name@example.com',
              ),
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isEmpty) {
                  return 'Введи электронную почту';
                }
                if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
                  return 'Проверь адрес электронной почты';
                }
                return null;
              },
            ),
          ),
          SizedBox(height: register ? 26 : 18),
          _accountField(
            'Пароль',
            TextFormField(
              controller: _password,
              style: register ? registrationDescriptionStyle : null,
              readOnly: register && _submitting,
              obscureText: _hidePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Введи пароль';
                }
                if (register && value.length < 8) {
                  return 'Минимум 8 символов';
                }
                if (register && utf8.encode(value).length > 72) {
                  return 'Слишком длинный пароль';
                }
                return null;
              },
              decoration: InputDecoration(
                labelText: register ? null : 'Пароль',
                contentPadding: register ? registrationFieldPadding : null,
                floatingLabelBehavior: FloatingLabelBehavior.always,
                hintText: register ? 'Придумай пароль' : 'Введи пароль',
                suffixIconConstraints: register
                    ? const BoxConstraints(minWidth: 64, minHeight: 48)
                    : null,
                suffixIcon: IconButton(
                  color: register ? AppColors.primary : null,
                  tooltip: _hidePassword ? 'Показать пароль' : 'Скрыть пароль',
                  onPressed: () =>
                      setState(() => _hidePassword = !_hidePassword),
                  icon: Icon(
                    _hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: register ? 53 : 24),
          if (register)
            RegistrationActionButton(
              onPressed: _submitting ? null : _submit,
              label: _submitting ? 'Отправляем код...' : 'Получить код',
            )
          else
            FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: Text(_submitting ? 'Входим...' : 'Войти'),
            ),
        ],
      ),
    );
    if (register) return RegistrationFormScaffold(child: form);
    return AuthFormScaffold(
      precedingContent: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 18),
        child: Text.rich(
          const TextSpan(
            text: 'С возвращением',
            children: [
              TextSpan(
                text: '!',
                style: TextStyle(
                  color: Color(0xFF58547B),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
          style: findJobHeadline(context, 38),
        ),
      ),
      child: form,
    );
  }

  Widget _accountField(String label, Widget field) => widget.register
      ? RegistrationField(label: label, labelSpacing: 10, child: field)
      : field;
}
