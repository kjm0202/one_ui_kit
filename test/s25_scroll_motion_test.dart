import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

FixedScrollMetrics _metrics(double offset) => FixedScrollMetrics(
  minScrollExtent: 0,
  maxScrollExtent: 30000,
  pixels: offset,
  viewportDimension: 660,
  axisDirection: AxisDirection.down,
  devicePixelRatio: 3,
);

Future<ScrollPhysics> _physics(WidgetTester tester) async {
  await tester.pumpWidget(const OneUiApp(home: SizedBox.shrink()));
  final context = tester.element(find.byType(OneUiTheme).last);
  return const OneUiScrollBehavior()
      .copyWith(platform: TargetPlatform.android)
      .getScrollPhysics(context);
}

void main() {
  testWidgets('S25 ScrollView release paths remain within 5% mean error', (
    t,
  ) async {
    final physics = await _physics(t);
    // Observed on SM-S931N with a native ScrollView. Time since release (ms),
    // velocity (physical px/s), then displacement (physical px). No time scaling.
    const ms = [0, 50, 100, 150, 250, 400, 600, 800, 1000, 1300, 1600, 1750];
    const samples = {
      893: [0, 47, 82, 104, 132, 154, 164, 165, 165, 165, 165, 165],
      1311: [0, 71, 129, 168, 220, 264, 294, 304, 304, 304, 304, 304],
      1934: [0, 119, 198, 262, 355, 443, 507, 537, 549, 550, 550, 550],
      2809: [0, 174, 294, 397, 556, 713, 839, 910, 949, 969, 969, 969],
      3986: [0, 246, 421, 571, 818, 1073, 1287, 1418, 1499, 1558, 1570, 1570],
      5619: [0, 342, 591, 811, 1176, 1570, 1910, 2130, 2274, 2396, 2444, 2448],
    };
    for (final entry in samples.entries) {
      for (final sign in [-1, 1]) {
        final velocity = sign * entry.key / 3;
        final path = physics.createBallisticSimulation(
          _metrics(6000),
          velocity,
        )!;
        expect(path.x(0), 6000);
        expect(path.dx(0), closeTo(velocity, .001));
        final expected = entry.value;
        var sum = 0.0;
        for (final (i, time) in ms.indexed) {
          final actual = sign * (path.x(time / 1000) - 6000) * 3;
          sum += (actual - expected[i]).abs();
        }
        expect(
          sum / ms.length / expected.last,
          lessThan(.05),
          reason: 'release at ${entry.key}px/s',
        );
        final stop = sign * (path.x(double.infinity) - 6000) * 3;
        expect(stop, closeTo(expected.last, expected.last * .02));
      }
    }
  });

  testWidgets('flings decay smoothly independent of the display refresh rate', (
    t,
  ) async {
    final physics = await _physics(t);
    for (final speed in [54, 120, 296, 617, 970, 1880, 3450, 5640, 8000]) {
      double? stop;
      for (final hz in [60, 90, 120]) {
        final path = physics.createBallisticSimulation(
          _metrics(6000),
          speed.toDouble(),
        )!;
        var lastSpeed = speed.toDouble();
        var lastOffset = 6000.0;
        for (var i = 1; i <= 4 * hz; i++) {
          final time = i / hz;
          final offset = path.x(time);
          final velocity = path.dx(time);
          expect(offset, greaterThanOrEqualTo(lastOffset));
          expect(velocity, inInclusiveRange(0, lastSpeed + .0001));
          lastOffset = offset;
          lastSpeed = velocity;
          if (path.isDone(time)) break;
        }
        expect(lastSpeed, 0);
        stop ??= lastOffset;
        expect(lastOffset, closeTo(stop, .001));
      }
    }
    expect(physics.createBallisticSimulation(_metrics(0), -500), isNull);
    expect(physics.createBallisticSimulation(_metrics(30000), 500), isNull);
    expect(physics.createBallisticSimulation(_metrics(35), 0), isNull);
    final recovery = physics.createBallisticSimulation(_metrics(-10), 0)!;
    expect(recovery.x(1), closeTo(0, .01));
  });

  test('slow releases match the three observed Settings header settles', () {
    const extent = 568 / 3;
    const physics = OneUiHeaderScrollPhysics(
      collapseExtent: extent,
      parent: ClampingScrollPhysics(),
    );
    for (final (start, end) in [
      (239 / 3, 0.0),
      (109.0, extent),
      (111.0, extent),
    ]) {
      final path = physics.createBallisticSimulation(_metrics(start), 0)!;
      // Mean of the two collapse and one expand recordings.
      for (final (ms, fraction) in [
        (25, .186),
        (50, .431),
        (100, .749),
        (150, .907),
        (200, .979),
        (250, 1.0),
      ]) {
        final p = (path.x(ms / 1000) - start) / (end - start);
        expect(p, closeTo(fraction, .015));
      }
      expect(path.x(.28), end);
      expect(path.dx(.28), 0);
      expect(path.isDone(.28), isTrue);
    }
  });

  for (final transform in [false, true]) {
    testWidgets('S25 short and long pull returns, transform=$transform', (
      t,
    ) async {
      t.view.devicePixelRatio = 3;
      t.view.physicalSize = const Size(1080, 1980);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      await t.pumpWidget(
        OneUiApp(
          scrollBehavior: OneUiScrollBehavior(useTransformStretch: transform),
          home: ListView(children: const [SizedBox(height: 3600)]),
        ),
      );
      double amplitude() {
        final axis = find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Transform),
        );
        if (transform) {
          return t.widget<Transform>(axis).transform.entry(1, 1) - 1;
        }
        return t
            .widget<StretchEffect>(find.byType(StretchEffect))
            .stretchStrength;
      }

      // Twenty stripe boundaries on the native viewport were recorded every
      // 8.33 ms. These are the mean shifts, relative to the greatest shift.
      for (final (distance, expected) in [
        (262.0, [.84, .60, .37, .20, .10]),
        (694.0, [.90, .71, .49, .30, .16]),
        (1250.0, [.90, .75, .57, .38, .22]),
      ]) {
        final drag = await t.startGesture(const Offset(130, 110));
        await drag.moveBy(const Offset(0, 20));
        await t.pump();
        await drag.moveBy(Offset(0, (distance - 24) / 3));
        await t.pump(const Duration(milliseconds: 100));
        final peak = amplitude();
        expect(peak, inExclusiveRange(.005, .033));
        await drag.up();
        await t.pump();
        for (final fraction in expected) {
          await t.pump(const Duration(microseconds: 33333));
          expect(amplitude() / peak, closeTo(fraction, .032));
        }
        await t.pumpAndSettle();
        expect(amplitude(), 0);
      }
    });
  }
}
