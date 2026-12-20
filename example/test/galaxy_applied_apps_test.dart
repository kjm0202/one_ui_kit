import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_screen.dart';

const _key = ValueKey('control');

Future<void> _show(WidgetTester t, Widget child, bool dark) => t.pumpWidget(
  OneUiApp(
    themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: Center(
        child: RepaintBoundary(key: _key, child: child),
      ),
    ),
  ),
);

// Sample the same 3 px/dp raster as the S25. Coordinates are local dp.
Future<int> _rgba(WidgetTester t, double x, double y) async {
  final box = t.renderObject<RenderRepaintBoundary>(find.byKey(_key));
  return (await t.runAsync(() async {
    final image = box.toImageSync(pixelRatio: 3);
    try {
      final data = await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      return data!.getUint32(
        4 * ((y * 3).floor() * image.width + (x * 3).floor()),
      );
    } finally {
      image.dispose();
    }
  }))!;
}

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'Messages orc_fab_ic_add at 28dp in a 56dp circle, dark=$dark',
      (t) async {
        await _show(t, GalaxyComposeButton.messages(onPressed: () {}), dark);
        expect(t.getSize(find.byKey(_key)), const Size.square(56));
        expect(await _rgba(t, 28, 10), dark ? 0x3a3a3dff : 0xfcfcffff);
        expect(await _rgba(t, 37, 35.5), dark ? 0xfafaffff : 0x010102ff);
      },
    );
    testWidgets(
      'Notes ic_fab preserves both gradient endpoints in RTL, dark=$dark',
      (t) async {
        await _show(t, GalaxyComposeButton.notes(onPressed: () {}), dark);
        expect(t.getSize(find.byKey(_key)), const Size.square(56));
        expect(await _rgba(t, 28, 10), dark ? 0x3a3a3aff : 0xfcfcfcff);
        expect(await _rgba(t, 24, 19), 0xff4343ff);
        expect(await _rgba(t, 24, 36.5), 0xdd0000ff);
      },
    );
  }
}
