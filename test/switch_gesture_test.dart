import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void main() {
  for (final rtl in [false, true]) {
    testWidgets('short switch drag counts the initial movement (rtl=$rtl)', (
      tester,
    ) async {
      final changes = <bool>[];
      await tester.pumpWidget(
        OneUiApp(
          home: Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: Center(
              child: OneUiSwitch(value: false, onChanged: changes.add),
            ),
          ),
        ),
      );
      final sign = rtl ? -1.0 : 1.0;
      final center = tester.getCenter(find.byType(OneUiSwitch));
      final drag = await tester.startGesture(center - Offset(sign * 9, 0));
      for (var i = 1; i <= 22; i++) {
        await drag.moveBy(
          Offset(sign, 0),
          timeStamp: Duration(milliseconds: i * 20),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      await drag.up(timeStamp: const Duration(milliseconds: 540));
      await tester.pumpAndSettle();
      expect(changes, [true]);
    });
  }

  testWidgets('a diagonal swipe over the switch scrolls the page', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final changes = <bool>[];
    await tester.pumpWidget(
      OneUiApp(
        home: ListView(
          controller: controller,
          children: [
            const SizedBox(height: 280),
            Center(child: OneUiSwitch(value: false, onChanged: changes.add)),
            const SizedBox(height: 1000),
          ],
        ),
      ),
    );
    final drag = await tester.startGesture(
      tester.getCenter(find.byType(OneUiSwitch)),
    );
    await drag.moveBy(const Offset(21, -65));
    await drag.moveBy(const Offset(24, -75));
    await drag.up();
    await tester.pumpAndSettle();
    expect(changes, isEmpty);
    expect(controller.offset, greaterThan(60));
  });

  testWidgets('compact thumb shrinks in place and recovers on cancellation', (
    tester,
  ) async {
    final changes = <bool>[];
    await tester.pumpWidget(
      OneUiApp(
        home: Center(
          child: OneUiSwitch(
            compact: true,
            value: true,
            onChanged: changes.add,
          ),
        ),
      ),
    );
    final control = find.byType(OneUiSwitch);
    final align = find.descendant(of: control, matching: find.byType(Align));
    Rect thumb() {
      final box = tester.renderObject<RenderBox>(
        find.descendant(of: align, matching: find.byType(DecoratedBox)).last,
      );
      return MatrixUtils.transformRect(
        box.getTransformTo(null),
        Offset.zero & box.size,
      );
    }

    final rest = thumb();
    final gesture = await tester.startGesture(rest.center);
    await tester.pump(kPressTimeout);
    await tester.pump(const Duration(milliseconds: 100));
    expect(thumb().width, closeTo(14.4, .4));
    await tester.pump(const Duration(milliseconds: 100));
    expect(thumb().width, closeTo(12.8, .1));
    expect(thumb().height, closeTo(12.8, .1));
    expect(thumb().center, rest.center);
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(thumb(), rest);
    expect(changes, isEmpty);
  });
}
