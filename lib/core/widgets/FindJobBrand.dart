import 'package:flutter/material.dart';
import 'package:find_job_app/core/theme/AppColors.dart';

class FindJobBrand extends StatelessWidget {
  const FindJobBrand({super.key, this.showMark = true});

  final bool showMark;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (showMark) ...[const FindJobBrandMark(), const SizedBox(width: 9)],
      Text(
        'FindJob',
        style: TextStyle(
          color: AppColors.primary,
          fontSize: showMark ? 22 : 19,
          fontWeight: FontWeight.w700,
          letterSpacing: showMark ? null : 0,
        ),
      ),
    ],
  );
}

class FindJobBrandMark extends StatelessWidget {
  const FindJobBrandMark({super.key, this.size = 34});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: const CustomPaint(painter: _FindJobMarkPainter()),
  );
}

class _FindJobMarkPainter extends CustomPainter {
  const _FindJobMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 80, size.height / 80);
    final paint = Paint()..color = AppColors.primary;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 80, 80),
        const Radius.circular(18),
      ),
      paint,
    );

    final arches = Path()
      ..moveTo(16, 63)
      ..lineTo(16, 38)
      ..arcToPoint(const Offset(64, 38), radius: const Radius.circular(24))
      ..lineTo(64, 63)
      ..moveTo(28, 63)
      ..lineTo(28, 49)
      ..arcToPoint(const Offset(52, 49), radius: const Radius.circular(12))
      ..lineTo(52, 63);
    canvas.drawPath(
      arches,
      paint
        ..color = AppColors.tertiary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5,
    );
    canvas.drawCircle(
      const Offset(49, 29),
      4,
      paint
        ..color = AppColors.secondary
        ..style = PaintingStyle.fill,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FindJobMarkPainter oldDelegate) => false;
}

TextStyle findJobHeadline(BuildContext context, double size) =>
    Theme.of(context).textTheme.headlineMedium!.copyWith(
      fontFamily: 'Lora',
      fontFamilyFallback: const ['serif'],
      fontSize: size,
      fontWeight: FontWeight.w400,
      letterSpacing: -0.55,
      height: 1.15,
      color: AppColors.ink,
    );
