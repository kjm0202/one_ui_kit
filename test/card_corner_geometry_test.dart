import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

double _leftEdge(Path path, Rect bounds, double y) {
  var outside = bounds.left;
  var inside = bounds.center.dx;
  for (var i = 0; i < 22; i++) {
    final x = (inside + outside) / 2;
    if (path.contains(Offset(x, y))) {
      inside = x;
    } else {
      outside = x;
    }
  }
  return inside - bounds.left;
}

void main() {
  const dpr = 3.0;
  const profile = OneUiSquircleBorder.card();

  test('default card path fits the sampled Galaxy Settings corner', () {
    // Half-coverage edge samples from the same 10dp-inset account and Wi-Fi
    // cards on a 3.0x Galaxy S25. Skip the first two antialiased scanlines.
    const samples = <(double, double, double)>[
      (2.5, 63.39, 63.68),
      (4.5, 54.74, 54.77),
      (8.5, 44.19, 44.19),
      (12.5, 36.76, 36.84),
      (16.5, 30.83, 30.82),
      (24.5, 21.86, 21.85),
      (32.5, 15.06, 15.05),
      (40.5, 10.14, 10.11),
      (50.5, 5.86, 5.89),
      (60.5, 3.00, 3.00),
      (70.5, 1.76, 1.71),
      (80.5, .76, .81),
      (90.5, 0, 0),
    ];
    const bounds = Rect.fromLTWH(10, 20, 340, 105);
    final path = profile.getOuterPath(bounds);
    final rounded = const RoundedRectangleBorder(
      borderRadius: OneUiRadius.cardBorder,
    ).getOuterPath(bounds);
    final original = const OneUiSquircleBorder().getOuterPath(bounds);

    double rms(Path candidate) {
      var squareError = 0.0;
      for (final (y, light, dark) in samples) {
        final actual = _leftEdge(candidate, bounds, bounds.top + y / dpr) * dpr;
        squareError += math.pow(actual - light, 2) + math.pow(actual - dark, 2);
      }
      return math.sqrt(squareError / (samples.length * 2));
    }

    expect(path.getBounds(), bounds);
    expect(rms(path), lessThan(.7));
    expect(rms(rounded), greaterThan(1.5));
    expect(rms(original), greaterThan(10));
  });

  test('single-row card retains the corner and joins at the midpoint', () {
    const short = Rect.fromLTWH(0, 0, 340, 52);
    const tall = Rect.fromLTWH(0, 0, 340, 110);
    final shortPath = profile.getOuterPath(short);
    final tallPath = profile.getOuterPath(tall);
    for (final dy in [1.0, 2.0, 4.0, 8.0, 12.0, 20.0]) {
      final measured = _leftEdge(shortPath, short, dy);
      expect(measured, closeTo(_leftEdge(tallPath, tall, dy), .05));
      expect(
        _leftEdge(shortPath, short, short.height - dy),
        closeTo(measured, .05),
      );
    }
    expect(
      _leftEdge(shortPath, short, short.center.dy),
      inExclusiveRange(0, .4),
    );
    expect(shortPath.getBounds().top, short.top);
    expect(shortPath.getBounds().bottom, short.bottom);
    expect(shortPath.contains(short.center), isTrue);
  });

  test(
    'card profile preserves directional radii, scaling and stroke copies',
    () {
      const directional = OneUiSquircleBorder.card(
        borderRadius: BorderRadiusDirectional.only(
          topStart: Radius.circular(26),
        ),
      );
      const bounds = Rect.fromLTWH(0, 0, 100, 70);
      final rtl = directional.getOuterPath(
        bounds,
        textDirection: TextDirection.rtl,
      );
      expect(rtl.contains(const Offset(2, 2)), isTrue);
      expect(rtl.contains(const Offset(98, 2)), isFalse);
      expect(rtl.contains(const Offset(98, 68)), isTrue);

      final smaller = directional.scale(.5);
      final scaled = smaller.getOuterPath(
        bounds,
        textDirection: TextDirection.ltr,
      );
      expect(scaled.contains(const Offset(7, 2)), isTrue);
      final outlined = directional.copyWith(side: const BorderSide(width: 2));
      final outer = outlined.getOuterPath(
        bounds,
        textDirection: TextDirection.rtl,
      );
      expect(
        outer.computeMetrics().single.length,
        closeTo(rtl.computeMetrics().single.length, .001),
      );
      expect(
        outlined
            .getInnerPath(bounds, textDirection: TextDirection.rtl)
            .getBounds(),
        bounds.deflate(2),
      );
    },
  );

  testWidgets('card group clips hit targets outside its corners', (
    tester,
  ) async {
    final tapped = <String>[];
    const single = ValueKey('single');
    const multiple = ValueKey('multiple');
    Widget tile(String title) => OneUiListTile(
      title: title,
      padding: EdgeInsets.zero,
      minHeight: 52,
      onTap: () => tapped.add(title),
    );

    await tester.pumpWidget(
      OneUiApp(
        home: Center(
          child: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                OneUiCardGroup(key: single, children: [tile('Single')]),
                const SizedBox(height: 12),
                OneUiCardGroup(
                  key: multiple,
                  children: [tile('Top'), tile('Bottom')],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final shortBounds = tester.getRect(find.byKey(single));
    final tallBounds = tester.getRect(find.byKey(multiple));
    await tester.tapAt(shortBounds.topLeft + const Offset(5, 3));
    await tester.tapAt(shortBounds.topLeft + const Offset(20, 3));
    await tester.tapAt(tallBounds.topLeft + const Offset(5, 3));
    await tester.tapAt(tallBounds.topLeft + const Offset(20, 3));
    await tester.tapAt(tallBounds.bottomLeft + const Offset(5, -3));
    await tester.tapAt(tallBounds.bottomLeft + const Offset(20, -3));
    expect(tapped, ['Single', 'Top', 'Bottom']);
  });
}
