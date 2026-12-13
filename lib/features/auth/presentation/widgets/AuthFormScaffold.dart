import 'package:flutter/material.dart';
import 'package:find_job_app/core/theme/AppColors.dart';
import 'package:find_job_app/core/widgets/FindJobArches.dart';

class AuthFormScaffold extends StatelessWidget {
  const AuthFormScaffold({
    super.key,
    this.precedingContent,
    required this.child,
  });

  final Widget? precedingContent;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.secondary,
    appBar: AppBar(backgroundColor: AppColors.secondary),
    body: SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.only(top: 12),
            children: [
              ?precedingContent,
              const Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: 90,
                  height: 44,
                  child: FindJobArches(showDots: false),
                ),
              ),
              Material(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(28),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 25, 24, 34),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
