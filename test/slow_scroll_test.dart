import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _origin = Offset(180, 390);
const _slop = 8.0;

Future<ScrollController> _list(
  WidgetTester tester, {
  VoidCallback? onTap,
  bool collapsedHeader = false,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final controller = collapsedHeader
      ? OneUiHeaderScrollController(initialScrollOffset: 568 / 3)
      : ScrollController(initialScrollOffset: 3000);
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    OneUiApp(
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 780),
          devicePixelRatio: 3,
          gestureSettings: DeviceGestureSettings(touchSlop: _slop),
        ),
        child: ListView(
          controller: controller,
          physics: collapsedHeader
              ? const OneUiHeaderScrollPhysics(collapseExtent: 568 / 3)
              : null,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap ?? () {},
              child: const SizedBox(height: 9000),
            ),
          ],
        ),
      ),
    ),
  );
  return controller;
}

// Reproduce the complete gesture, including Flutter's velocity estimator and
// drag recognizer. Direct calls to createBallisticSimulation skip both.
Future<double> _swipe(
  WidgetTester tester,
  ScrollController controller,
  int pixels,
  int milliseconds, {
  int hz = 120,
  bool hold = false,
}) async {
  final gesture = await tester.startGesture(_origin);
  final start = controller.offset;
  var time = Duration.zero;
  final duration = Duration(milliseconds: milliseconds);
  for (var i = 1; ; i++) {
    final next = Duration(microseconds: (1000000 * i / hz).round());
    if (next >= duration) break;
    await tester.pump(next - time);
    time = next;
    await gesture.moveTo(
      _origin -
          Offset(0, pixels * time.inMicroseconds / duration.inMicroseconds / 3),
      timeStamp: time,
    );
  }
  final end =
      duration + (hold ? const Duration(milliseconds: 120) : Duration.zero);
  await tester.pump(end - time);
  final release = controller.offset;
  expect(
    (release - start) * 3,
    closeTo(
      pixels - pixels.sign * _slop * 3,
      2 * pixels.abs() * 1000 / milliseconds / hz + 1,
    ),
  );
  await gesture.up(timeStamp: end);
  await tester.pumpAndSettle();
  return (controller.offset - release) * 3;
}

void main() {
  testWidgets('slow S25 swipes coast at the measured release velocity', (
    tester,
  ) async {
    final controller = await _list(tester);
    for (final (distance, duration, travel) in [
      (112, 800, 0),
      (-132, 800, -9),
      (176, 800, 15),
      (-418, 1480, -23),
      (300, 800, 38),
      (-336, 800, -47),
      (-409, 840, -59),
      (409, 840, 59),
      (339, 600, 77),
      (-360, 600, -85),
      (372, 600, 90),
    ]) {
      for (final hz in [60, 120]) {
        final coast = await _swipe(
          tester,
          controller,
          distance,
          duration,
          hz: hz,
        );
        expect(
          coast,
          closeTo(travel, 2),
          reason: '$distance/$duration at $hz Hz',
        );
      }
    }
  });

  testWidgets('a slow release below a collapsed header coasts into the rows', (
    tester,
  ) async {
    final controller = await _list(tester, collapsedHeader: true);
    final start = controller.offset;
    final coast = await _swipe(tester, controller, 409, 840);
    expect(coast, closeTo(59, 2));
    expect((controller.offset - start) * 3, closeTo(441, 7));
  });

  testWidgets('Settings uses a higher coast threshold than a plain list', (
    tester,
  ) async {
    final controller = await _list(tester, collapsedHeader: true);
    for (final (duration, total) in [
      // 320px upward drag. The transition occurs between 298 and 302px/s.
      (1135, 295),
      (1103, 295),
      (1088, 296),
      (1074, 295),
      (1060, 323),
      (1046, 323),
      (1032, 323),
      (914, 329),
      (821, 336),
      (762, 342),
      (657, 355),
      (612, 363),
      (539, 377),
    ]) {
      final start = controller.offset;
      final coast = await _swipe(tester, controller, 320, duration);
      if (duration >= 1074) {
        expect(coast, 0);
      } else {
        expect(coast, greaterThan(0));
      }
      expect(
        (controller.offset - start) * 3,
        closeTo(total, 9),
        reason: '320px in ${duration}ms',
      );
    }
  });

  testWidgets(
    'slow flings preserve tap slop, pending cancellation and held releases',
    (tester) async {
      var taps = 0;
      final controller = await _list(tester, onTap: () => taps++);
      final gesture = await tester.startGesture(_origin);
      await gesture.moveBy(
        const Offset(0, -3),
        timeStamp: const Duration(milliseconds: 8),
      );
      await gesture.moveBy(
        const Offset(0, -4),
        timeStamp: const Duration(milliseconds: 16),
      );
      await gesture.up(timeStamp: const Duration(milliseconds: 20));
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(controller.offset, 3000);
      expect(await _swipe(tester, controller, 409, 840, hold: true), 0);
      final resting = controller.offset;
      final pending = await tester.startGesture(_origin);
      await pending.moveBy(
        const Offset(0, -6),
        timeStamp: const Duration(milliseconds: 16),
      );
      await pending.cancel(timeStamp: const Duration(milliseconds: 20));
      await tester.pumpAndSettle();
      expect(controller.offset, resting);
      expect(taps, 1);
    },
  );

  testWidgets('explicit drag cancellation stops the list without coasting', (
    tester,
  ) async {
    final controller = await _list(tester);
    final drag = controller.position.drag(
      DragStartDetails(globalPosition: _origin),
      () {},
    );
    drag.update(
      DragUpdateDetails(
        globalPosition: _origin - const Offset(0, 50),
        delta: const Offset(0, -50),
        primaryDelta: -50,
      ),
    );
    expect(controller.offset, 3050);
    drag.cancel();
    await tester.pumpAndSettle();
    expect(controller.offset, 3050);
  });

  testWidgets(
    'release distance does not change pointer kinds or velocity limits',
    (tester) async {
      final controller = await _list(tester);
      final physics = controller.position.physics;
      const defaults = ClampingScrollPhysics();
      expect(physics.minFlingVelocity, defaults.minFlingVelocity);
      expect(
        const OneUiHeaderScrollPhysics(collapseExtent: 0)
            .applyTo(physics)
            .minFlingVelocity,
        defaults.minFlingVelocity,
      );
      expect(
        const OneUiHeaderScrollPhysics(
          collapseExtent: 180,
          parent: defaults,
        ).minFlingVelocity,
        defaults.minFlingVelocity,
      );
      expect(physics.maxFlingVelocity, defaults.maxFlingVelocity);
      expect(
        const OneUiScrollBehavior().dragDevices,
        const ScrollBehavior().dragDevices,
      );
    },
  );
}
