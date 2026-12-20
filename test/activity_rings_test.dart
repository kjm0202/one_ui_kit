import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _boundary = ValueKey('activity');

Widget _scene(
  double steps,
  double time,
  double energy, {
  bool reduced = false,
  bool highContrast = false,
  bool dark = true,
  double width = 110,
  String? label,
}) => OneUiApp(
  themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
  home: MediaQuery(
    data: MediaQueryData(
      disableAnimations: reduced,
      highContrast: highContrast,
    ),
    child: Center(
      child: RepaintBoundary(
        key: _boundary,
        child: SizedBox(
          width: width,
          child: OneUiActivityRings(
            steps: steps,
            activeTime: time,
            calories: energy,
            semanticsLabel: label,
          ),
        ),
      ),
    ),
  ),
);

Future<List<int>> _trackPixels(
  WidgetTester tester, {
  int y = 137,
  List<int> xs = const [26, 51, 76, 304, 279, 254, 165],
}) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_boundary),
  );
  final samples = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final bytes = (await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    ))!;
    image.dispose();
    // Default samples cross all three tracks on both sides of the heart.
    return [for (final x in xs) bytes.getUint32((y * 330 + x) * 4)];
  });
  return samples!;
}

// Low-alpha tracks lose up to two RGB levels to premultiplication.
void _rgba(int pixel, int expected) {
  for (final shift in [24, 16, 8, 0]) {
    expect(
      (pixel >> shift) & 255,
      closeTo((expected >> shift) & 255, shift == 0 ? 1 : 4),
      reason: '${pixel.toRadixString(16)} vs ${expected.toRadixString(16)}',
    );
  }
}

// Layer 7 uses positions in the 344 × 344 precomposition, before applying
// its (155, 134.776) position and (172, 172) anchor in the 310 × 280 view.
List<Offset> _shadowKeys(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(
      of: find.byType(OneUiActivityRings),
      matching: find.byType(CustomPaint),
    ),
  );
  final canvas = TestRecordingCanvas();
  paint.painter!.paint(canvas, const Size.square(110));
  final calls = canvas.invocations;
  final centers = <Offset>[];
  for (var i = 1; i < calls.length; i++) {
    final move = calls[i - 1].invocation;
    final draw = calls[i].invocation;
    if (move.memberName == #translate &&
        draw.memberName == #drawPath &&
        (draw.positionalArguments.last as Paint).shader != null) {
      final [double x, double y] = move.positionalArguments;
      centers.add(Offset(x + 172, y + 177.224));
    }
  }
  expect(centers, hasLength(3));
  return centers;
}

