import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_communication.dart';

void _expectType(
  WidgetTester tester,
  String text,
  double size,
  FontWeight weight,
) {
  final rich = tester.widget<RichText>(
    find
        .descendant(of: find.text(text).first, matching: find.byType(RichText))
        .first,
  );
  expect(rich.text.style?.fontSize, size, reason: text);
  expect(rich.text.style?.fontWeight, weight, reason: text);
}

Future<void> _launch(WidgetTester tester) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    OneUiApp(
      theme: OneUiThemeData.light(fontFamily: 'Demo'),
      home: const GalaxyPhoneDemo(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Dial pad uses the sw360 digit size and independent symbol size',
    (tester) async {
      await _launch(tester);
      await tester.tap(find.text('4'));
      await tester.pumpAndSettle();
      final number = tester.widget<Text>(
        find.byKey(const ValueKey('galaxy-dial-number')),
      );
      expect(number.style?.fontFamily, 'Demo');
      expect(number.style?.fontSize, 43);
      _expectType(tester, '2', 35, FontWeight.w400);
      _expectType(tester, 'ㄱㅋ', 12, FontWeight.w400);
      _expectType(tester, 'GHI', 12, FontWeight.w400);
      _expectType(tester, '+', 12, FontWeight.w400);
      tester.view.physicalSize = const Size(1050, 2340);
      await tester.pumpAndSettle();
      _expectType(tester, '2', 33, FontWeight.w400);
      _expectType(tester, '*', 35, FontWeight.w400);
      _expectType(tester, '#', 35, FontWeight.w400);
      tester.view.physicalSize = const Size(2340, 1080);
      await tester.pumpAndSettle();
      _expectType(tester, '2', 30, FontWeight.w400);
      _expectType(tester, 'ㄱㅋ', 12, FontWeight.w400);
      _expectType(tester, 'GHI', 8, FontWeight.w400);
    },
  );

  testWidgets('Recent calls and expanded rows retain separate text roles', (
    tester,
  ) async {
    await _launch(tester);
    await tester.tap(find.text('최근기록'));
    await tester.pumpAndSettle();
    _expectType(tester, '오늘', 13, FontWeight.w600);
    expect(tester.getTopLeft(find.text('가람').first).dx, 60);
    expect(tester.getTopRight(find.text('오전 10:42').first).dx, 332);
    _expectType(tester, '가람', 17, FontWeight.w400);
    _expectType(tester, '오전 10:42', 13, FontWeight.w400);
    await tester.tap(find.text('가람').first);
    await tester.pumpAndSettle();
    _expectType(tester, '휴대전화  010-••••-0101', 13, FontWeight.w600);
    _expectType(tester, '발신 · 오전 10:42', 13, FontWeight.w400);
  });

  testWidgets('Phone contacts distinguish the profile header and row', (
    tester,
  ) async {
    await _launch(tester);
    await tester.tap(find.text('연락처'));
    await tester.pumpAndSettle();
    final profiles = find.text('내 프로필');
    expect(profiles, findsNWidgets(2));
    _expectType(tester, '내 프로필', 13, FontWeight.w600);
    expect(tester.getTopLeft(profiles.first).dx, 28);
    expect(tester.getTopLeft(profiles.last).dx, 78);
    expect(tester.getTopLeft(find.text('그룹')).dx, 78);
    final row = tester.widget<RichText>(
      find.descendant(of: profiles.last, matching: find.byType(RichText)),
    );
    expect(row.text.style?.fontSize, 17);
    expect(row.text.style?.fontWeight, FontWeight.w400);
  });

  testWidgets('Speed dial rows keep the menu and index sizes separate', (
    tester,
  ) async {
    await _launch(tester);
    await tester.tap(
      find
          .byWidgetPredicate(
            (widget) => widget is OneUiIconButton && widget.tooltip == '더보기',
          )
          .first,
    );
    await tester.pumpAndSettle();
    _expectType(tester, '단축번호', 16, FontWeight.w400);
    await tester.tap(find.text('단축번호'));
    await tester.pumpAndSettle();
    final one = find.descendant(
      of: find.byType(OneUiSelectionDialog<int>),
      matching: find.text('1'),
    );
    expect(tester.widget<Text>(one).style?.fontSize, 17);
    _expectType(tester, '지정 안 함', 17, FontWeight.w400);
  });
}
