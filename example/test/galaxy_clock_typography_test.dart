import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_clock.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_counters.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_world_clock.dart';

void main() {
  Future<void> open(WidgetTester tester, Widget screen) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1080, 2340);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(OneUiApp(home: screen));
    await tester.pumpAndSettle();
  }

  void check(
    WidgetTester tester,
    Finder label,
    double size,
    FontWeight weight,
  ) {
    final style = tester.renderObject<RenderParagraph>(label).text.style!;
    expect(style.fontSize, size, reason: label.toString());
    expect(style.fontWeight, weight, reason: label.toString());
  }

  testWidgets(
    'Alarm summary, time, repeat and edit labels use distinct roles',
    (t) async {
      await open(t, const GalaxyClockDemo());
      check(t, find.textContaining('후 알람'), 30, FontWeight.w600);
      check(t, find.text('기상'), 12, FontWeight.w400);
      check(t, find.text('07:00'), 40, FontWeight.w600);
      check(t, find.text('월').first, 13, FontWeight.w500);
      check(t, find.text('한 번만').first, 13, FontWeight.w500);
      await t.tap(find.text('기상'));
      await t.pumpAndSettle();
      check(t, find.text('소리'), 17, FontWeight.w400);
      check(t, find.text('Telephone Bell'), 13, FontWeight.w400);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'World clock time and conversion digits share the semibold face',
    (t) async {
      await t.pump(
        DateTime.utc(2026, 12, 12, 1).difference(t.binding.clock.now().toUtc()),
      );
      await open(t, const GalaxyWorldClock());
      check(t, find.text('오전 10:00:00'), 36, FontWeight.w600);
      check(t, find.text('런던'), 22, FontWeight.w600);
      check(t, find.text('현지 시간대'), 13, FontWeight.w400);
      check(t, find.text('오전 10:00'), 40, FontWeight.w600);
      await t.tap(find.text('런던'));
      await t.pumpAndSettle();
      final time = find.text('오전 10:00');
      check(t, time, 40, FontWeight.w600);
      final period =
          (t.widget<Text>(time).textSpan! as TextSpan).children!.first.style!;
      expect(period.fontSize, 16);
      expect(period.fontWeight, FontWeight.w600);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Stopwatch uses 14 for both header and lap with different weights',
    (t) async {
      await open(t, const GalaxyStopwatch());
      check(t, find.text('시작'), 16, FontWeight.w600);
      await t.tap(find.text('시작'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text('랩'));
      await t.pump();
      check(t, find.text('전체 기록'), 14, FontWeight.w600);
      check(t, find.text('01').first, 14, FontWeight.w400);
      t.view.physicalSize = const Size(2340, 1080);
      await t.pump();
      check(t, find.text('01').first, 12.56, FontWeight.w400);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Timer distinguishes units, presets, controls, end and remaining times',
    (t) async {
      await open(t, const GalaxyTimer());
      check(t, find.text('시간'), 14, FontWeight.w400);
      check(t, find.text('00:10:00'), 14, FontWeight.w600);
      check(t, find.text('시작'), 17, FontWeight.w600);
      await t.tap(find.text('00:10:00'));
      await t.pumpAndSettle();
      await t.tap(find.text('시작'));
      await t.pumpAndSettle();
      check(t, find.text('10분'), 17, FontWeight.w400);
      check(t, find.text('10:00'), 42, FontWeight.w600);
      t.view.physicalSize = const Size(2340, 1080);
      await t.pump();
      check(t, find.text('10:00'), 40, FontWeight.w600);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
