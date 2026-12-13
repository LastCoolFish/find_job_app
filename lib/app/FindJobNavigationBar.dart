import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:find_job_app/core/theme/AppColors.dart';
import 'package:material_symbols_icons/symbols.dart';

class FindJobNavigationBar extends StatelessWidget {
  const FindJobNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onAssistantPressed,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onAssistantPressed;

  static const _destinations = [
    (label: 'Главная', icon: Symbols.home),
    (label: 'Вакансии', icon: Symbols.work),
    (label: 'Заказы', icon: Symbols.assignment),
    (label: 'Профиль', icon: Symbols.person),
  ];
  static const _barTop = 17.0;
  static const _assistantDrop = 5.0;
  static const _assistantSlot = 74.0;
  static const _comfortableTabWidth = 56.0;
  static const _assistantLabel = 'ИИ-помощник';

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    final sideInset = math.max(insets.left, insets.right);
    return CustomPaint(
      painter: _NavigationSurface(
        background: AppColors.card,
        border: Color.lerp(AppColors.border, AppColors.primary, .12)!,
      ),
      child: SafeArea(
        top: false,
        left: false,
        right: false,
        minimum: const EdgeInsets.only(bottom: 4),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: sideInset),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 490),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Keep the four destinations equal and give the labels room
                  // by reducing the outside padding on narrow windows.
                  final sidePadding =
                      ((constraints.maxWidth -
                                  _assistantSlot -
                                  _destinations.length * _comfortableTabWidth) /
                              2)
                          .clamp(0.0, 14.0)
                          .toDouble();
                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: sidePadding),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _tab(context, 0),
                        _tab(context, 1),
                        SizedBox(
                          width: _assistantSlot,
                          child: Center(
                            heightFactor: 1,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                top: _assistantDrop,
                              ),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AppColors.tertiary,
                                  shape: BoxShape.circle,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: IconButton.filled(
                                    tooltip: _assistantLabel,
                                    onPressed: onAssistantPressed,
                                    style: IconButton.styleFrom(
                                      fixedSize: const Size.square(56),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      padding: EdgeInsets.zero,
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: AppColors.onPrimary,
                                    ),
                                    icon: const Icon(
                                      Symbols.auto_awesome,
                                      size: 25,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        _tab(context, 2),
                        _tab(context, 3),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(BuildContext context, int index) {
    final destination = _destinations[index];
    final selected = selectedIndex == index;
    void select() => onDestinationSelected(index);

    final labelStyle = Theme.of(context).textTheme.labelMedium!.copyWith(
      fontSize: 11.5,
      height: 16 / 11.5,
      letterSpacing: 0,
      color: selected ? AppColors.ink : AppColors.muted,
      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
    );
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(top: _barTop),
        child: Semantics(
          button: true,
          selected: selected,
          label: destination.label,
          onTap: select,
          child: ExcludeSemantics(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: select,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.only(top: 20, bottom: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        destination.icon,
                        size: 22,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 7),
                      Text(
                        destination.label,
                        style: labelStyle,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Align(
                        child: Container(
                          width: 18,
                          height: 2,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(1),
                            color: selected
                                ? AppColors.primary
                                : Colors.transparent,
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
      ),
    );
  }
}

class _NavigationSurface extends CustomPainter {
  const _NavigationSurface({required this.background, required this.border});

  final Color background;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    const top = FindJobNavigationBar._barTop;
    const drop = FindJobNavigationBar._assistantDrop;
    const shoulder = top + 6 + drop / 2;
    const side = top + 24 + drop;
    const bottom = top + 53 + drop;
    final center = size.width / 2;
    final rim = Path()
      ..moveTo(0, top)
      ..lineTo(center - 54, top)
      ..cubicTo(center - 43, top, center - 39, shoulder, center - 34, side)
      ..cubicTo(center - 28, bottom - 10, center - 17, bottom, center, bottom)
      ..cubicTo(
        center + 17,
        bottom,
        center + 28,
        bottom - 10,
        center + 34,
        side,
      )
      ..cubicTo(center + 39, shoulder, center + 43, top, center + 54, top)
      ..lineTo(size.width, top);
    final surface = Path.from(rim)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(surface, Paint()..color = background);
    canvas.drawPath(
      rim,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_NavigationSurface oldDelegate) =>
      background != oldDelegate.background || border != oldDelegate.border;
}
