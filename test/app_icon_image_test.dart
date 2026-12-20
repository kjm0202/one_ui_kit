import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

// An 8x8 PNG with red left corners, blue right corners and a transparent
// 4x4 center. A second mask, tint or background changes these pixels.
final _artwork = MemoryImage(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAYAAADED76LAAAAHklEQVR4nGP4z8Dw'
    'Hxmjcf9jiOBUwIAB6K+AbF8AACKXX6EqcO0xAAAAAElFTkSuQmCC',
  ),
);
const _screen = ValueKey('screen');

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(const SizedBox.shrink());
  final context = tester.element(find.byType(SizedBox));
  await tester.runAsync(() => precacheImage(_artwork, context));
  await tester.pumpWidget(
    OneUiApp(
      home: RepaintBoundary(
        key: _screen,
        child: Center(child: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _expectArtwork(WidgetTester tester, List<Rect> bounds) async {
  final screen = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_screen),
  );
  final frame = screen.toImageSync();
  try {
    final bytes = await tester.runAsync(
      () => frame.toByteData(format: ui.ImageByteFormat.rawRgba),
    );
    int pixel(Offset p) =>
        bytes!.getUint32((p.dy.floor() * frame.width + p.dx.floor()) * 4);
    for (final rect in bounds) {
      expect(pixel(rect.topLeft + const Offset(1, 1)), 0xff0000ff);
      expect(pixel(rect.topRight + const Offset(-2, 1)), 0x0000ffff);
      // The surface behind the transparent center must match its surroundings.
      expect(pixel(rect.center), pixel(rect.centerRight + const Offset(3, 0)));
    }
  } finally {
    frame.dispose();
  }
}

void main() {
  testWidgets('launcher artwork keeps its colors, corners and tap target', (
    tester,
  ) async {
    var taps = 0;
    await _pump(
      tester,
      OneUiAppIcon.image(
        image: _artwork,
        semanticsLabel: 'Camera',
        onTap: () => taps++,
      ),
    );
    final image = find.image(_artwork);
    expect(tester.getSize(image), const Size.square(74));
    await _expectArtwork(tester, [tester.getRect(image)]);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Camera')),
      isSemantics(isButton: true, isImage: false, hasTapAction: true),
    );
    await tester.tap(image);
    expect(taps, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('a trailing badge follows the constrained square artwork', (
    tester,
  ) async {
    const badge = ValueKey('badge');
    await _pump(
      tester,
      SizedBox(
        width: 40,
        height: 64,
        child: OneUiAppIcon.image(
          image: _artwork,
          semanticsLabel: 'Mail',
          badge: const SizedBox.square(key: badge, dimension: 10),
        ),
      ),
    );
    final image = tester.getRect(find.image(_artwork));
    expect(image.size, const Size.square(40));
    expect(image.center, tester.getCenter(find.byType(OneUiAppIcon)));
    expect(tester.getTopRight(find.byKey(badge)), image.topRight);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Mail')),
      isSemantics(isButton: false, isImage: false, hasTapAction: false),
    );
  });

  testWidgets('grid and list actions keep their full-color artwork', (
    tester,
  ) async {
    final selected = <int>[];
    await _pump(
      tester,
      OneUiPopoutMenu<int>(
        useBlur: false,
        showGridTileCircles: true,
        onSelected: selected.add,
        gridItems: [
          OneUiMenuItem(
            value: 1,
            label: 'Photos',
            selected: true,
            iconImage: _artwork,
          ),
        ],
        listItems: [
          OneUiMenuItem(
            value: 2,
            label: 'Delete',
            destructive: true,
            iconImage: _artwork,
          ),
        ],
      ),
    );
    final images = find.image(_artwork);
    expect(images, findsNWidgets(2));
    expect(tester.getSize(images.first), const Size.square(54));
    expect(tester.getSize(images.last), const Size.square(24));
    await _expectArtwork(tester, [
      tester.getRect(images.first),
      tester.getRect(images.last),
    ]);
    for (final label in ['Photos', 'Delete']) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(
          isButton: true,
          isSelected: label == 'Photos',
          isImage: false,
          hasTapAction: true,
        ),
      );
    }
    await tester.tap(images.first);
    await tester.tap(images.last);
    expect(selected, [1, 2]);
    await tester.pumpAndSettle();
  });

  test('menu items reject simultaneous glyph and image icons', () {
    expect(
      () => OneUiMenuItem(
        value: 1,
        label: 'Share',
        icon: OneUiIcons.share,
        iconImage: _artwork,
      ),
      throwsAssertionError,
    );
  });
}
