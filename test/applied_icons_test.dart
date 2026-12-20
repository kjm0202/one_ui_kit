import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import 'fixtures/applied_icon_ink.dart';

void main() {
  test(
    'The Notes adaptive mask keeps the middle 26 of 39 foreground units',
    () {
      const mic = OneUiIcons.micOutline;
      expect(mic.strokeWidth, closeTo(1.125 * 24 / 26, 1e-6));
      final base = mic.parsedPaths.single.computeMetrics().first;
      final start = base.getTangentForOffset(0)!.position;
      expect(start.dx, closeTo((21.1759 - 6.5) * 24 / 26, 1e-5));
      expect(start.dy, closeTo((25.2684 - 6.5) * 24 / 26, 1e-5));
    },
  );

  test('The zoom companion removes only the vertical bar', () {
    final plus = OneUiIcons.zoomIn.parsedPaths.single;
    final minus = OneUiIcons.zoomOut.parsedPaths.single;
    expect(minus.getBounds(), plus.getBounds());
    for (final point in [
      const Offset(10.4, 10.4),
      const Offset(12.4, 10.4),
      const Offset(18, 18),
    ]) {
      expect(plus.contains(point), isTrue);
      expect(minus.contains(point), isTrue);
    }
    expect(plus.contains(const Offset(10.4, 8.4)), isTrue);
    expect(minus.contains(const Offset(10.4, 8.4)), isFalse);
  });

  testWidgets('App glyphs preserve their native ink within the display slot', (
    tester,
  ) async {
    expect(samsungIconInk, hasLength(51));
    for (final MapEntry(key: icon, value: reference)
        in samsungIconInk.entries) {
      final (dp, l, t, r, b, alphaSum) = reference;
      expect(icon.matchTextDirection, isFalse, reason: icon.name);
      await tester.pumpWidget(
        Center(
          child: OneUiIcon(
            icon,
            size: dp.toDouble(),
            color: const Color(0xff000000),
          ),
        ),
      );
      final painter = tester
          .widget<CustomPaint>(find.byType(CustomPaint))
          .painter!;
      final edge = dp * 3;
      final bytes = await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        painter.paint(Canvas(recorder)..scale(3), Size.square(dp.toDouble()));
        final picture = recorder.endRecording();
        final image = await picture.toImage(edge, edge);
        try {
          return await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        } finally {
          image.dispose();
          picture.dispose();
        }
      });
      var left = edge, top = edge, right = 0, bottom = 0, total = 0;
      for (var y = 0; y < edge; y++) {
        for (var x = 0; x < edge; x++) {
          final alpha = bytes!.getUint8((y * edge + x) * 4 + 3);
          total += alpha;
          if (alpha < 128) continue;
          if (x < left) left = x;
          if (y < top) top = y;
          if (x >= right) right = x + 1;
          if (y >= bottom) bottom = y + 1;
        }
      }
      // Binary pixel counts can shift by a whole row when a renderer rounds
      // 0.5 differently. Keep a physical boundary check and integrate coverage.
      expect(left, closeTo(l, 1), reason: icon.name);
      expect(top, closeTo(t, 1), reason: icon.name);
      expect(right, closeTo(r, 1), reason: icon.name);
      expect(bottom, closeTo(b, 1), reason: icon.name);
      expect(
        total,
        closeTo(
          alphaSum,
          alphaSum * (samsungBitmapIcons.contains(icon) ? .03 : .025),
        ),
        reason: icon.name,
      );
    }
  });

  testWidgets('Changing the pSIM profile repaints even with a shared tint', (
    tester,
  ) async {
    Future<CustomPainter> marker(int sim) async {
      await tester.pumpWidget(
        Center(
          child: OneUiMessageSimIcon(sim: sim, color: const Color(0xff123456)),
        ),
      );
      final paint = find.byType(CustomPaint);
      expect(tester.getSize(paint), const Size.square(16));
      return tester.widget<CustomPaint>(paint).painter!;
    }

    final personal = await marker(1);
    final work = await marker(2);
    expect(work.shouldRepaint(personal), isTrue);
    expect((await marker(2)).shouldRepaint(work), isFalse);
  });
}
