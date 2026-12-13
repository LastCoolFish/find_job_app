import 'package:flutter/material.dart';
import 'package:find_job_app/core/theme/AppColors.dart';
import 'package:find_job_app/core/widgets/FindJobArches.dart';
import 'package:find_job_app/core/widgets/FindJobBrand.dart';

const registrationDescriptionStyle = TextStyle(
  fontSize: 15,
  height: 22 / 15,
  letterSpacing: 0,
);

class RegistrationFormScaffold extends StatelessWidget {
  const RegistrationFormScaffold({super.key, required this.child});

  static const _contentWidth = 480.0;
  static const _panelRadius = 28.0;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inputTheme = theme.inputDecorationTheme;
    final enabledBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: Color.lerp(AppColors.border, AppColors.primary, .12)!,
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.card,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(
              color: AppColors.secondary,
              child: SafeArea(
                minimum: const EdgeInsets.only(top: 24),
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: _contentWidth),
                    child: SizedBox(
                      height: 130,
                      width: double.infinity,
                      child: Stack(
                        children: [
                          if (ModalRoute.of(context)?.impliesAppBarDismissal ??
                              false)
                            Positioned(
                              top: 24,
                              left: 24,
                              child: SizedBox.square(
                                dimension: 44,
                                child: IconButton.filled(
                                  tooltip: MaterialLocalizations.of(
                                    context,
                                  ).backButtonTooltip,
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppColors.card,
                                    foregroundColor: AppColors.primary,
                                  ),
                                  onPressed: () =>
                                      Navigator.of(context).maybePop(),
                                  icon: const Icon(
                                    Icons.arrow_back_rounded,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          const Positioned(
                            top: 24,
                            right: 27,
                            height: 44,
                            child: Center(child: FindJobBrand(showMark: false)),
                          ),
                          Positioned(
                            top: 86,
                            right: 46,
                            width: 64,
                            height: 53,
                            child: ExcludeSemantics(
                              child: FindJobArches(
                                showDots: false,
                                archCount: 3,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: _panelRadius,
                  child: ColoredBox(color: AppColors.secondary),
                ),
                Material(
                  color: AppColors.card,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(_panelRadius),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: _contentWidth,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 11),
                            Center(
                              child: Container(
                                width: 36,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: Color.lerp(
                                    AppColors.secondary,
                                    AppColors.primary,
                                    .2,
                                  ),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                24,
                                36,
                                24,
                                34,
                              ),
                              child: Theme(
                                data: theme.copyWith(
                                  inputDecorationTheme: inputTheme.copyWith(
                                    enabledBorder: enabledBorder,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 17,
                                      vertical: 16,
                                    ),
                                    hintStyle: TextStyle(
                                      color: AppColors.muted,
                                    ),
                                    errorStyle: const TextStyle(
                                      fontSize: 14,
                                      height: 20 / 14,
                                    ),
                                    errorMaxLines: 3,
                                  ),
                                ),
                                child: child,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class RegistrationField extends StatelessWidget {
  const RegistrationField({
    super.key,
    required this.label,
    required this.child,
    this.labelSpacing = 8,
    this.errorText,
  });

  final String label;
  final Widget child;
  final double labelSpacing;
  final String? errorText;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(
        child: Text(
          label,
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 20 / 14,
            letterSpacing: 0,
          ),
        ),
      ),
      SizedBox(height: labelSpacing),
      Semantics(label: label, child: child),
      if (errorText case final error?) ...[
        const SizedBox(height: 4),
        Semantics(
          liveRegion: true,
          child: Text(
            error,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 14,
              height: 20 / 14,
              letterSpacing: 0,
            ),
          ),
        ),
      ],
    ],
  );
}

class RegistrationActionButton extends StatelessWidget {
  const RegistrationActionButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(57),
      padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 12),
      disabledBackgroundColor: Color.lerp(
        AppColors.card,
        AppColors.primary,
        .44,
      ),
      disabledForegroundColor: AppColors.onPrimary,
      textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 22 / 16,
        letterSpacing: 0,
      ),
    ),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 8),
        const Icon(Icons.arrow_forward_rounded, size: 22),
      ],
    ),
  );
}
