import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/src/app/one_ui_app.dart';
import 'package:one_ui_kit/src/pickers/one_ui_date_picker.dart';

Future<PageController> _openDecember(
  WidgetTester tester, {
  double? touchSlop,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    OneUiApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            gestureSettings: DeviceGestureSettings(touchSlop: touchSlop),
          ),
          child: Center(
            child: SizedBox(
              width: 310,
              child: OneUiDatePicker(
                firstDate: DateTime(2026, 12, 1),
                lastDate: DateTime(2027, 1, 31),
                initialDate: DateTime(2026, 12, 13),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  return tester.widget<PageView>(find.byType(PageView)).controller!;
}

void main() {
  testWidgets(
    'a cached month stays outside the visible hit and semantics regions',
    (tester) async {
      final pages = await _openDecember(tester, touchSlop: 8);
      // Check the two columns next to the viewport edge. Flutter can keep
      // their semantics nodes in the cache with the hidden flag set.
      const before = 'Saturday, December 19, 2026';
      const after = 'Sunday, January 17, 2027';
      bool visible(String label) => find.semantics
          .byLabel(label)
          .evaluate()
          .any((node) => !node.getSemanticsData().flagsCollection.isHidden);
      expect(find.bySemanticsLabel(before).hitTestable(), findsOneWidget);
      expect(find.bySemanticsLabel(after).hitTestable(), findsNothing);
      expect(visible(before), isTrue);
      expect(visible(after), isFalse);
      await tester.tap(find.bySemanticsLabel('Next month'));
      await tester.pumpAndSettle();
      expect(pages.offset, 310);
      expect(find.bySemanticsLabel(before).hitTestable(), findsNothing);
      expect(find.bySemanticsLabel(after).hitTestable(), findsOneWidget);
      expect(visible(before), isFalse);
      expect(visible(after), isTrue);
    },
  );

  for (final step in [4.0, 13.0, 29.0]) {
    testWidgets(
      'a 516px Android month swipe consumes 48px at ${step}dp sampling',
      (tester) async {
        final pages = await _openDecember(tester, touchSlop: 8);
        final center = tester.getCenter(find.byType(PageView));
        for (final sign in [1.0, -1.0]) {
          final origin = pages.offset;
          final gesture = await tester.startGesture(
            center + Offset(86 * sign, 0),
          );
          var travelled = 0.0;
          while (travelled < 172) {
            final dx = (172 - travelled).clamp(0.0, step);
            await gesture.moveBy(Offset(-sign * dx, 0));
            await tester.pump(const Duration(milliseconds: 8));
            travelled += dx;
            expect(
              pages.offset,
              closeTo(origin + sign * (travelled - 16).clamp(0, 172), .001),
            );
          }
          await gesture.up();
          await tester.pumpAndSettle();
          expect(pages.offset, sign > 0 ? 310 : 0);
        }
      },
    );
  }

  testWidgets(
    'the month slop follows the device and resets after cancellation',
    (tester) async {
      final pages = await _openDecember(tester, touchSlop: 6);
      final center = tester.getCenter(find.byType(PageView));
      final cancelled = await tester.startGesture(center);
      await cancelled.moveBy(const Offset(-11, 0));
      await cancelled.cancel();
      await tester.pumpAndSettle();
      expect(pages.offset, 0);
      final drag = await tester.startGesture(center);
      await drag.moveBy(const Offset(-32, 0));
      await tester.pump();
      expect(pages.offset, closeTo(20, .001));
      await drag.moveBy(const Offset(9, 0));
      await tester.pump();
      expect(pages.offset, closeTo(11, .001));
      await drag.up();
      await tester.pumpAndSettle();
      expect(pages.offset, 0);
    },
  );

  testWidgets('month arrows follow the S25 trajectory in both directions', (
    tester,
  ) async {
    final pages = await _openDecember(tester);
    for (final label in ['Next month', 'Previous month']) {
      final start = pages.offset;
      await tester.tap(find.bySemanticsLabel(label));
      await tester.pump();
      // The fitted midpoint is at 26 ms. Sample again 25 and 75 ms later.
      for (final (ms, expected) in [(26, 465), (25, 715), (50, 902)]) {
        await tester.pump(Duration(milliseconds: ms));
        expect((pages.offset - start).abs() * 3, closeTo(expected, 15));
      }
      await tester.pumpAndSettle();
      expect(pages.page, start == 0 ? 1 : 0);
    }
  });

  testWidgets('month swipes ease into the next grid after release', (
    tester,
  ) async {
    final pages = await _openDecember(tester);
    final center = tester.getCenter(find.byType(PageView));
    for (final (pixels, duration) in [
      (-676, 490),
      (682, 431),
      (-516, 365),
      (516, 365),
      (-740, 600),
      (740, 600),
    ]) {
      final target = pixels < 0 ? 310.0 : 0.0;
      final delta = Offset(pixels / 3, 0);
      await tester.timedDragFrom(
        center - delta / 2,
        delta,
        Duration(milliseconds: duration),
        frequency: 120,
      );
      await tester.pump();
      final remaining = (target - pages.offset).abs();
      // Drag recognition starts on the first move past the touch slop.
      expect(remaining, closeTo(310 - pixels.abs() / 3 + kTouchSlop, 5));
      // The S25 closes about 60% of the remaining gap in the first 100 ms.
      for (final fraction in [.40, .13]) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          (target - pages.offset).abs() / remaining,
          closeTo(fraction, .05),
        );
      }
      await tester.pumpAndSettle();
      expect(pages.offset, target);
    }
  });
}
