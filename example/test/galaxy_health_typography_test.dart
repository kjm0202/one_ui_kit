import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_settings_health.dart';

Future<void> _launch(WidgetTester tester) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const OneUiApp(home: GalaxyHealthDemo()));
  await tester.pumpAndSettle();
}

TextSpan _span(WidgetTester tester, String label) =>
    tester
            .widget<RichText>(
              find.descendant(
                of: find.text(label),
                matching: find.byType(RichText),
              ),
            )
            .text
        as TextSpan;

void _check(
  WidgetTester tester,
  String label,
  double size,
  FontWeight weight, {
  double? unit,
}) {
  final span = _span(tester, label);
  expect(span.style!.fontSize, size, reason: label);
  expect(span.style!.fontWeight, weight, reason: label);
  if (unit != null) {
    expect(
      (tester.widget<Text>(find.text(label)).textSpan! as TextSpan)
          .children!
          .single
          .style!
          .fontSize,
      unit,
      reason: label,
    );
  }
}

void main() {
  testWidgets('Health uses separate suggestion, tile and score text styles', (
    tester,
  ) async {
    await _launch(tester);
    _check(tester, '식사 후 속이 어땠나요?\n기록으로 돌아보세요', 22, FontWeight.w600);
    for (final title in ['에너지 점수', '일일 활동', '수면']) {
      _check(tester, title, 13, FontWeight.w400);
    }
    await tester.tap(find.text('에너지 점수'));
    await tester.pumpAndSettle();
    _check(tester, '82점', 44, FontWeight.w600);
  });

  testWidgets('Health category headings use 20sp medium and up to two lines', (
    tester,
  ) async {
    await _launch(tester);
    for (final label in const ['활동', '수면', '생체 징후', '마음챙김', '식이 관리']) {
      await tester.tap(
        find.descendant(
          of: find.byType(OneUiIconTabBar),
          matching: find.bySemanticsLabel(label),
        ),
      );
      await tester.pumpAndSettle();
      final heading = find.descendant(
        of: find.byType(OneUiSectionHeader),
        matching: find.byType(RichText),
      );
      final title = tester.widget<RichText>(heading);
      expect(title.maxLines, 2, reason: label);
      expect(title.text.toPlainText(), label);
      expect(title.text.style!.fontSize, 20);
      expect(title.text.style!.fontWeight, FontWeight.w600);
      if (label == '활동') {
        for (final stat in const ['6,420 걸음', '42 분', '171 kcal']) {
          _check(tester, stat, 20, FontWeight.w600, unit: 14);
        }
        final rings = tester.widget<OneUiActivityRings>(
          find.byType(OneUiActivityRings),
        );
        expect(rings.steps, 6420 / 8000);
        expect(rings.activeTime, 42 / 60);
        expect(rings.calories, 171 / 300);
      }
    }
  });

  testWidgets('Challenge, report and workout use their own data styles', (
    tester,
  ) async {
    await _launch(tester);
    for (final (tab, label, size, weight, unit) in const [
      ('투게더', '28,400걸음', 22.0, FontWeight.w600, 12.0),
      ('발견', '4일', 22.0, FontWeight.w600, null),
      ('피트니스', '2.4km', 34.0, FontWeight.w700, 14.0),
    ]) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      if (tab == '발견') {
        _check(tester, '일상을 더 건강하게', 16, FontWeight.w600);
        _check(tester, '활동 분석', 14, FontWeight.w600);
        _check(tester, '주간 활동 리포트', 24, FontWeight.w600);
        _check(tester, '깊은 휴식', 11, FontWeight.w500);
      }
      final action = find.text(switch (tab) {
        '투게더' => '시작',
        '발견' => '주간 활동 리포트',
        _ => '오전 산책',
      });
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      _check(tester, label, size, weight, unit: unit);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Health profile title follows orientation and available width', (
    tester,
  ) async {
    await _launch(tester);
    await tester.tap(
      find.byWidgetPredicate((w) => w is OneUiIconButton && w.tooltip == '프로필'),
    );
    await tester.pumpAndSettle();
    _check(tester, '내 페이지', 20, FontWeight.w600);
    final toolbar = find.byType(OneUiTopAppBar);
    expect(tester.getSize(toolbar).height, 60);
    for (final (width, size, height) in [
      (500.0, 19.0, 56.0),
      (579.0, 19.0, 56.0),
      (580.0, 21.0, 64.0),
    ]) {
      tester.view.physicalSize = Size(width * 3, 1080);
      await tester.pumpAndSettle();
      _check(tester, '내 페이지', size, FontWeight.w600);
      expect(tester.getSize(toolbar).height, height);
      expect(tester.takeException(), isNull);
    }
  });
}
