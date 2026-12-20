import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_connections_page.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_modes.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_settings_health.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_sound.dart';

Future<void> _launch(WidgetTester tester, Widget home) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    OneUiApp(
      home: home,
      theme: OneUiThemeData.light(fontFamily: 'Custom'),
    ),
  );
  await tester.pumpAndSettle();
}

void _type(WidgetTester tester, String label, double size, FontWeight weight) {
  final rich = tester.widget<RichText>(
    find
        .descendant(of: find.text(label).first, matching: find.byType(RichText))
        .first,
  );
  expect(rich.text.style?.fontSize, size, reason: label);
  expect(rich.text.style?.fontWeight, weight, reason: label);
  expect(rich.text.style?.fontFamily, 'Custom', reason: label);
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label).first);
  await tester.tap(find.text(label).first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Settings profile, search input and empty result', (
    tester,
  ) async {
    await _launch(tester, const GalaxySettingsDemo());
    _type(tester, '갤럭시 사용자', 17, FontWeight.w600);
    _type(tester, '삼성 계정', 12, FontWeight.w400);
    _type(tester, '연결', 17, FontWeight.w400);
    final input = find.byType(EditableText);
    expect(tester.widget<EditableText>(input).style.fontSize, 17);
    expect(
      tester.widget<EditableText>(input).style.fontWeight,
      FontWeight.w600,
    );
    await tester.enterText(input, '없는 항목');
    await tester.pumpAndSettle();
    _type(tester, '검색 결과가 없어요.', 17, FontWeight.w400);
  });

  testWidgets('Connections uses smaller summaries and semibold footer links', (
    tester,
  ) async {
    await _launch(tester, const GalaxyConnectionsPage());
    _type(tester, 'Wi-Fi', 17, FontWeight.w400);
    _type(tester, 'Galaxy Wi-Fi', 12, FontWeight.w400);
    await tester.scrollUntilVisible(find.text('퀵 셰어'), 200);
    _type(tester, '다른 기능을 찾고 있나요?', 15, FontWeight.w600);
    _type(tester, '퀵 셰어', 14, FontWeight.w600);
  });

  testWidgets('Sound modes use a smaller label than volume controls', (
    tester,
  ) async {
    await _launch(tester, GalaxySoundDemo(settings: GalaxySoundSettings()));
    _type(tester, '소리', 15, FontWeight.w400);
    for (final name in ['진동', '무음']) {
      _type(tester, name, 15, FontWeight.w400);
    }
    await _tap(tester, '음량');
    _type(tester, '미디어', 17, FontWeight.w400);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await _tap(tester, '진동 세기');
    _type(tester, '전화', 17, FontWeight.w400);
  });

  testWidgets(
    'Modes, saved routines and recommendations keep their own card sizes',
    (tester) async {
      await _launch(tester, const GalaxyModesDemo());
      _type(tester, '수면', 19, FontWeight.w600);
      _type(tester, '설정 안 됨', 13, FontWeight.w400);
      await _tap(tester, '수면');
      await _tap(tester, '켜기');
      _type(tester, '켜짐', 10, FontWeight.w600);
      await _tap(tester, '루틴');
      _type(tester, '잠들기 전', 13, FontWeight.w600);
      await _tap(tester, '추천');
      _type(tester, '출근', 20, FontWeight.w600);
      _type(tester, '평일 오전 8시', 13, FontWeight.w400);
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is OneUiIconButton && w.tooltip == '모드 및 루틴 검색',
        ),
      );
      await tester.pumpAndSettle();
      final input = find.byType(EditableText);
      expect(tester.widget<EditableText>(input).style.fontSize, 17);
      await tester.enterText(input, '출');
      await tester.pumpAndSettle();
      _type(tester, '출근', 17, FontWeight.w600);
      _type(tester, '루틴', 12, FontWeight.w400);
      await tester.enterText(input, '없는 루틴');
      await tester.pumpAndSettle();
      _type(tester, '검색 결과가 없어요.', 17, FontWeight.w400);
    },
  );
}
