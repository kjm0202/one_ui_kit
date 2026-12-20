import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _blue = Color(0xFF3396FF);
const _plane = ValueKey('one-ui-spectrum');
const _brightness = ValueKey('one-ui-brightness');

Future<void> _host(
  WidgetTester tester,
  Widget child, {
  bool rtl = false,
  bool reduced = false,
  double keyboard = 0,
}) async {
  tester.view.physicalSize = const Size(420, 820);
  tester.view.devicePixelRatio = 1;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: reduced);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetViewInsets);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(
    OneUiApp(
      home: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: Center(child: child),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'eyedropper keeps its intrinsic size when the recent row shrinks',
    (tester) async {
      await _host(
        tester,
        const SingleChildScrollView(
          child: OneUiColorPicker(initialColor: _blue),
        ),
      );
      for (final (screen, side) in [
        (const Size(360, 780), 40.0),
        (const Size(780, 360), 36.0),
        (const Size(960, 600), 40.0),
      ]) {
        tester.view.physicalSize = screen;
        await tester.pumpAndSettle();
        final button = find.bySemanticsLabel('Eyedropper');
        final glyph = find.byWidgetPredicate(
          (w) => w is OneUiIcon && w.icon == OneUiIcons.eyeDropper,
        );
        expect(
          tester.getSize(find.byKey(const ValueKey('one-ui-recent-0'))),
          Size.square(side),
        );
        expect(tester.getSize(button), Size.square(side));
        expect(tester.getSize(glyph), const Size.square(24));
        expect(tester.getCenter(glyph), tester.getCenter(button));
      }
    },
  );

  testWidgets('S25 dialog fits both oneui_3 color planes at native size', (
    tester,
  ) async {
    await _host(tester, const Text('Open'));
    tester.view.physicalSize = const Size(360, 780);
    final result = showOneUiColorPicker(
      context: tester.element(find.text('Open')),
      initialColor: _blue,
    );
    await tester.pumpAndSettle();
    final surface = find.byType(OneUiColorPicker);
    expect(tester.getSize(surface).width, 340);
    final first = tester.getTopLeft(
      find.byKey(const ValueKey('one-ui-swatch-0')),
    );
    final last = tester.getBottomRight(
      find.byKey(const ValueKey('one-ui-swatch-109')),
    );
    expect((last - first).dx, closeTo(292, .01));
    expect((last - first).dy, closeTo(277, .01));
    await tester.tap(find.text('Spectrum'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(_plane)), const Size(316, 264));
    Navigator.of(tester.element(surface)).pop();
    await tester.pumpAndSettle();
    await result;
  });

  testWidgets('spectrum thumb retains its logical position when grabbed', (
    tester,
  ) async {
    final changes = <Color>[];
    const red = Color(0xFFFF0000);
    await _host(
      tester,
      OneUiColorPicker(
        initialColor: red,
        initialMode: OneUiColorPickerMode.spectrum,
        onColorChanged: changes.add,
      ),
    );
    final rect = tester.getRect(find.byKey(_plane));
    final marker = rect.bottomLeft + const Offset(17, -17);
    await tester.tapAt(marker);
    expect(changes, isEmpty);
    final drag = await tester.startGesture(marker);
    await drag.moveBy(const Offset(30, -30));
    await tester.pump();
    expect(changes, isNotEmpty);
    var hsv = HSVColor.fromColor(changes.last);
    expect(hsv.hue, closeTo(30 / rect.width * 360, 1));
    expect(hsv.saturation, closeTo(1 - 30 / rect.height, .009));
    await drag.moveBy(Offset(rect.width * 1.1, -rect.height * 1.1));
    await tester.pump();
    expect(changes.last, const Color(0xFFFFFFFF));
    await drag.cancel();
    await tester.pump();
    expect(changes.last, red);
    expect(find.text('#FF0000'), findsOneWidget);
  });

  testWidgets('brightness rail aligns its inputs and thumb endpoints', (
    tester,
  ) async {
    final changes = <Color>[];
    await _host(
      tester,
      OneUiColorPicker(
        initialColor: _blue,
        initialMode: OneUiColorPickerMode.spectrum,
        onColorChanged: changes.add,
      ),
    );
    final track = tester.getRect(find.byKey(_brightness));
    final thumb = track.centerRight - const Offset(10, 0);
    await tester.tapAt(thumb);
    expect(changes, isEmpty);
    final drag = await tester.startGesture(thumb);
    final travel = (track.width - 20) / 2;
    await drag.moveBy(Offset(-travel, 0));
    await tester.pump();
    expect(HSVColor.fromColor(changes.last).value, closeTo(.5, .004));
    await drag.moveBy(Offset(-travel - 60, 0));
    await tester.pump();
    expect(changes.last, const Color(0xFF000000));
    await drag.moveTo(thumb + const Offset(60, 0));
    await tester.pump();
    expect(changes.last, _blue);
    await drag.up();
    expect(find.text('100 %'), findsOneWidget);
  });

  testWidgets(
    'parent color updates preserve the brightness drag through black',
    (tester) async {
      var color = _blue;
      await _host(
        tester,
        StatefulBuilder(
          builder: (_, setState) => OneUiColorPicker(
            initialColor: color,
            initialMode: OneUiColorPickerMode.spectrum,
            onColorChanged: (value) => setState(() => color = value),
          ),
        ),
      );
      final track = tester.getRect(find.byKey(_brightness));
      final start = track.centerRight - const Offset(10, 0);
      final drag = await tester.startGesture(start);
      await drag.moveTo(track.centerLeft);
      await tester.pump();
      expect(color, const Color(0xFF000000));
      await drag.moveTo(start);
      await tester.pump();
      expect(color, _blue);
      await drag.moveTo(track.center);
      await tester.pump();
      expect(color, isNot(_blue));
      await drag.cancel();
      await tester.pump();
      expect(color, _blue);
    },
  );

  testWidgets('SESL swatch geometry, selection travel and mode height', (
    tester,
  ) async {
    final changes = <Color>[];
    await _host(
      tester,
      OneUiColorPicker(
        initialColor: _blue,
        onColorChanged: changes.add,
        onApply: (_) {},
      ),
    );
    final picker = find.byType(OneUiColorPicker);
    final bounds = tester.getRect(picker);
    expect(bounds.size, const Size(412, 654));
    Finder cell(int index) => find.byKey(ValueKey('one-ui-swatch-$index'));
    final marker = find.byKey(const ValueKey('one-ui-swatch-selection'));
    final first = tester.getRect(cell(0));
    final last = tester.getRect(cell(109));
    expect(first.topLeft - bounds.topLeft, const Offset(60, 104));
    expect(first.width, closeTo(292 / 11, .001));
    expect(first.height, closeTo(277 / 10, .001));
    expect(last.right - first.left, closeTo(292, .001));
    expect(last.bottom - first.top, closeTo(277, .001));
    final origin = tester.getCenter(marker);
    expect((tester.getCenter(marker) - origin).distance, lessThan(.001));
    expect(tester.getSize(marker).width, closeTo(first.width + 10, .001));
    await tester.tap(cell(109));
    await tester.pump();
    expect(changes, [const Color(0xFF330033)]);
    await tester.pump(const Duration(milliseconds: 125));
    final middle = tester.getCenter(marker);
    expect(middle.dx, inExclusiveRange(origin.dx, last.center.dx));
    expect(middle.dy, inExclusiveRange(origin.dy, last.center.dy));
    await tester.pump(const Duration(milliseconds: 125));
    expect((tester.getCenter(marker) - last.center).distance, lessThan(.001));
    await tester.tap(find.text('Spectrum'));
    await tester.pumpAndSettle();
    expect(tester.getSize(picker), const Size(412, 673));
    expect(tester.getSize(find.byKey(_plane)), const Size(340, 264));
  });

  testWidgets('RTL selection follows the swatch while reduced motion is on', (
    tester,
  ) async {
    await _host(
      tester,
      const OneUiColorPicker(initialColor: _blue),
      rtl: true,
      reduced: true,
    );
    const selection = ValueKey('one-ui-swatch-selection');
    final rightmost = find.byKey(const ValueKey('one-ui-swatch-0'));
    final leftmost = find.byKey(const ValueKey('one-ui-swatch-10'));
    expect(
      tester.getCenter(rightmost).dx,
      greaterThan(tester.getCenter(leftmost).dx),
    );
    await tester.tap(rightmost);
    await tester.pump();
    expect(
      (tester.getCenter(find.byKey(selection)) - tester.getCenter(rightmost))
          .distance,
      lessThan(.001),
    );
    await tester.tap(leftmost);
    await tester.pump();
    expect(
      (tester.getCenter(find.byKey(selection)) - tester.getCenter(leftmost))
          .distance,
      lessThan(.001),
    );
    expect(
      tester
          .widget<AnimatedPositionedDirectional>(find.byKey(selection))
          .duration,
      Duration.zero,
    );
  });

  testWidgets('compact palette retains caller order, alpha and column count', (
    tester,
  ) async {
    final colors = List.generate(12, (i) => Color(0x70123400 + i));
    final changes = <Color>[];
    await _host(
      tester,
      OneUiSwatchPalette(
        colors: colors,
        value: colors.first,
        onChanged: changes.add,
      ),
    );
    final buttons = find.byType(OneUiTappable);
    expect(buttons, findsNWidgets(12));
    final origin = tester.getCenter(buttons.first);
    expect(tester.getCenter(buttons.at(5)) - origin, const Offset(220, 0));
    expect(tester.getCenter(buttons.at(6)) - origin, const Offset(0, 40));
    await tester.tap(buttons.at(6));
    await tester.pumpAndSettle();
    expect(changes, [colors[6]]);
    await _host(
      tester,
      OneUiSwatchPalette(
        colors: colors,
        columns: 8,
        value: colors[6],
        onChanged: changes.add,
      ),
    );
    expect(
      tester.getCenter(buttons.at(8)) - tester.getCenter(buttons.first),
      const Offset(0, 40),
    );
  });

  testWidgets('compact swatches preserve geometry and visible selection', (
    tester,
  ) async {
    const gray = Color(0xFF808080);
    await _host(
      tester,
      const OneUiSwatchPalette(
        colors: [gray, Color(0xFFFF0000), Color(0xFF0000FF)],
        value: gray,
        onChanged: null,
      ),
    );
    final buttons = find.byType(OneUiTappable);
    expect(tester.getSize(buttons.first), const Size(44, 40));
    final circle = find.descendant(
      of: buttons.first,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).shape == BoxShape.circle,
      ),
    );
    expect(tester.getSize(circle), const Size.square(24));
    final check = tester.widget<OneUiIcon>(find.byType(OneUiIcon));
    expect(check.color, const Color(0xFF000000));
  });

  testWidgets('keyboard-safe picker drops the draft when cancelled', (
    tester,
  ) async {
    late BuildContext context;
    await _host(
      tester,
      Builder(
        builder: (c) {
          context = c;
          return const Text('Home');
        },
      ),
      rtl: true,
      reduced: true,
      keyboard: 140,
    );
    final result = showOneUiColorPicker(
      context: context,
      initialColor: _blue,
      recentColors: const [Color(0xFFFF0000)],
    );
    await tester.pumpAndSettle();
    final picker = find.byType(OneUiColorPicker);
    final scroll = find.ancestor(
      of: picker,
      matching: find.byType(SingleChildScrollView),
    );
    expect(tester.getRect(scroll).bottom, lessThanOrEqualTo(680 - 12));
    expect(Directionality.of(tester.element(picker)), TextDirection.rtl);
    await tester.ensureVisible(find.byKey(const ValueKey('one-ui-recent-0')));
    await tester.tap(find.byKey(const ValueKey('one-ui-recent-0')));
    await tester.pump();
    expect(find.text('#FF0000'), findsOneWidget);
    await tester.ensureVisible(find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await result, isNull);
  });
}
