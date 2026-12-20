import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _start = Offset(240, 310);

Future<OneUiHeaderScrollController> _settings(
  WidgetTester t, {
  double initial = 300,
  ScrollBehavior? behavior,
  ValueChanged<double>? change,
}) async {
  final c = OneUiHeaderScrollController(initialScrollOffset: initial);
  addTearDown(c.dispose);
  await t.pumpWidget(
    OneUiApp(
      scrollBehavior: behavior,
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(800, 600),
          gestureSettings: DeviceGestureSettings(touchSlop: 8),
        ),
        child: ListView(
          controller: c,
          physics: const OneUiHeaderScrollPhysics(collapseExtent: 160),
          children: [
            SizedBox(height: initial + 280),
            if (change != null)
              OneUiSlider(
                value: .3,
                onChanged: change,
                style: OneUiSliderStyle.brightness,
              ),
            const SizedBox(height: 3000),
          ],
        ),
      ),
    ),
  );
  return c;
}

void main() {
  testWidgets('a touch within slop preserves a programmatic header position', (
    t,
  ) async {
    final c = await _settings(t, initial: 70);
    final g = await t.startGesture(_start);
    await t.pump();
    await g.moveBy(const Offset(0, -3));
    expect(c.offset, 70);
    await g.up();
    await t.pumpAndSettle();
    expect(c.offset, 70);
  });

  testWidgets('a listener stopping a drag can set a new header position', (
    t,
  ) async {
    final c = await _settings(t, initial: 0);
    void stop() {
      c.removeListener(stop);
      c.jumpTo(55);
    }

    c.addListener(stop);
    final g = await t.startGesture(_start);
    await t.pump();
    await g.moveBy(const Offset(0, -100));
    await g.up();
    await t.pumpAndSettle();
    expect(c.offset, 55);
    await t.tapAt(_start);
    await t.pumpAndSettle();
    expect(c.offset, 55);
  });

  testWidgets('desktop wheel and touch keep the platform behavior', (t) async {
    Future<double> scroll(ScrollBehavior? behavior) async {
      final c = await _settings(t, behavior: behavior);
      await t.sendEventToBinding(
        const PointerScrollEvent(position: _start, scrollDelta: Offset(0, 30)),
      );
      await t.pumpAndSettle();
      expect(c.offset, 330);
      final g = await t.startGesture(_start);
      await t.pump();
      await g.moveBy(const Offset(0, -3));
      await g.up();
      await t.pumpAndSettle();
      return c.offset;
    }

    final standard = await scroll(const ScrollBehavior());
    await t.pumpWidget(const SizedBox.shrink());
    expect(await scroll(null), standard);
  }, variant: TargetPlatformVariant.desktop());

  testWidgets('reversing a clamped pull still settles the header', (t) async {
    final c = await _settings(t, initial: 0);
    final g = await t.startGesture(_start);
    await t.pump();
    await g.moveBy(const Offset(0, 32));
    expect(c.offset, 0);
    await g.moveBy(const Offset(0, -100));
    expect(c.offset, 100);
    await t.pump(const Duration(milliseconds: 150));
    await g.up();
    await t.pumpAndSettle();
    expect(c.offset, 160);
  });

  testWidgets(
    'a vertical drag across the brightness slider respects framework cancellation',
    (t) async {
      final changes = <double>[];
      final c = await _settings(t, change: changes.add);
      final start = t.getCenter(find.byType(OneUiSlider));
      final g = await t.startGesture(start, pointer: 42);
      await t.pump();
      for (var i = 1; i <= 15; i++) {
        await g.moveBy(
          const Offset(1, -5),
          timeStamp: Duration(milliseconds: i * 10),
        );
      }
      final at = c.offset;
      expect(at, 365);
      t.binding.cancelPointer(42);
      await t.pumpAndSettle();
      expect(c.offset, at);
      expect(changes, isEmpty);
    },
  );

  testWidgets('adjusting brightness horizontally leaves the list still', (
    t,
  ) async {
    final changes = <double>[];
    final c = await _settings(t, change: changes.add);
    final start = t.getCenter(find.byType(OneUiSlider));
    final g = await t.startGesture(start);
    await t.pump();
    await g.moveBy(const Offset(30, -10));
    await g.moveBy(const Offset(100, -30));
    await g.up();
    await t.pumpAndSettle();
    expect(c.offset, 300);
    expect(changes, isNotEmpty);
  });
}
