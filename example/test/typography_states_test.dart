import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_controls_page.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_display.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_settings_health.dart';
import 'package:one_ui_kit_example/pages/icons_browser_page.dart';

Future<void> _launch(WidgetTester tester, Widget home) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(OneUiApp(home: home));
  await tester.pumpAndSettle();
}

void _type(WidgetTester tester, Finder label, double size, FontWeight weight) {
  final rich = tester.widget<RichText>(
    find.descendant(of: label, matching: find.byType(RichText)),
  );
  expect(rich.text.style?.fontSize, size, reason: label.toString());
  expect(rich.text.style?.fontWeight, weight, reason: label.toString());
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Finder _icon(String tooltip) =>
    find.byWidgetPredicate((w) => w is OneUiIconButton && w.tooltip == tooltip);

void main() {
  testWidgets('Profile menu and city suggestions retain distinct text roles', (
    tester,
  ) async {
    await _launch(tester, const GalaxyControlsPage());
    _type(tester, find.text('프로필 유형'), 15, FontWeight.w600);
    await _tap(tester, find.text('개인'));
    _type(tester, find.text('업무'), 16, FontWeight.w400);
    await _tap(tester, find.text('업무'));
    _type(tester, find.text('업무'), 17, FontWeight.w400);

    final city = find.descendant(
      of: find.byType(OneUiAutocomplete<String>),
      matching: find.byType(EditableText),
    );
    await tester.enterText(city, '서');
    await tester.pumpAndSettle();
    _type(tester, find.text('서울'), 14, FontWeight.w400);
    await _tap(tester, find.text('서울'));
    expect(tester.widget<EditableText>(city).controller.text, '서울');
    await _tap(tester, find.text('프로필 정보'));
    final summary = find.byType(OneUiExpansionTile);
    for (final value in ['업무', '서울']) {
      _type(
        tester,
        find.descendant(of: summary, matching: find.text(value)),
        12,
        FontWeight.w400,
      );
    }
  });

  testWidgets('Drawer opens ranges and pull to refresh adds a timestamp', (
    tester,
  ) async {
    await _launch(tester, const GalaxyControlsPage());
    await _tap(tester, _icon('메뉴 열기'));
    Finder drawerText(String text) => find.descendant(
      of: find.byType(OneUiNavigationDrawer),
      matching: find.text(text),
    );
    _type(tester, drawerText('편집 도구'), 24, FontWeight.w600);
    _type(tester, drawerText('알림 및 범위'), 17, FontWeight.w400);
    await _tap(tester, drawerText('알림 및 범위'));
    for (final label in ['허용 범위', '클립 구간']) {
      _type(tester, find.text(label), 17, FontWeight.w400);
    }
    for (final value in ['20–80%', '2–8초']) {
      _type(tester, find.text(value), 12, FontWeight.w400);
    }
    final sliders = find.byType(OneUiRangeSlider);
    for (final (slider, value) in [
      (sliders.first, '0–80%'),
      (sliders.last, '0–8초'),
    ]) {
      final bounds = tester.getRect(slider);
      await tester.dragFrom(
        bounds.centerLeft + Offset(bounds.width * .22, 0),
        Offset(-bounds.width * .22, 0),
      );
      await tester.pumpAndSettle();
      _type(tester, find.text(value), 12, FontWeight.w400);
    }
    final update = find.textContaining(
      RegExp(r'^업데이트 ([01]\d|2[0-3]):[0-5]\d$'),
    );
    expect(update, findsNothing);
    await tester.drag(find.text('알림 항목'), const Offset(0, 180));
    await tester.pumpAndSettle();
    _type(tester, update, 12, FontWeight.w400);
  });

  testWidgets('Empty icon search shows a count and body message', (
    tester,
  ) async {
    await _launch(tester, const IconsBrowserPage());
    await tester.enterText(find.byType(EditableText), 'not-a-real-icon');
    await tester.pumpAndSettle();
    _type(
      tester,
      find.text('0 of ${OneUiIcons.all.length} icons'),
      13,
      FontWeight.w600,
    );
    _type(tester, find.text('No matching icons'), 14, FontWeight.w400);
  });

  testWidgets('Health profile shows the daily step goal', (tester) async {
    await _launch(tester, const GalaxyHealthDemo());
    await _tap(tester, _icon('프로필'));
    _type(tester, find.text('8,000걸음'), 17, FontWeight.w600);
    _type(tester, find.text('하루 목표'), 12, FontWeight.w400);
  });

  testWidgets('Pulling Display down reveals the expanded title', (
    tester,
  ) async {
    await _launch(tester, GalaxyDisplayDemo(settings: GalaxyDisplaySettings()));
    final card = find.byType(OneUiCardGroup).first;
    final compactTop = tester.getTopLeft(card).dy;
    await tester.timedDrag(
      find.byType(CustomScrollView),
      const Offset(0, 130),
      const Duration(milliseconds: 650),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(card).dy, greaterThan(compactTop + 150));
    final heading = find.descendant(
      of: find.byType(OneUiEnlargedHeader),
      matching: find.text('디스플레이'),
    );
    _type(tester, heading, 34, FontWeight.w600);
  });
}
