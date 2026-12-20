import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _surface = ValueKey('calendar palette');
const _background = Color(0xFFFCFCFC);

Future<void> _show(
  WidgetTester tester,
  Widget child, {
  double width = 264,
  TextDirection direction = TextDirection.ltr,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    OneUiApp(
      home: Center(
        child: Directionality(
          textDirection: direction,
          child: RepaintBoundary(
            key: _surface,
            child: ColoredBox(
              color: _background,
              child: SizedBox(width: width, child: child),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  const colors = OneUiSwatchPalette.calendarColors;
  final cells = find.byType(OneUiTappable);
  final surface = find.byKey(_surface);

  testWidgets('Calendar renders the S25 colors and ring at either end', (
    tester,
  ) async {
    const rgb = [
      0x1AA8EE,
      0xF14E4E,
      0xF36A95,
      0xFC871D,
      0xFFC001,
      0x17CD87,
      0x5AC516,
      0x2ED0D4,
      0x649EF5,
      0x3068E2,
      0x9E6BF8,
      0xB1B1B1,
    ];
    for (final selected in [0, 11, null]) {
      await _show(
        tester,
        OneUiSwatchPalette.calendar(
          value: selected == null ? null : colors[selected],
          onChanged: (_) {},
        ),
      );
      expect(tester.getSize(surface), const Size(264, 80));
      expect(cells, findsNWidgets(12));
      expect(find.byType(OneUiIcon), findsNothing);
      final boundary = tester.renderObject<RenderRepaintBoundary>(surface);
      final bytes = (await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 3);
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        image.dispose();
        return data;
      }))!;
      int pixel(int x, int y) => bytes.getUint32(4 * (y * 792 + x)) >> 8;
      for (var i = 0; i < rgb.length; i++) {
        final x = 66 + 132 * (i % 6);
        final y = 60 + 120 * (i ~/ 6);
        expect(tester.getSize(cells.at(i)), const Size(44, 40));
        expect(
          tester.getCenter(cells.at(i)) - tester.getTopLeft(surface),
          Offset(x / 3, y / 3),
        );
        expect(pixel(x, y), rgb[i]);
        expect(pixel(x + 31, y), rgb[i]);
        expect(pixel(x + 35, y), isNot(0xFCFCFC));
        expect(pixel(x + 37, y), 0xFCFCFC);
        expect(pixel(x, y - 42), i == selected ? 0x387AFF : 0xFCFCFC);
        expect(pixel(x, y + 46), 0xFCFCFC);
      }
    }
  });

  testWidgets('Calendar handles both row edges and controlled selection', (
    tester,
  ) async {
    final changes = <Color>[];
    Widget palette(Color? value) =>
        OneUiSwatchPalette.calendar(value: value, onChanged: changes.add);
    await _show(tester, palette(null));
    ui.Tristate selected(int index) => tester
        .getSemantics(cells.at(index))
        .getSemanticsData()
        .flagsCollection
        .isSelected;
    expect(selected(0), ui.Tristate.isFalse);
    final edge = tester.getTopLeft(surface) + const Offset(22, 40);
    await tester.tapAt(edge - const Offset(0, 1));
    await tester.tapAt(edge + const Offset(0, 1));
    await tester.pumpAndSettle();
    expect(changes, [colors.first, colors[6]]);
    expect(selected(6), ui.Tristate.isFalse);
    await _show(tester, palette(colors[6]));
    expect(selected(6), ui.Tristate.isTrue);
    await _show(tester, palette(colors.first));
    expect(selected(0), ui.Tristate.isTrue);
    expect(selected(6), ui.Tristate.isFalse);
    await _show(tester, palette(null));
    expect(selected(0), ui.Tristate.isFalse);
  });

  testWidgets('custom Calendar colors wrap in RTL and retain alpha', (
    tester,
  ) async {
    const custom = [Color(0x70123456), Color(0x00000000), Color(0xFFFFFFFF)];
    final changes = <Color>[];
    await _show(
      tester,
      OneUiSwatchPalette.calendar(
        colors: custom,
        value: custom.last,
        onChanged: changes.add,
        semanticLabelFor: (color) => 'Color ${custom.indexOf(color)}',
      ),
      width: 94,
      direction: TextDirection.rtl,
    );
    expect(tester.getSize(surface), const Size(94, 80));
    final first = tester.getCenter(find.bySemanticsLabel('Color 0'));
    expect(tester.getCenter(cells.at(1)) - first, const Offset(-44, 0));
    expect(tester.getCenter(cells.at(2)) - first, const Offset(0, 40));
    await tester.tapAt(first);
    await tester.pumpAndSettle();
    expect(changes, [custom.first]);
    await _show(
      tester,
      const OneUiSwatchPalette.calendar(
        colors: custom,
        value: null,
        onChanged: null,
      ),
      width: 36,
    );
    expect(tester.getSize(surface), const Size(36, 120));
    final node = tester.getSemantics(cells.first).getSemanticsData();
    expect(node.label, '#70123456');
    expect(node.hasAction(ui.SemanticsAction.tap), isFalse);
    expect(node.flagsCollection.isEnabled, ui.Tristate.isFalse);
  });
}
