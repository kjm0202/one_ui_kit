import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _boundary = Key('ring raster');
const _track = Color(0xff244466);
const _mark = Color(0xffd13e24);

class _Trace extends TestRecordingCanvas {
  final circles =
      <({Offset center, double radius, double stroke, Color color})>[];
  final arcs = <({Rect bounds, double start, double sweep, double stroke})>[];

  @override
  void drawCircle(Offset c, double radius, Paint paint) {
    circles.add((
      center: c,
      radius: radius,
      stroke: paint.strokeWidth,
      color: paint.color,
    ));
  }

  @override
  void drawArc(
    Rect rect,
    double startAngle,
    double sweepAngle,
    bool useCenter,
    Paint paint,
  ) {
    expect(useCenter, isFalse);
    expect(paint.strokeCap, StrokeCap.round);
    expect(paint.color.toARGB32(), _mark.toARGB32());
    arcs.add((
      bounds: rect,
      start: startAngle,
      sweep: sweepAngle,
      stroke: paint.strokeWidth,
    ));
  }
}

Future<CustomPainter> _show(
  WidgetTester t, {
  double density = 3,
  double size = 60,
  double value = .25,
  double? width,
  Size? constrained,
  String label = 'Upload',
}) async {
  await t.pumpWidget(
    OneUiApp(
      home: MediaQuery(
        data: MediaQueryData(devicePixelRatio: density),
        child: Center(
          child: RepaintBoundary(
            key: _boundary,
            child: SizedBox.fromSize(
              size: constrained,
              child: OneUiCircularProgressIndicator(
                size: size,
                value: value,
                strokeWidth: width,
                color: _mark,
                trackColor: _track,
                semanticsLabel: label,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  return t
      .widget<CustomPaint>(
        find.descendant(
          of: find.byKey(_boundary),
          matching: find.byType(CustomPaint),
        ),
      )
      .painter!;
}

Future<List<int>> _topPixels(WidgetTester t, double density) async {
  final layer = t.renderObject<RenderRepaintBoundary>(find.byKey(_boundary));
  return (await t.runAsync(() async {
    final image = await layer.toImage(pixelRatio: density);
    try {
      final data = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      return [
        for (var y = 0; y < image.height ~/ 2; y++)
          if (data.getUint8(4 * (y * image.width + image.width ~/ 2) + 3) >=
              128)
            y,
      ];
    } finally {
      image.dispose();
    }
  }))!;
}

void main() {
  test('nominal stroke is readable on a const indicator', () {
    expect(const OneUiCircularProgressIndicator(size: 16).strokeWidth, 2.3);
    expect(const OneUiCircularProgressIndicator(size: 24).strokeWidth, 3.5);
    expect(const OneUiCircularProgressIndicator().strokeWidth, 8.8);
    expect(const OneUiCircularProgressIndicator(size: 75).strokeWidth, 10.9);
    expect(const OneUiCircularProgressIndicator(size: 48).strokeWidth, 7);
    expect(
      const OneUiCircularProgressIndicator(strokeWidth: 4.75).strokeWidth,
      4.75,
    );
  });

  testWidgets(
    'stroke, inset and arc share physical geometry across densities',
    (t) async {
      for (final (size, dpr, strokePx, paddingPx) in const [
        (16.0, 3.0, 7, 2),
        (24.0, 3.0, 11, 3),
        (60.0, 3.0, 26, 7),
        (75.0, 3.0, 33, 9),
        // Non-standard sizes scale the quantized 24 dp preset.
        (40.0, 3.0, 18, 5),
        (48.0, 3.0, 22, 6),
        (24.0, 1.5, 5, 1),
        (60.0, 2.625, 23, 6),
        (16.0, 5.0, 11, 3),
      ]) {
        final painter = await _show(t, size: size, density: dpr);
        final trace = _Trace();
        painter.paint(trace, t.getSize(find.byKey(_boundary)));
        final circle = trace.circles.single;
        final arc = trace.arcs.single;
        expect(circle.center, Offset(size / 2, size / 2));
        expect(circle.color.toARGB32(), _track.toARGB32());
        expect(circle.stroke * dpr, closeTo(strokePx, 1e-5));
        expect(
          (size / 2 - circle.radius - circle.stroke / 2) * dpr,
          closeTo(paddingPx, 1e-5),
        );
        expect(arc.stroke, circle.stroke);
        expect(
          arc.bounds,
          Rect.fromCircle(center: circle.center, radius: circle.radius),
        );
        expect(arc.start, -math.pi / 2);
        expect(arc.sweep, math.pi / 2);
      }
    },
  );

  testWidgets(
    'screenshots preserve the inset at zero and the full stroke at 100%',
    (t) async {
      for (final (size, dpr, start, stroke) in const [
        (24.0, 1.5, 1, 5),
        (60.0, 3.0, 7, 26),
      ]) {
        for (final value in [0.0, 1.0]) {
          final painter = await _show(
            t,
            size: size,
            density: dpr,
            value: value,
          );
          final trace = _Trace();
          painter.paint(trace, t.getSize(find.byKey(_boundary)));
          expect(trace.arcs, isEmpty);
          expect(
            trace.circles.last.color.toARGB32(),
            (value == 1 ? _mark : _track).toARGB32(),
          );
          expect(
            await _topPixels(t, dpr),
            List.generate(stroke, (i) => start + i),
          );
        }
      }
    },
  );

  testWidgets(
    'tight constraints select the measured size and a custom stroke has no inset',
    (t) async {
      const box = Size(32, 16);
      for (final width in <double?>[null, 2.5, 30]) {
        final painter = await _show(t, constrained: box, width: width);
        final trace = _Trace();
        expect(t.getSize(find.byKey(_boundary)), box);
        painter.paint(trace, box);
        final circle = trace.circles.single;
        expect(circle.center, const Offset(16, 8));
        expect(
          circle.stroke,
          closeTo(width == null ? 7 / 3 : math.min(8, width), 1e-5),
        );
        expect(
          circle.radius + circle.stroke / 2,
          closeTo(width == null ? 8 - 2 / 3 : 8, 1e-5),
        );
        final empty = _Trace();
        painter.paint(empty, Size.zero);
        expect(empty.circles, isEmpty);
        final tiny = _Trace();
        painter.paint(tiny, const Size.square(.1));
        expect(tiny.circles.single.radius, greaterThan(0));
        expect(tiny.circles.single.stroke, lessThanOrEqualTo(.050001));
      }
    },
  );

  testWidgets('density invalidates default paint and semantics alone do not', (
    t,
  ) async {
    final a = await _show(t, density: 1);
    final b = await _show(t);
    expect(b.shouldRepaint(a), isTrue);
    final c = await _show(t, label: 'Transfer');
    expect(c.shouldRepaint(b), isFalse);
    expect(t.getSemantics(find.bySemanticsLabel('Transfer')).value, '25%');
    final d = await _show(t, width: 3.5);
    final e = await _show(t, width: 3.5, density: 2);
    expect(d.shouldRepaint(c), isTrue);
    expect(e.shouldRepaint(d), isFalse);
  });
}
