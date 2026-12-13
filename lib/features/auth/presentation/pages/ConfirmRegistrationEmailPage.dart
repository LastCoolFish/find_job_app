import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:find_job_app/core/theme/AppColors.dart';
import 'package:find_job_app/core/widgets/FindJobBrand.dart';
import 'package:find_job_app/features/auth/data/datasources/AuthRemoteDataSource.dart';
import 'package:find_job_app/features/auth/presentation/widgets/RegistrationFormScaffold.dart';

class ConfirmRegistrationEmailPage extends StatefulWidget {
  const ConfirmRegistrationEmailPage({
    super.key,
    required this.email,
    required this.initialCode,
    required this.onResend,
    required this.onConfirm,
  });

  final String email;
  final RegistrationEmailCode initialCode;
  final Future<RegistrationEmailCode> Function() onResend;
  final Future<void> Function(String verificationId, String code) onConfirm;

  @override
  State<ConfirmRegistrationEmailPage> createState() =>
      _ConfirmRegistrationEmailPageState();
}

class _ConfirmRegistrationEmailPageState
    extends State<ConfirmRegistrationEmailPage> {
  static const _expiredMessage = 'Срок действия кода истёк. Запроси новый код.';
  static final _localEmailSeparators = RegExp(r'[.+_-]');
  final _codeInput = TextEditingController();
  late RegistrationEmailCode _challenge = widget.initialCode;
  late DateTime _resendAt = _challenge.resendAfter;
  DateTime? _verificationBlockedUntil;
  Timer? _timer;
  bool _confirming = false;
  bool _sending = false;
  bool _expiredOnServer = false;
  bool _codeRejected = false;
  String? _codeError;
  String? _resendFeedback;
  bool _resendFailed = false;

  bool get _busy => _confirming || _sending;
  bool get _expired =>
      _expiredOnServer || !_challenge.expiresAt.isAfter(DateTime.now());
  bool get _verificationBlocked =>
      _verificationBlockedUntil?.isAfter(DateTime.now()) ?? false;
  bool get _canConfirm =>
      !_busy &&
      !_expired &&
      !_verificationBlocked &&
      !_codeRejected &&
      _codeInput.text.length == 6;
  bool get _canResend => !_busy && !_resendAt.isAfter(DateTime.now());

  @override
  void initState() {
    super.initState();
    _updateTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeInput.dispose();
    super.dispose();
  }

  void _updateTimer() {
    _timer?.cancel();
    if (_expired &&
        !_resendAt.isAfter(DateTime.now()) &&
        !_verificationBlocked) {
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {});
      if (_expired &&
          !_resendAt.isAfter(DateTime.now()) &&
          !_verificationBlocked) {
        timer.cancel();
      }
    });
  }

  void _extendResendWait(DateTime? until) {
    if (until != null && until.isAfter(_resendAt)) _resendAt = until;
  }

  Future<void> _resend() async {
    if (!_canResend) return;
    setState(() {
      _sending = true;
      _resendFeedback = null;
    });
    try {
      final challenge = await widget.onResend();
      if (!mounted) return;
      setState(() {
        _challenge = challenge;
        _resendAt = challenge.resendAfter;
        _verificationBlockedUntil = null;
        _expiredOnServer = false;
        _codeRejected = false;
        _codeInput.clear();
        _codeError = null;
        _resendFailed = false;
        _resendFeedback = 'Код отправили повторно.';
      });
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _extendResendWait(AuthRemoteDataSource.retryAfter(error));
        _resendFailed = true;
        _resendFeedback = switch (error.response?.statusCode) {
          409 => 'Пользователь с такой почтой уже существует.',
          429 => 'Слишком много запросов. Попробуй чуть позже.',
          _ => 'Не удалось отправить код. Попробуй ещё раз.',
        };
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _resendFailed = true;
        _resendFeedback = 'Не удалось отправить код. Попробуй ещё раз.';
      });
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _updateTimer();
      }
    }
  }

  Future<void> _confirm() async {
    if (!_canConfirm) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _confirming = true;
      _codeError = null;
    });
    try {
      await widget.onConfirm(_challenge.id, _codeInput.text);
      if (mounted) Navigator.of(context).pop(true);
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        final status = error.response?.statusCode;
        if (status == 429) {
          _verificationBlockedUntil = AuthRemoteDataSource.retryAfter(error);
          _extendResendWait(_verificationBlockedUntil);
        }
        final response = error.response?.data;
        _codeRejected = status == 400;
        _expiredOnServer =
            _codeRejected &&
            response is Map &&
            response['detail'] == 'Email code expired';
        _codeError = switch (status) {
          400 =>
            'Код неверный или уже истёк. Попробуй ещё раз или запроси новый.',
          403 => 'Аккаунт заблокирован.',
          409 => 'Пользователь с такой почтой уже существует.',
          422 => 'Проверь почту, пароль и код.',
          429 => 'Слишком много попыток. Попробуй чуть позже.',
          _ => 'Не удалось подтвердить почту. Попробуй ещё раз.',
        };
      });
      _updateTimer();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _codeError = 'Не удалось подтвердить почту. Попробуй ещё раз.';
      });
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  String get _resendLabel {
    if (_sending) return 'Отправляем код...';
    final milliseconds = _resendAt.difference(DateTime.now()).inMilliseconds;
    if (milliseconds <= 0) return 'Отправить код снова';
    final seconds = (milliseconds + 999) ~/ 1000;
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return 'Отправить снова через ${seconds ~/ 60}:$remainder';
  }

  Widget _buildEmailAddress() {
    final email = widget.email;
    final separator = email.lastIndexOf('@');
    final localPart = separator < 0 ? email : email.substring(0, separator);
    final style = registrationDescriptionStyle.copyWith(
      fontWeight: FontWeight.w600,
    );

    // Keep the domain together when it fits on its own line. Mark extra break
    // points inside either part for addresses that need more than two lines.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Semantics(
        label: email,
        excludeSemantics: true,
        child: Wrap(
          children: [
            if (localPart.isNotEmpty)
              Text(
                localPart.replaceAllMapped(
                  _localEmailSeparators,
                  (match) => '${match[0]}\u200B',
                ),
                style: style,
              ),
            if (separator >= 0)
              Text(
                email.substring(separator).replaceAll('.', '\u200B.'),
                style: style,
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final errorText = _expired ? _expiredMessage : _codeError;
    final errorBorder = errorText == null
        ? null
        : OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Theme.of(context).colorScheme.error),
          );
    return PopScope(
      canPop: !_busy,
      child: RegistrationFormScaffold(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Подтверждение', style: findJobHeadline(context, 39)),
            const SizedBox(height: 8),
            Text(
              'Введите 6-значный код из письма на',
              style: registrationDescriptionStyle.copyWith(
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 8),
            _buildEmailAddress(),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                style: _textButtonStyle(context),
                child: const Text('Изменить почту'),
              ),
            ),
            const SizedBox(height: 16),
            RegistrationField(
              label: 'Код из письма',
              errorText: errorText,
              child: TextField(
                controller: _codeInput,
                enabled: !_busy,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 3,
                  height: 24 / 18,
                ),
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                decoration: InputDecoration(
                  hintText: '000000',
                  enabledBorder: errorBorder,
                  focusedBorder: errorBorder,
                ),
                onChanged: (_) => setState(() {
                  _codeRejected = false;
                  _codeError = null;
                }),
                onSubmitted: (_) => _confirm(),
              ),
            ),
            const SizedBox(height: 24),
            RegistrationActionButton(
              onPressed: _canConfirm ? _confirm : null,
              label: _confirming ? 'Проверяем код...' : 'Подтвердить почту',
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: _canResend ? _resend : null,
              style: _textButtonStyle(context),
              child: Text(_resendLabel),
            ),
            const SizedBox(height: 4),
            Semantics(
              liveRegion: _resendFeedback != null,
              child: Text(
                _resendFeedback ?? 'Не пришло письмо? Проверь папку «Спам».',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 13,
                  height: 19 / 13,
                  letterSpacing: 0,
                  color: _resendFailed
                      ? Theme.of(context).colorScheme.error
                      : AppColors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  ButtonStyle _textButtonStyle(BuildContext context) => TextButton.styleFrom(
    minimumSize: const Size(0, 44),
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    disabledForegroundColor: Color.lerp(AppColors.card, AppColors.primary, .57),
    textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
    ),
  );
}
