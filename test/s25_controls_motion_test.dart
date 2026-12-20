import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

// Record the drawing commands, without depending on a host font or renderer.
class _Trace extends TestRecordingCanvas {
  final circles = <({Offset center, double radius, double opacity})>[];
  final segments = <RRect>[];
  final ticks = <double>[];
  final merged = <({double radius, double opacity})>[];
  double zoom = 1;

  @override
  void scale(double sx, [double? sy]) => zoom *= sx;

  @override
  void drawCircle(Offset c, double radius, Paint paint) {
    circles.add((center: c, radius: zoom * radius, opacity: paint.color.a));
  }

  @override
  void drawPath(Path path, Paint paint) {
    final shapes = path.computeMetrics().toList();
    if (shapes.length == 2) {
      // sesl_btn_check_to_on_025/026 draw the tick as a cutout in the disc.
      expect(path.fillType, PathFillType.evenOdd);
      expect(shapes.every((shape) => shape.isClosed), isTrue);
      final bounds = path.getBounds();
      expect(bounds.width, closeTo(bounds.height, 1e-4));
      merged.add((radius: bounds.width * zoom / 2, opacity: paint.color.a));
    }
    ticks.add(shapes.first.length * zoom);
  }

  @override
  void drawRRect(RRect rrect, Paint paint) => segments.add(rrect);
}

// Track the unit-circle transforms as well as the paint commands. The same
// four shaders should be used regardless of size or phase.
class _OrbitTrace extends _Trace {
  final matrices = [Matrix4.identity()];
  final paints = <Paint>[];

  @override
  void save() => matrices.add(matrices.last.clone());

  @override
  void restore() => matrices.removeLast();

  @override
  void translate(double dx, double dy) =>
      matrices.last.translateByDouble(dx, dy, 0, 1);

  @override
  void rotate(double radians) => matrices.last.rotateZ(radians);

  @override
  void scale(double sx, [double? sy]) =>
      matrices.last.scaleByDouble(sx, sy ?? sx, 1, 1);

  @override
  void drawCircle(Offset c, double radius, Paint paint) {
    final matrix = matrices.last;
    final center = MatrixUtils.transformPoint(matrix, c);
    final edge = MatrixUtils.transformPoint(matrix, c + Offset(radius, 0));
    circles.add((
      center: center,
      radius: (edge - center).distance,
      opacity: paint.color.a,
    ));
    paints.add(Paint.from(paint));
  }
}

_Trace _trace(WidgetTester tester, Type control) {
  final paint = find.descendant(
    of: find.byType(control),
    matching: find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter != null,
    ),
  );
  final trace = control == OneUiCircularProgressIndicator
      ? _OrbitTrace()
      : _Trace();
  tester
      .widget<CustomPaint>(paint)
      .painter!
      .paint(trace, tester.getSize(paint));
  return trace;
}

Widget _host(Widget child, {bool reduced = false, bool rtl = false}) =>
    OneUiApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: Center(
            child: SizedBox(width: 312, child: Center(child: child)),
          ),
        ),
      ),
    );

