import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _shot = ValueKey('wheel-render');

Future<ByteData> _pixels(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_shot),
  );
  return (await tester.runAsync(() async {
    final image = boundary.toImageSync();
    try {
      return (await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      ))!;
    } finally {
      image.dispose();
    }
  }))!;
}

void main() {
  testWidgets('flat wheel keeps row dimensions and caller opacity at rest', (
    tester,
  ) async {
    Widget wheel(OneUiWheelPickerStyle style) => Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(
          key: _shot,
          child: SizedBox(
            width: 180,
            child: OneUiWheelPicker(
              items: const ['8', '8', '8'],
              initialIndex: 1,
              itemExtent: 74,
              height: 222,
              style: style,
              selectedTextStyle: const TextStyle(
                color: Color(0xFFFFFFFF),
                fontSize: 36,
                height: 1,
              ),
              unselectedTextStyle: const TextStyle(color: Color(0x33FFFFFF)),
            ),
          ),
        ),
      ),
    );

    await tester.pumpWidget(wheel(OneUiWheelPickerStyle.flat));
    final view = find.byType(ListWheelScrollView);
    expect(
      tester.widget<ListWheelScrollView>(view).overAndUnderCenterOpacity,
      1,
    );
    final image = await _pixels(tester);
    final rows = <Rect>[];
    for (var index = 0; index < 3; index++) {
      var left = 180;
      var top = 222;
      var right = 0;
      var bottom = 0;
      var peak = 0;
      for (var y = index * 74; y < (index + 1) * 74; y++) {
        for (var x = 0; x < 180; x++) {
          final alpha = image.getUint8((y * 180 + x) * 4 + 3);
          if (alpha > peak) peak = alpha;
          if (alpha < (index == 1 ? 128 : 26)) continue;
          if (x < left) left = x;
          if (y < top) top = y;
          if (x + 1 > right) right = x + 1;
          if (y + 1 > bottom) bottom = y + 1;
        }
      }
      rows.add(
        Rect.fromLTRB(
          left.toDouble(),
          top.toDouble(),
          right.toDouble(),
          bottom.toDouble(),
        ),
      );
      expect(peak, closeTo(index == 1 ? 255 : 51, 1));
    }
    expect(rows.first.width, closeTo(rows[1].width, 1));
    expect(rows.last.width, closeTo(rows[1].width, 1));
    expect(rows.first.height, closeTo(rows[1].height, 1));
    expect(rows.last.height, closeTo(rows[1].height, 1));
    expect(rows[1].center.dy - rows.first.center.dy, closeTo(74, 1));
    expect(rows.last.center.dy - rows[1].center.dy, closeTo(74, 1));

    await tester.pumpWidget(wheel(OneUiWheelPickerStyle.cylindrical));
    final defaultWheel = tester.widget<ListWheelScrollView>(view);
    expect(defaultWheel.diameterRatio, 2.5);
    expect(defaultWheel.perspective, .001);
    expect(defaultWheel.overAndUnderCenterOpacity, .5);
  });
}
