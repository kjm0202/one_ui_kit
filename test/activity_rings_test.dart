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
  double width = 110,
  String? label,
}) => OneUiApp(
  themeMode: OneUiThemeMode.dark,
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

Future<List<int>> _trackPixels(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_boundary),
  );
  final samples = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    image.dispose();
    // Outer, middle and inner strokes, measured at both shoulders.
    return [
      for (final x in [26, 51, 76, 304, 279, 254, 165])
        bytes.getUint32((137 * 330 + x) * 4),
    ];
  });
  return samples!;
}

void main() {
  testWidgets('three heart tracks keep distinct bounds and fill clockwise', (
    tester,
  ) async {
    await tester.pumpWidget(_scene(.5, 1, 0));
    expect(tester.getSize(find.byKey(_boundary)), const Size.square(110));
    final colors = await _trackPixels(tester);
    expect(colors[0], 0x495C2EFF);
    expect(colors[1], colors[4]);
    expect(colors[2], 0x4A286DFF);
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
      final halfway = await _trackPixels(tester);
      expect(halfway[0], before[0]);
      expect(halfway[2], before[2]);
      expect(halfway[4], isNot(before[4]));
      expect(halfway[1] == halfway[4], reduced);
      await tester.pumpAndSettle();
      final after = await _trackPixels(tester);
      expect(after[1], after[4]);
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