void main() {
  for (final rtl in [false, true]) {
    testWidgets('compact switch follows both Clock sweeps (rtl=$rtl)', (
      t,
    ) async {
      Future<void> position(bool active, {bool reduced = false}) =>
          t.pumpWidget(
            _host(
              OneUiSwitch(value: active, compact: true, onChanged: (_) {}),
              rtl: rtl,
              reduced: reduced,
            ),
          );
      final control = find.byType(OneUiSwitch);
      final thumb = find.descendant(
        of: control,
        matching: find.byType(AnimatedScale),
      );
      double x() =>
          (t.getCenter(thumb).dx - t.getCenter(control).dx) * (rtl ? -1 : 1);

      await position(false);
      expect(t.getSize(control), const Size(50, 44));
      expect(t.getSize(thumb), const Size.square(16));
      expect(x(), closeTo(-6, .01));
      for (final sign in [1, -1]) {
        await position(sign == 1);
        var previous = 0;
        for (final time in [50, 100, 150, 200, 300]) {
          final fraction = const Cubic(.22, .25, 0, 1).transform(time / 300);
          await t.pump(Duration(milliseconds: time - previous));
          expect(
            (x() * sign + 6) / 12,
            closeTo(fraction, .001),
            reason: 'at ${time}ms',
          );
          previous = time;
        }
      }
      await position(true);
      await t.pump(const Duration(milliseconds: 48));
      await position(true, reduced: true);
      expect(x(), 6);
      await position(false, reduced: true);
      expect(x(), -6);
    });
  }

  testWidgets('checkbox compresses, fills, then draws, with a distinct exit', (
    t,
  ) async {
    Future<void> show(bool selected, {bool reduced = false}) => t.pumpWidget(
      _host(
        OneUiCheckbox(value: selected, onChanged: (_) {}),
        reduced: reduced,
      ),
    );
    _Trace sample() => _trace(t, OneUiCheckbox);
    // CanvasKit rounds the alpha of a recorded Paint to one byte.
    Matcher opacity(double value) =>
        closeTo(kIsWeb ? (value * 255).round() / 255 : value, 1e-6);

    await show(false);
    expect(sample().circles.single.radius, 9);
    await show(true);
    await t.pump(const Duration(milliseconds: 50));
    expect(sample().circles, isEmpty);
    await t.pump(const Duration(milliseconds: 50));
    final filling = sample();
    expect(filling.circles.single.opacity, opacity(34 / 66));
    expect(
      filling.circles.single.radius,
      closeTo(10 - 2 * const Cubic(.5, 0, .82, 1).transform(100 / 133), 1e-5),
    );
    await t.pump(const Duration(milliseconds: 33));
    final middle = sample();
    expect(middle.circles.single.radius, closeTo(8, .1));
    expect(middle.ticks.single, inExclusiveRange(1, 9));
    await t.pump(const Duration(milliseconds: 150));
    final on = sample();
    expect(on.circles, isEmpty);
    expect(on.merged.single.radius, closeTo(10, 1e-4));
    expect(on.ticks.single, greaterThan(middle.ticks.single));
    await show(false);
    await t.pump(const Duration(milliseconds: 90));
    final leaving = sample();
    expect(leaving.merged.single.opacity, 1);
    expect(
      leaving.merged.single.radius,
      closeTo(8 + 2 * const Cubic(.1, 0, .12, 1).transform(60 / 150), 1e-5),
    );
    expect(leaving.ticks, isNotEmpty);
    await t.pump(const Duration(milliseconds: 110));
    expect(sample().ticks, isEmpty);
    expect(sample().circles.last.opacity, opacity(1 - 34 / 66));
    await show(false, reduced: true);
    expect(sample().circles.single.radius, 9);
  });

  testWidgets('reversing a check or radio at mid-motion preserves its shape', (
    t,
  ) async {
    Future<void> show(bool value, {bool reduced = false}) => t.pumpWidget(
      _host(
        Row(
          children: [
            OneUiCheckbox(value: value, onChanged: (_) {}),
            OneUiRadio<bool>(value: true, groupValue: value, onChanged: (_) {}),
          ],
        ),
        reduced: reduced,
      ),
    );
    final dot = find.descendant(
      of: find.byType(OneUiRadio<bool>),
      matching: find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).color != null,
      ),
    );
    double diameter() => (t.getTopRight(dot) - t.getTopLeft(dot)).distance;
    await show(false);
    await show(true);
    await t.pump(const Duration(milliseconds: 100));
    final size = diameter();
    final ink = _trace(t, OneUiCheckbox).circles.single;
    expect(
      size,
      closeTo(10 * const Cubic(.365, .483, 0, 1.215).transform(50 / 233), .001),
    );
    await show(false);
    expect(diameter(), size);
    expect(_trace(t, OneUiCheckbox).circles.single, ink);
    await t.pump(const Duration(milliseconds: 35));
    expect(diameter(), lessThan(size));
    await show(true, reduced: true);
    expect(diameter(), closeTo(10, .01));
    expect(_trace(t, OneUiCheckbox).merged.single.radius, closeTo(10, 1e-4));
    await show(false, reduced: true);
    expect(diameter(), 0);
  });

  testWidgets('radio outer scale and delayed inner dot follow SESL curves', (
    t,
  ) async {
    Future<void> show(bool selected) => t.pumpWidget(
      _host(
        OneUiRadio<bool>(value: true, groupValue: selected, onChanged: (_) {}),
      ),
    );
    final control = find.byType(OneUiRadio<bool>);
    final ring = find.descendant(
      of: control,
      matching: find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).border != null,
      ),
    );
    final dot = find.descendant(
      of: control,
      matching: find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).color != null,
      ),
    );
    double diameter(Finder f) => (t.getTopRight(f) - t.getTopLeft(f)).distance;
    await show(false);
    await show(true);
    var previous = 0;
    var overshoot = false;
    for (final ms in [50, 100, 133, 180, 210, 240, 270, 283]) {
      await t.pump(Duration(milliseconds: ms - previous));
      previous = ms;
      final scale =
          1 -
          .2 *
              (const Interval(
                    0,
                    133 / 283,
                    curve: Cubic(.5, 0, .82, 1),
                  ).transform(ms / 283) -
                  const Interval(
                    133 / 283,
                    1,
                    curve: Cubic(.1, 0, .12, 1),
                  ).transform(ms / 283));
      final dotScale = const Interval(
        50 / 283,
        1,
        curve: Cubic(.365, .483, 0, 1.215),
      ).transform(ms / 283);
      expect(
        diameter(ring),
        closeTo(
          (19.5 +
                  .5 *
                      (.9 * const Interval(.39, .412).transform(ms / 283) +
                          .1 * ms / 283)) *
              scale,
          .001,
        ),
      );
      expect(diameter(dot), closeTo(10 * dotScale, .01));
      overshoot |= diameter(dot) > 10;
    }
    expect(overshoot, isTrue);
    await show(false);
    await t.pump(const Duration(milliseconds: 50));
    expect(diameter(dot), closeTo(10, .01));
    await t.pump(const Duration(milliseconds: 50));
    const dotCurve = Cubic(.365, .483, 0, 1.215);
    expect(
      diameter(dot),
      closeTo(10 * (1 - dotCurve.transform(50 / 233)), .01),
    );
    await t.pump(const Duration(milliseconds: 50));
    expect(diameter(ring), closeTo(15.6, .03));
    await t.pump(const Duration(milliseconds: 133));
    expect(diameter(ring), closeTo(19.5, .001));
    expect(diameter(dot), 0);
  });

  testWidgets(
    'progress retargets from visible length, snaps when motion is off',
    (t) async {
      Future<void> value(double? v, {bool reduced = false}) => t.pumpWidget(
        _host(
          OneUiLinearProgressIndicator(value: v, semanticsLabel: 'Loading'),
          reduced: reduced,
        ),
      );
      List<RRect> marks() => _trace(t, OneUiLinearProgressIndicator).segments;
      await value(.4);
      expect(marks().first.height, 5);
      await value(.85);
      await t.pump(const Duration(milliseconds: 40));
      expect(marks().last.width, closeTo((.4 + .45 * .75) * 312, .1));
      final mid = marks().last.width;
      await value(.1);
      expect(marks().last.width, mid);
      await t.pump(const Duration(milliseconds: 80));
      expect(marks().last.width, closeTo(31.2, .01));
      await value(null);
      expect(marks().single.height, 5);
      await t.pump(const Duration(milliseconds: 820));
      expect(marks(), hasLength(5));
      for (final r in marks().skip(1)) {
        expect(r.left, greaterThanOrEqualTo(0));
        expect(r.right, lessThanOrEqualTo(312));
        expect(r.width, greaterThan(0));
      }
      await t.pump(const Duration(milliseconds: 1130));
      expect(marks(), hasLength(1));
      await value(null, reduced: true);
      final fixed = marks();
      expect(fixed.length, greaterThan(1));
      await t.pump(const Duration(milliseconds: 370));
      expect(marks(), fixed);
      await value(.85, reduced: true);
      expect(marks().last.width, closeTo(265.2, .01));
    },
  );

  testWidgets('the four dots orbit twice in 2s and gather once', (t) async {
    Future<void> show({bool reduced = false}) => t.pumpWidget(
      _host(const OneUiCircularProgressIndicator(size: 72), reduced: reduced),
    );
    _OrbitTrace sample() =>
        _trace(t, OneUiCircularProgressIndicator) as _OrbitTrace;
    const center = Offset(36, 36);
    await show();
    final start = sample();
    final initial = start.circles;
    expect(initial, hasLength(4));
    expect(start.matrices, hasLength(1));
    final shaders = start.paints.map((p) => p.shader).toList();
    expect(shaders, everyElement(isNotNull));
    expect(shaders.toSet(), hasLength(4));
    expect(initial.first.radius, 8);
    expect(initial.map((c) => c.center), [
      const Offset(36, 10.8),
      const Offset(10.8, 36),
      const Offset(61.2, 36),
      const Offset(36, 61.2),
    ]);
    await t.pump(const Duration(milliseconds: 400));
    expect(sample().circles, isNot(initial));
    await t.pump(const Duration(milliseconds: 699));
    final gathered = sample();
    expect(gathered.paints.map((p) => p.shader), shaders);
    for (final dot in gathered.circles) {
      expect((dot.center - center).distance, closeTo(2.8, .15));
      expect(dot.radius, closeTo(16, .2));
      expect(dot.opacity, inInclusiveRange(.42, .74));
    }
    await t.pump(const Duration(milliseconds: 901));
    expect(sample().circles, initial);
    await t.pump(const Duration(milliseconds: 400));
    expect(sample().circles, isNot(initial));
    await show(reduced: true);
    await t.pump(const Duration(milliseconds: 610));
    expect(sample().circles, initial);
  });

  for (final hz in [60, 120]) {
    testWidgets('orbit settles across the final 200ms and repeats at $hz Hz', (
      t,
    ) async {
      await t.pumpWidget(_host(const OneUiCircularProgressIndicator(size: 72)));
      final step = Duration(microseconds: (1000000 / hz).round());
      final steps = (2000000 / step.inMicroseconds).ceil();
      List<Offset> points() => _trace(
        t,
        OneUiCircularProgressIndicator,
      ).circles.map((c) => c.center).toList();
      final initial = points();
      for (var i = 0; i < steps - 1; i++) {
        await t.pump(step);
      }
      await t.pump(step);
      final settled = points();
      for (var i = 0; i < initial.length; i++) {
        expect(settled[i].dx, closeTo(initial[i].dx, .01));
        expect(settled[i].dy, closeTo(initial[i].dy, .01));
      }
      await t.pump(const Duration(milliseconds: 400));
      expect(points(), isNot(initial));
    });
  }

  testWidgets('orbit resumes after a skipped cycle and a muted reparent', (
    t,
  ) async {
    final key = GlobalKey();
    Future<void> show({bool muted = false, bool reduced = false}) {
      final spinner = OneUiCircularProgressIndicator(key: key, size: 72);
      return t.pumpWidget(
        _host(
          TickerMode(
            enabled: !muted,
            child: muted ? Center(child: spinner) : spinner,
          ),
          reduced: reduced,
        ),
      );
    }

    Offset point() =>
        _trace(t, OneUiCircularProgressIndicator).circles[2].center;
    await show();
    final start = point();
    await t.pump(const Duration(milliseconds: 2400));
    expect(point(), isNot(start));
    await show(muted: true);
    final held = point();
    await t.pump(const Duration(seconds: 4));
    expect(point(), held);
    expect(t.binding.hasScheduledFrame, isFalse);
    await show();
    await t.pump(const Duration(milliseconds: 700));
    expect(point(), isNot(held));
    await t.pump(const Duration(milliseconds: 900));
    await show(reduced: true);
    await t.pumpAndSettle();
    expect(point(), start);
    expect(t.binding.hasScheduledFrame, isFalse);
    await show();
    await t.pump(const Duration(milliseconds: 2000));
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
    expect(t.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('spinner scales to S25 sizes and keeps custom accents', (
    t,
  ) async {
    for (final size in [24.0, 48.0, 72.0]) {
      await t.pumpWidget(
        _host(OneUiCircularProgressIndicator(size: size), reduced: true),
      );
      final center = Offset(size / 2, size / 2);
      final trace = _trace(t, OneUiCircularProgressIndicator);
      expect(trace.circles, hasLength(4));
      for (final dot in trace.circles) {
        expect((dot.center - center).distance, closeTo(size * .35, .001));
        expect(dot.radius, closeTo(size / 9, .001));
      }
    }
    const accent = Color(0xffffaa00);
    await t.pumpWidget(
      _host(const OneUiCircularProgressIndicator(color: accent)),
    );
    final trace = _trace(t, OneUiCircularProgressIndicator) as _OrbitTrace;
    expect(trace.paints.map((p) => p.shader), everyElement(isNull));
    expect(trace.paints.last.color.toARGB32(), accent.toARGB32());
    expect(trace.paints.first.color.a, closeTo(.4, .01));
    await t.pumpWidget(_host(const OneUiCircularProgressIndicator(value: .35)));
    await t.pumpAndSettle();
    expect(_trace(t, OneUiCircularProgressIndicator).circles, hasLength(1));
  });

  testWidgets(
    'orbit gradients retain their direction on light and dark backdrops',
    (t) async {
      await t.pumpWidget(_host(const OneUiCircularProgressIndicator(size: 72)));
      final painter = t
          .widget<CustomPaint>(
            find.descendant(
              of: find.byType(OneUiCircularProgressIndicator),
              matching: find.byType(CustomPaint),
            ),
          )
          .painter!;
      Future<void> check(Color background, List<List<int>> expected) async {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder)
          ..drawColor(background, BlendMode.src)
          ..scale(3);
        painter.paint(canvas, const Size.square(72));
        final picture = recorder.endRecording();
        final pixels = await t.runAsync(() async {
          final image = await picture.toImage(216, 216);
          final data = await image.toByteData();
          image.dispose();
          return data;
        });
        picture.dispose();
        const points = [
          (183, 108),
          (32, 108),
          (108, 32),
          (108, 183),
          (183, 93),
          (183, 123),
        ];
        for (final (index, (x, y)) in points.indexed) {
          for (var c = 0; c < 3; c++) {
            expect(
              pixels!.getUint8((y * 216 + x) * 4 + c),
              closeTo(expected[index][c], 5),
              reason: 'point $index channel $c',
            );
          }
        }
      }

      await check(const Color(0xfffcfcff), const [
        [107, 170, 233],
        [76, 141, 247],
        [137, 204, 212],
        [80, 207, 150],
        [122, 172, 245],
        [92, 177, 206],
      ]);
      await check(const Color(0xff17171a), const [
        [49, 112, 175],
        [53, 117, 225],
        [45, 112, 120],
        [57, 184, 128],
        [45, 95, 169],
        [53, 138, 167],
      ]);
    },
  );
}
