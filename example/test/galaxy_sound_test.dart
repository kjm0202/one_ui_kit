import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_settings_health.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_sound.dart';

Future<void> _tap(WidgetTester tester, String label) async {
  if (find.text(label).evaluate().isEmpty) {
    await tester.scrollUntilVisible(find.text(label), 250);
  }
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Sound search, modes and levels persist within Settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 103);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    await tester.pumpWidget(const OneUiApp(home: GalaxySettingsDemo()));
    await tester.enterText(find.byType(EditableText), '음량');
    await tester.pumpAndSettle();
    await _tap(tester, '소리 및 진동');
    await _tap(tester, '전화벨이 울릴 때 진동도 울림');
    await _tap(tester, '진동');
    expect(find.byType(OneUiSwitch), findsNothing);
    await _tap(tester, '무음');
    await _tap(tester, '소리');
    expect(tester.widget<OneUiSwitch>(find.byType(OneUiSwitch)).value, isTrue);
    await _tap(tester, '음량');
    final sliders = find.byType(OneUiSlider);
    expect(sliders, findsNWidgets(7));
    double level(int index) =>
        tester.widget<OneUiSlider>(sliders.at(index)).value;
    // Native S25 h442dp toolbar ends at 295px. The first track spans
    // y=478..519px, and the next group starts with y=1678..1719px.
    expect(tester.getCenter(sliders.first).dy * 3, closeTo(499, .1));
    expect(tester.getCenter(sliders.at(4)).dy * 3, closeTo(1699, .1));
    final ring = level(0);
    final media = level(1);
    await tester.drag(sliders.at(1), const Offset(120, 0));
    await tester.pumpAndSettle();
    final updated = level(1);
    expect(updated, greaterThan(media));
    expect(level(0), ring);
    await _tap(tester, '미디어 음량 조절');
    await _back(tester);
    await _back(tester);
    await _tap(tester, '소리 및 진동');
    await _tap(tester, '음량');
    expect(level(1), updated);
    await tester.scrollUntilVisible(find.text('미디어 음량 조절'), 180);
    await tester.pumpAndSettle();
    expect(tester.widget<OneUiSwitch>(find.byType(OneUiSwitch)).value, isFalse);
    await _back(tester);
    await _tap(tester, '진동 세기');
    expect(sliders, findsNWidgets(4));
    expect(tester.getCenter(sliders.first).dy * 3, closeTo(530, .1));
    final call = level(0);
    await tester.drag(sliders.first, const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(level(0), lessThan(call));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sound and volume with large text on a narrow display', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(280, 600);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      OneUiApp(
        themeMode: OneUiThemeMode.dark,
        home: GalaxySoundDemo(settings: GalaxySoundSettings()),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, '음량');

    await _tap(tester, '미디어 음량 조절');
    expect(tester.takeException(), isNull);
  });
}
