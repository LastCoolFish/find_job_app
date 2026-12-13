import 'package:find_job_app/app/FindJobNavigationBar.dart';
import 'package:find_job_app/core/theme/AppTheme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final font = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
    await font.load();
  });

  testWidgets('menu keeps four equal touch areas when selecting narrow tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(bottom: 24);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);

    var selected = 0;
    var assistantTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            bottomNavigationBar: FindJobNavigationBar(
              selectedIndex: selected,
              onDestinationSelected: (index) =>
                  setState(() => selected = index),
              onAssistantPressed: () => assistantTaps++,
            ),
          ),
        ),
      ),
    );

    const labels = ['Главная', 'Вакансии', 'Заказы', 'Профиль'];
    final titleFinders = labels.map(find.text).toList();
    final tabs = titleFinders
        .map(
          (label) => find.ancestor(of: label, matching: find.byType(InkWell)),
        )
        .toList();
    final initialRects = tabs.map(tester.getRect).toList();
    final bar = find.byType(FindJobNavigationBar);
    final initialBar = tester.getRect(bar);
    final assistant = find.byTooltip('ИИ-помощник');
    final initialAssistant = tester.getRect(assistant);
    expect(initialBar.height, lessThan(125));
    expect(initialAssistant.center.dx, 160);
    expect(initialAssistant.center.dy - initialBar.top, 37);
    expect(initialRects.every((rect) => rect.width >= 48), isTrue);
    expect(initialRects.map((rect) => rect.width).toSet(), hasLength(1));
    expect(initialRects[1].right, lessThan(initialAssistant.left));
    expect(initialAssistant.right, lessThan(initialRects[2].left));
    expect(initialRects.last.bottom, lessThanOrEqualTo(640 - 24));

    for (final (index, tab) in tabs.indexed) {
      await tester.tap(tab);
      await tester.pumpAndSettle();
      expect(selected, index);
      expect(tester.getRect(bar), initialBar);
      expect(tabs.map(tester.getRect), orderedEquals(initialRects));
      expect(tester.getRect(assistant), initialAssistant);
      for (final title in titleFinders) {
        expect(
          tester.renderObject<RenderParagraph>(title).didExceedMaxLines,
          isFalse,
        );
      }
    }

    expect(find.text('ИИ'), findsNothing);
    await tester.tap(assistant);
    expect(assistantTaps, 1);
    expect(selected, 3);
    expect(tester.takeException(), isNull);
  });
}
