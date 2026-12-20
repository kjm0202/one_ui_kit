import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_modes.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_settings_health.dart';

Finder _card(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(OneUiCard));
Finder _icon(String tooltip) =>
    find.byWidgetPredicate((w) => w is OneUiIconButton && w.tooltip == tooltip);
Finder _tab(String name) => find.byWidgetPredicate(
  (w) => w is OneUiTappable && w.semanticsLabel == name,
);

Future<void> _launch(
  WidgetTester tester, {
  OneUiThemeMode mode = OneUiThemeMode.light,
  Widget home = const GalaxyModesDemo(),
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.padding = const FakeViewPadding(top: 103);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetPadding);
  await tester.pumpWidget(OneUiApp(themeMode: mode, home: home));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder.hitTestable());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Settings opens Modes and returns to the same search results', (
    tester,
  ) async {
    await _launch(tester, home: const GalaxySettingsDemo());
    await tester.enterText(find.byType(EditableText), '모드 및 루틴');
    await tester.pumpAndSettle();
    await _tap(tester, find.widgetWithText(OneUiListTile, '모드 및 루틴'));
    expect(_card('수면'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(OneUiListTile, '모드 및 루틴'), findsOneWidget);
    expect(_card('수면'), findsNothing);
  });

  for (final mode in [OneUiThemeMode.light, OneUiThemeMode.dark]) {
    testWidgets(
      'Modes matches the compact S25 rows and tabs and expands the header in ${mode.name}',
      (tester) async {
        await _launch(tester, mode: mode);
        final first = tester.getRect(_card('수면'));
        expect(first.left, 10);
        expect(first.top, closeTo(467 / 3, .1));
        expect(first.size, const Size(340, 72));
        expect(tester.getRect(find.text('수면')).left - first.left, 80);
        expect(
          tester.widget<OneUiCard>(_card('수면')).padding,
          const EdgeInsetsDirectional.fromSTEB(20, 0, 16, 0),
        );
        for (final (i, name) in ['영화관', '운전', '운동'].indexed) {
          expect(
            tester.getTopLeft(_card(name)).dy,
            closeTo(first.top + (i + 1) * 84, .01),
          );
        }
        final frame = find.ancestor(
          of: _tab('모드'),
          matching: find.byType(OneUiBlurSurface),
        );
        expect(tester.getRect(frame), const Rect.fromLTWH(64, 716, 232, 56));
        expect(tester.getSize(_icon('모드 및 루틴 검색')), const Size.square(40));
        expect(
          tester.getCenter(_icon('모드 및 루틴 검색')).dy + 30,
          closeTo(295 / 3, .01),
        );
        expect(tester.getSize(_icon('더보기')), const Size.square(40));
        final view = find.byType(CustomScrollView);
        await tester.drag(view, const Offset(0, 240));
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(_card('수면')).dy, greaterThan(first.top + 175));
        await tester.drag(view, const Offset(0, -130));
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(_card('수면')).dy, closeTo(first.top, .1));
        expect(tester.getRect(frame).top, 716);
      },
    );
  }

  testWidgets('A single preview mode stays active until switched off', (
    tester,
  ) async {
    await _launch(tester);
    await _tap(tester, _card('수면'));
    await _tap(tester, find.text('켜기'));
    Finder status(String title, String status) =>
        find.descendant(of: _card(title), matching: find.text(status));
    expect(status('수면', '켜짐'), findsOneWidget);
    await _tap(tester, _card('운전'));
    await _tap(tester, find.text('취소'));
    expect(status('수면', '켜짐'), findsOneWidget);
    await _tap(tester, _card('운전'));
    await _tap(tester, find.text('켜기'));
    expect(status('운전', '켜짐'), findsOneWidget);
    expect(status('수면', '켜짐'), findsNothing);
    await _tap(tester, _card('운전'));
    await _tap(tester, find.text('끄기'));
    expect(find.text('켜짐'), findsNothing);
  });

  testWidgets('A recommended routine can be saved, found, and paused', (
    tester,
  ) async {
    await _launch(tester);
    await _tap(tester, _tab('추천'));
    final beforeSleep = tester.getRect(_card('잠들기 전'));
    expect(beforeSleep.height, closeTo(124, .01));
    expect(
      tester.getRect(_card('출근')).top - beforeSleep.bottom,
      closeTo(18, .01),
    );
    expect(tester.getRect(find.text('출근')).left - beforeSleep.left, 54);
    expect(tester.getRect(find.text('평일 오전 8시')).left - beforeSleep.left, 26);
    await _tap(tester, _card('출근'));
    expect(
      find.descendant(
        of: find.byType(OneUiDialog),
        matching: find.textContaining('평일 오전 8시'),
      ),
      findsOneWidget,
    );
    await _tap(tester, find.text('루틴 저장'));
    await _tap(tester, _tab('루틴'));
    expect(_card('출근'), findsOneWidget);
    expect(
      tester.widget<OneUiCard>(_card('출근')).borderRadius,
      BorderRadius.circular(22),
    );
    await _tap(tester, _icon('모드 및 루틴 검색'));
    await tester.enterText(find.byType(EditableText), '무관한 검색어');
    await tester.pumpAndSettle();
    expect(find.text('검색 결과가 없어요.'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), '출근');
    await tester.pumpAndSettle();
    await _tap(tester, find.widgetWithText(OneUiListTile, '출근'));
    await _tap(tester, find.text('끄기'));
    expect(
      find.descendant(of: _card('출근'), matching: find.text('사용 안 함')),
      findsOneWidget,
    );
    await _tap(tester, _icon('더보기'));
    await _tap(tester, find.text('모드 및 루틴 정보'));
    await _tap(tester, find.text('확인'));
    expect(_card('출근'), findsOneWidget);
  });
}
