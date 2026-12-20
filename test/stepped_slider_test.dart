import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/src/app/one_ui_app.dart';
import 'package:one_ui_kit/src/inputs/one_ui_slider.dart';

const _boundary = ValueKey('steps');

Widget _host(
  OneUiSlider slider, {
  bool rtl = false,
  bool reduce = false,
  bool contrast = false,
  double width = 228,
}) => OneUiApp(
  home: Center(
    child: Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: MediaQuery(
        data: MediaQueryData(
          devicePixelRatio: 3,
          disableAnimations: reduce,
          highContrast: contrast,
        ),
        child: RepaintBoundary(
          key: _boundary,
          child: SizedBox(width: width, child: slider),
        ),
      ),
    ),
  ),
);

Future<int Function(int, int)> _pixels(WidgetTester tester) async {
  final layer = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_boundary),
  );
  final data = (await tester.runAsync(() async {
    final image = await layer.toImage(pixelRatio: 3);
    final bytes = await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    image.dispose();
    return bytes;
  }))!;
  final width = (layer.size.width * 3).round();
  return (int x, int y) => data.getUint32(4 * (width * y + x));
}

void main() {
  testWidgets('discrete thumb snaps in 300ms with the official sine curve', (
    tester,
  ) async {
    const width = 224.0;
    Future<void> show(double value, {bool reduced = false}) =>
        tester.pumpWidget(
          _host(
            OneUiSlider(
              style: OneUiSliderStyle.stepped,
              value: value,
              onChanged: (_) {},
            ),
            width: width,
            reduce: reduced,
          ),
        );
    final thumb = find.descendant(
      of: find.byType(OneUiSlider),
      matching: find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).border != null,
      ),
    );
    double x() =>
        tester.getCenter(thumb).dx - tester.getRect(find.byKey(_boundary)).left;
    await show(.25);
    final start = x();
    await show(.75);
    expect(x(), start);
    var previous = 0;
    for (final time in [50, 100, 200, 300]) {
      await tester.pump(Duration(milliseconds: time - previous));
      previous = time;
      final value = .25 + .5 * const Cubic(.33, 0, .1, 1).transform(time / 300);
      expect(x(), closeTo(15 + (194 * value * 3).round() / 3, 1e-6));
    }
    await show(.25, reduced: true);
    expect(x(), start);
  });
  testWidgets('nine stops and neutral rail match the S25 font size slider', (
    tester,
  ) async {
    final slider = OneUiSlider(
      value: 2,
      max: 8,
      divisions: 8,
      style: OneUiSliderStyle.stepped,
      onChanged: (_) {},
    );
    await tester.pumpWidget(_host(slider));
    expect(tester.getSize(find.byKey(_boundary)), const Size(228, 48));
    final pixel = await _pixels(tester);
    for (var i = 0; i <= 8; i++) {
      final x = (45 + i * 74.25).round();
      if (i == 2) continue;
      expect(pixel(x, 72), 0xA3A3A7FF);
      expect(pixel(x, 82), 0xA3A3A7FF);
      expect(pixel(x, 85), 0x14141D1A);
    }
    for (final x in [80, 455]) {
      expect(pixel(x, 72), 0x14141D1A);
      expect(pixel(x, 52), 0x14141D1A);
      expect(pixel(x, 50), 0);
    }
    expect(pixel(194, 72), 0xFCFCFFFF);
    expect(pixel(194, 44), 0x387AFFFF);
    expect(pixel(194, 41), 0);
    await tester.pumpWidget(_host(slider, contrast: true));
    final high = await _pixels(tester);
    expect(high(45, 72), isNot(pixel(45, 72)));
    expect(high(45, 72), isNot(high(80, 72)));
  });

  testWidgets('32 dp halo grows under a fixed thumb then fades on cancel', (
    tester,
  ) async {
    final slider = OneUiSlider(
      value: .5,
      style: OneUiSliderStyle.stepped,
      onChanged: (_) {},
    );
    await tester.pumpWidget(_host(slider, width: 224));
    final center = tester.getCenter(find.byKey(_boundary));
    final touch = await tester.startGesture(center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    var pixel = await _pixels(tester);
    expect(pixel(336, 44), 0x387AFFFF);
    expect(pixel(336, 38), 27);
    expect(pixel(336, 26), 0);
    await tester.pump(const Duration(milliseconds: 105));
    pixel = await _pixels(tester);
    expect(pixel(336, 44), 0x387AFFFF);
    expect(pixel(336, 26), 27);
    expect(pixel(336, 22), 0);
    await touch.cancel();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    expect((await _pixels(tester))(336, 26), inInclusiveRange(13, 14));
    await tester.pump(const Duration(milliseconds: 75));
    expect((await _pixels(tester))(336, 26), 0);
    await tester.pumpWidget(_host(slider, width: 224, reduce: true));
    final hold = await tester.startGesture(center);
    await tester.pump();
    expect((await _pixels(tester))(336, 26), 27);
    await hold.up();
    await tester.pump();
    expect((await _pixels(tester))(336, 26), 0);
  });

  for (final rtl in [false, true]) {
    testWidgets('zoom stops, margins, keyboard and disabled input (rtl=$rtl)', (
      tester,
    ) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final changes = <double>[];
      Widget build(bool enabled) => _host(
        OneUiSlider(
          style: OneUiSliderStyle.stepped,
          value: .5,
          focusNode: focus,
          onChanged: enabled ? changes.add : null,
        ),
        rtl: rtl,
        width: 224,
      );
      await tester.pumpWidget(build(true));
      final bounds = tester.getRect(find.byKey(_boundary));
      final left = bounds.centerLeft + const Offset(2, 0);
      final right = bounds.centerRight - const Offset(2, 0);
      await tester.tapAt(left);
      await tester.tapAt(right);
      expect(changes, rtl ? [1, 0] : [0, 1]);
      changes.clear();
      final touch = await tester.startGesture(bounds.center);
      await touch.moveBy(const Offset(51, 0));
      await touch.moveTo(right);
      await touch.up();
      await tester.pumpAndSettle();
      expect(changes, rtl ? [.25, 0] : [.75, 1]);
      focus.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(changes.last, rtl ? .25 : .75);
      changes.clear();
      await tester.pumpWidget(build(false));
      await tester.tapAt(left);
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
    });
  }

  testWidgets('thumbSize overrides the default thumb diameter', (tester) async {
    await tester.pumpWidget(
      _host(
        OneUiSlider(
          value: .5,
          trackHeight: 14,
          thumbSize: 20,
          onChanged: (_) {},
        ),
        width: 240,
      ),
    );
    final thumb = find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).shape == BoxShape.circle,
    );
    expect(tester.getSize(thumb), const Size.square(20));
  });
}
