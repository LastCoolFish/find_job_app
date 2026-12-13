import 'package:flutter/material.dart';
import 'package:find_job_app/core/theme/AppColors.dart';
import 'package:find_job_app/core/widgets/FindJobBrand.dart';
import 'package:find_job_app/features/auth/presentation/widgets/RegistrationFormScaffold.dart';

class OnboardingWelcome extends StatefulWidget {
  const OnboardingWelcome({
    super.key,
    required this.onStart,
    required this.animate,
  });

  final VoidCallback onStart;
  final bool animate;

  @override
  State<OnboardingWelcome> createState() => _OnboardingWelcomeState();
}

class _OnboardingWelcomeState extends State<OnboardingWelcome>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 4430);
  late final _animation = AnimationController(vsync: this, duration: _duration);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.animate || MediaQuery.disableAnimationsOf(context)) {
      _animation.value = 1;
    } else if (_animation.isDismissed) {
      _animation.forward();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  double _ease(double progress) =>
      Curves.easeInOut.transform(progress.clamp(0, 1).toDouble());

  Widget _appear(double opacity, Widget child) => Opacity(
    opacity: opacity,
    child: Transform.translate(
      offset: Offset(0, (1 - opacity) * 10),
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.secondary,
    body: SafeArea(
      minimum: const EdgeInsets.only(top: 64, bottom: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: AnimatedBuilder(
              animation: _animation,
              builder: (context, _) {
                final elapsed = _animation.value * _duration.inMilliseconds;
                final stage = elapsed < 1450
                    ? 0
                    : elapsed < 2950
                    ? 1
                    : 2;
                final textOpacity = switch (stage) {
                  0 => _ease(elapsed / 420) * _ease((1450 - elapsed) / 320),
                  1 =>
                    _ease((elapsed - 1450) / 440) *
                        _ease((2950 - elapsed) / 340),
                  _ => _ease((elapsed - 2950) / 550),
                };

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: FindJobBrandMark(size: 48)),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Semantics(
                            liveRegion: true,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _appear(textOpacity, _headline(context, stage)),
                                if (stage == 2) ...[
                                  const SizedBox(height: 22),
                                  _appear(
                                    _ease((elapsed - 3400) / 600),
                                    Text(
                                      'Задам три вопроса, чтобы подобрать вакансии и заказы под тебя.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 16,
                                        height: 1.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (stage == 2)
                      _appear(
                        _ease((elapsed - 3950) / 480),
                        IgnorePointer(
                          ignoring: !_animation.isCompleted,
                          child: ExcludeFocus(
                            excluding: !_animation.isCompleted,
                            child: ExcludeSemantics(
                              excluding: !_animation.isCompleted,
                              child: RegistrationActionButton(
                                label: 'Начнём',
                                onPressed: widget.onStart,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        height: 57,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var index = 0; index < 3; index++)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: CircleAvatar(
                                  radius: index == stage ? 4 : 3,
                                  backgroundColor: index == stage
                                      ? AppColors.primary
                                      : AppColors.primary.withValues(
                                          alpha: .27,
                                        ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  );

  Widget _headline(BuildContext context, int stage) => switch (stage) {
    0 => Text(
      'Привет!',
      textAlign: TextAlign.center,
      style: findJobHeadline(context, 68),
    ),
    1 => Column(
      children: [
        Text('Это', style: findJobHeadline(context, 30)),
        Text(
          'FindJob',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 65,
            fontWeight: FontWeight.w700,
            height: 1.1,
          ),
        ),
      ],
    ),
    _ => Text(
      'Я твой помощник\nв поиске работы.',
      textAlign: TextAlign.center,
      style: findJobHeadline(context, 34),
    ),
  };
}