void main() {
  testWidgets('A-type shadows follow the exported spatial keys and timing', (
    t,
  ) async {
    // da_atype_{3,2,1}, assets[0].layers[7].ks.p.k.
    await t.pumpWidget(_scene(.32486, .05527, .69145, reduced: true));
    final keyframes = _shadowKeys(t);
    expect(
      keyframes[0],
      within<Offset>(from: const Offset(291.875, 221.365), distance: .0001),
    );
    expect(
      keyframes[1],
      within<Offset>(from: const Offset(209.145, 73.48), distance: .0001),
    );
    expect(
      keyframes[2],
      within<Offset>(from: const Offset(92.752, 191.171), distance: .0001),
    );

    // Reference controls are relative to the first and last anchor.
    // Equal x/y easing controls mean linear time within each section.
    Offset middle(Offset a, Offset outgoing, Offset incoming, Offset b) {
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(
          (a + outgoing).dx,
          (a + outgoing).dy,
          (b + incoming).dx,
          (b + incoming).dy,
          b.dx,
          b.dy,
        );
      final metric = path.computeMetrics().single;
      return metric.getTangentForOffset(metric.length / 2)!.position;
    }

    await t.pumpWidget(
      _scene(
        (32.486 + 44.898) / 200,
        (5.527 + 18.645) / 200,
        (69.145 + 80.904) / 200,
        reduced: true,
      ),
    );
    await t.pumpAndSettle();
    final midpoints = _shadowKeys(t);
    final reference = [
      middle(
        const Offset(291.875, 221.365),
        const Offset(-21.5, 26.221),
        const Offset(30.679, -21.276),
        const Offset(213.238, 292.946),
      ),
      middle(
        const Offset(209.145, 73.48),
        const Offset(30.391, 0),
        const Offset(-13.637, -27.923),
        const Offset(282.754, 120.164),
      ),
      middle(
        const Offset(92.752, 191.171),
        const Offset(-14.71, -18.611),
        const Offset(-9.715, 19.753),
        const Offset(85.005, 131.679),
      ),
    ];
    for (final (i, expected) in reference.indexed) {
      expect((midpoints[i] - expected).distance, lessThan(.001));
    }
    await t.pumpWidget(_scene(1, 1, 1, reduced: true));
    await t.pumpAndSettle();
    final end = _shadowKeys(t);
    expect(
      end[0],
      within<Offset>(from: const Offset(171.941, 54.518), distance: .0001),
    );
    expect(
      end[1],
      within<Offset>(from: const Offset(172.008, 82.747), distance: .0001),
    );
    expect(
      end[2],
      within<Offset>(from: const Offset(172.545, 112.318), distance: .0001),
    );
  });

  testWidgets(
    'Small positive goals use frame .03 and retain the original percentage',
    (t) async {
      // DailyActivityTileView4x2.c: 0 < p <= .01 maps to 1e-4 of 300 frames.
      await t.pumpWidget(_scene(0, 0, 0, reduced: true));
      await t.pumpWidget(_scene(.009, .01, .0101, reduced: true));
      await t.pumpAndSettle();
      final points = _shadowKeys(t);
      for (final (i, origin, next, frame) in [
        (0, const Offset(171.941, 54.518), const Offset(175.332, 53.301), .418),
        (1, const Offset(172.008, 82.747), const Offset(176.308, 80.689), .682),
        (
          2,
          const Offset(172.545, 112.318),
          const Offset(178.135, 108.562),
          1.244,
        ),
      ]) {
        final expected = Offset.lerp(
          origin,
          next,
          (i == 2 ? 1.01 : .03) / frame,
        )!;
        expect((points[i] - expected).distance, lessThan(.001));
      }
      expect(
        find.bySemanticsLabel('Steps 1%, active time 1%, active calories 1%'),
        findsOneWidget,
      );
    },
  );
  // raw/da_atype_{dark,light}_{3,2,1}.zip, comp_0 layers 9, 8, 5.
  // Expected colors are the source fills and eight composited mask ramps
  // at pixel centers. The inactive track has alpha 30%, 30%, 35%.
  for (final (dark, tracks, half, full) in [
    (
      true,
      [0xb1ff514d, 0x10dbff4d, 0xa048fd59],
      [0xc4ff63ff, 0x56e6ffff, 0xc17afeff],
      [0xceff72ff, 0x7eecffff, 0xcd8bffff],
    ),
    (
      false,
      [0x57c9004d, 0x08b5fc4d, 0xb960ff59],
      [0x76c600ff, 0x15bceeff, 0xb256ffff],
      [0x80c500ff, 0x1ec1e5ff, 0xbc63ffff],
    ),
  ]) {
    testWidgets('A-type tracks and moving highlights, dark=$dark', (
      tester,
    ) async {
      await tester.pumpWidget(_scene(.5, .5, .5, dark: dark));
      final partial = await _trackPixels(tester);
      for (var i = 0; i < 3; i++) {
        _rgba(partial[i], tracks[i]);
        _rgba(partial[i + 3], half[i]);
      }
      await tester.pumpWidget(_scene(1, 1, 1, dark: dark));
      await tester.pumpAndSettle();
      final complete = await _trackPixels(tester);
      for (var i = 0; i < 3; i++) {
        _rgba(complete[i + 3], full[i]);
        expect(complete[i] & 255, 255);
      }
    });
  }

  testWidgets(
    '110dp tile centers the 310 by 280 composition at scale .9009009',
    (tester) async {
      await tester.pumpWidget(_scene(0, 0, 0));
      // Original compound paths projected onto the S25 tile at y=137.5px
      // occupy x=16.77..36.52, 41.58..61.37, 66.51..86.51 on the left.
      final pixels = await _trackPixels(
        tester,
        xs: const [15, 18, 35, 38, 40, 43, 60, 63, 65, 68, 85, 88],
      );
      expect(pixels.map((p) => (p & 255) > 0), [
        false,
        true,
        true,
        false,
        false,
        true,
        true,
        false,
        false,
        true,
        true,
        false,
      ]);
      // Only the cleft of the three tracks crosses the vertical axis here.
      for (final (y, inside) in [
        (36, false),
        (48, true),
        (61, false),
        (75, true),
        (89, false),
        (103, true),
        (120, false),
      ]) {
        final pixel = (await _trackPixels(
          tester,
          y: y,
          xs: const [165],
        )).single;
        expect((pixel & 255) > 0, inside, reason: 'center pixel at y=$y');
      }
    },
  );

  testWidgets('three heart tracks keep distinct bounds and fill clockwise', (
    tester,
  ) async {
    await tester.pumpWidget(_scene(.5, 1, 0));
    expect(tester.getSize(find.byKey(_boundary)), const Size.square(110));
    final colors = await _trackPixels(tester);
    _rgba(colors[0], 0xb1ff514d);
    expect(colors[1] & 255, 255);
    expect(colors[4] & 255, 255);
    _rgba(colors[2], 0xa048fd59);
    expect(colors[3], isNot(colors[0]));
    expect(colors[5], colors[2]);
    expect(colors.last, 0);
    expect(
      find.bySemanticsLabel('Steps 50%, active time 100%, active calories 0%'),
      findsOneWidget,
    );
  });

  for (final reduced in [false, true]) {
    testWidgets('new goals animate independently, reduced=$reduced', (
      tester,
    ) async {
      await tester.pumpWidget(_scene(0, 0, 0, reduced: reduced));
      final before = await _trackPixels(tester);
      await tester.pumpWidget(_scene(0, 1, 0, reduced: reduced));
      await tester.pump(const Duration(milliseconds: 64));
      final early = await _trackPixels(tester);
      expect(early[4] == before[4], !reduced);
      await tester.pump(const Duration(milliseconds: 519));
      final halfway = await _trackPixels(tester);
      expect(halfway[0], before[0]);
      expect(halfway[2], before[2]);
      expect(halfway[4], isNot(before[4]));
      expect(halfway[1] == before[1], !reduced);
      await tester.pumpAndSettle();
      final after = await _trackPixels(tester);
      expect(after[1] & 255, 255);
      expect(after[4] & 255, 255);
      expect(after[1], isNot(before[1]));
    });
  }

  testWidgets('semantics adapt to the caller and compact constraints', (
    tester,
  ) async {
    await tester.pumpWidget(
      _scene(1, 1, 1, label: '오늘의 활동 완료', width: 60, highContrast: true),
    );
    expect(find.bySemanticsLabel('오늘의 활동 완료'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Steps')), findsNothing);
    expect(tester.getSize(find.byKey(_boundary)).width, 60);
    expect(tester.takeException(), isNull);
  });
}
