import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _key = ValueKey('dial');
const _paint = ValueKey('paint');

Widget _host(
  VoidCallback onTap, {
  bool reduced = false,
  VoidCallback? onLongPress,
}) => OneUiApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: Center(
      child: RepaintBoundary(
        key: _paint,
        child: ColoredBox(
          color: const Color(0xFFFFFFFF),
          child: SizedBox(
            width: 120,
            height: 100,
            child: Center(
              child: OneUiTappable(
                key: _key,
                onTap: onTap,
                onLongPress: onLongPress,
                semanticsLabel: '4',
                pressScale: 1,
                pressRipple: true,
                pressRippleRadius: 40,
                pressedOverlay: const Color(0x1A000000),
                pressDuration: const Duration(milliseconds: 75),
                pressCurve: Curves.linear,
                child: const SizedBox(
                  width: 102,
                  height: 75,
                  child: Center(
                    child: ColoredBox(
                      color: Color(0xFFFF0000),
                      child: SizedBox.square(dimension: 8),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets(
    'extra hit padding leaves ripple coordinates local to the child',
    (tester) async {
      await tester.pumpWidget(
        OneUiApp(
          home: Center(
            child: OneUiTappable(
              key: _key,
              hitPadding: const EdgeInsetsDirectional.only(start: 12, top: 6),
              onTap: () {},
              pressRipple: true,
              pressRippleRadius: 24,
              child: const SizedBox.square(dimension: 48),
            ),
          ),
        ),
      );
      final target = find.byKey(_key);
      expect(tester.getSize(target), const Size(60, 54));
      final gesture = await tester.startGesture(
        tester.getTopLeft(target) + const Offset(36, 30),
      );
      await tester.pump();
      final clip = tester.widget<ClipOval>(
        find.descendant(of: target, matching: find.byType(ClipOval)),
      );
      final initial = clip.clipper!.getClip(const Size.square(48));
      expect(initial.center, const Offset(24, 24));
      await gesture.up();
      await tester.pumpAndSettle();
    },
  );
  for (final drag in [true, false]) {
    testWidgets('the ripple finishes once after an early lift (drag=$drag)', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(_host(() => taps++, onLongPress: () {}));
      final key = find.byKey(_key);
      final gesture = await tester.startGesture(tester.getCenter(key));
      await tester.pump();
      final clip = find.descendant(of: key, matching: find.byType(ClipOval));
      double width() => tester
          .widget<ClipOval>(clip)
          .clipper!
          .getClip(tester.getSize(key))
          .width;
      final paint = find.descendant(
        of: clip,
        matching: find.byType(DecoratedBox),
      );
      double alpha() =>
          (tester.widget<DecoratedBox>(paint).decoration as ShapeDecoration)
              .color
              ?.a ??
          0;
      // Compare the first few 120 Hz frames in physical pixels (3 px/dp).
      await tester.pump(const Duration(microseconds: 16667));
      expect(width() * 3, closeTo(154, 1));
      await tester.pump(const Duration(microseconds: 8333));
      expect(width() * 3, closeTo(178, 1));
      await tester.pump(const Duration(microseconds: 8333));
      expect(width() * 3, closeTo(188, 2));
      await tester.pump(const Duration(microseconds: 16667));
      expect(width() * 3, closeTo(204, 2));
      await tester.pump(const Duration(milliseconds: 15));
      expect(width(), closeTo(72, 1));
      if (drag) await gesture.moveBy(const Offset(68, 0));
      await gesture.up();
      await tester.pump();
      expect(width(), closeTo(72, 1));
      await tester.pump(const Duration(milliseconds: 110));
      expect(width(), 80);
      await tester.pump(const Duration(milliseconds: 35));
      expect(width(), 80);
      expect(alpha(), closeTo(26 / 255, .001));
      expect(taps, drag ? 0 : 1);
      await tester.pump(const Duration(milliseconds: 175));
      expect(
        alpha(),
        closeTo(26 / 255 * (1 - OneUiMotion.standard.transform(.5)), .001),
      );
      await tester.pumpAndSettle();
      expect(alpha(), 0);
    });
  }

  testWidgets('holding a key does not replay the ripple on long press', (
    tester,
  ) async {
    var holds = 0;
    await tester.pumpWidget(_host(() {}, onLongPress: () => holds++));
    final key = find.byKey(_key);
    final gesture = await tester.startGesture(tester.getCenter(key));
    await tester.pump();
    final clip = find.descendant(of: key, matching: find.byType(ClipOval));
    double width() => tester
        .widget<ClipOval>(clip)
        .clipper!
        .getClip(tester.getSize(key))
        .width;
    await tester.pump(const Duration(milliseconds: 110));
    await tester.pump(const Duration(milliseconds: 250));
    expect(width(), 80);
    await tester.pump(const Duration(milliseconds: 150));
    expect(holds, 1);
    expect(width(), 80);
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets(
    'a fixed ripple paints behind content beyond the rectangular target',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(_host(() => taps++));
      final key = find.byKey(_key);
      final rect = tester.getRect(key);
      expect(rect.size, const Size(102, 75));
      final gesture = await tester.startGesture(
        rect.topLeft + const Offset(2, 2),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 225));
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(_paint),
      );
      final pixels = await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        image.dispose();
        return bytes!;
      });
      int pixel(int x, int y) => pixels!.getUint32((y * 120 + x) * 4);
      expect(pixel(60, 50), 0xFF0000FF);
      expect(pixel(60, 11), 0xE5E5E5FF);
      expect(pixel(60, 88), 0xE5E5E5FF);
      expect(pixel(21, 50), 0xE5E5E5FF);
      expect(pixel(98, 50), 0xE5E5E5FF);
      expect(pixel(60, 9), 0xFFFFFFFF);
      expect(pixel(100, 50), 0xFFFFFFFF);
      expect(pixel(29, 19), 0xFFFFFFFF);
      expect(tester.getRect(key), rect);
      await gesture.up();
      expect(taps, 1);
      await tester.pumpAndSettle();
    },
  );

  testWidgets('reduced motion shows the entire circle immediately', (
    tester,
  ) async {
    await tester.pumpWidget(_host(() {}, reduced: true));
    final key = find.byKey(_key);
    final gesture = await tester.startGesture(tester.getCenter(key));
    await tester.pump();
    final clip = tester.widget<ClipOval>(
      find.descendant(of: key, matching: find.byType(ClipOval)),
    );
    expect(
      clip.clipper!.getClip(tester.getSize(key)),
      Rect.fromCircle(center: const Offset(51, 37.5), radius: 40),
    );
    await gesture.cancel();
    await tester.pumpAndSettle();
  });
}
