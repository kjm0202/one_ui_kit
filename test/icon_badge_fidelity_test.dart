import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _captureKey = ValueKey('icon-capture');
const _sampleIcon = OneUiIconData(name: 'sample', paths: ['M3 3 H21 V21 H3 Z']);

Widget _host(
  Widget child, {
  TextDirection direction = TextDirection.ltr,
  bool dark = false,
  bool highContrast = false,
  bool reduceMotion = false,
}) => Directionality(
  textDirection: direction,
  child: MediaQuery(
    data: MediaQueryData(
      highContrast: highContrast,
      disableAnimations: reduceMotion,
    ),
    child: OneUiTheme(
      data: dark ? OneUiThemeData.dark() : OneUiThemeData.light(),
      child: Center(
        child: RepaintBoundary(key: _captureKey, child: child),
      ),
    ),
  ),
);

Future<({ByteData bytes, int width, int height})> _pixels(
  WidgetTester tester, {
  int samples = 1,
}) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_captureKey),
  );
  return (await tester.runAsync(() async {
    final image = boundary.toImageSync(pixelRatio: 3.0 * samples);
    try {
      return (
        bytes: (await image.toByteData(
          format: ui.ImageByteFormat.rawStraightRgba,
        ))!,
        width: image.width,
        height: image.height,
      );
    } finally {
      image.dispose();
    }
  }))!;
}

Color _pixel(({ByteData bytes, int width, int height}) image, int x, int y) {
  final index = (y * image.width + x) * 4;
  return Color.fromARGB(
    image.bytes.getUint8(index + 3),
    image.bytes.getUint8(index),
    image.bytes.getUint8(index + 1),
    image.bytes.getUint8(index + 2),
  );
}

void main() {
  testWidgets('Samsung widget glyphs preserve their 3x ink coverage', (
    tester,
  ) async {
    // The source viewports are scaled to the same 72 px square as the gallery.
    // A small tolerance accounts for engine-specific edge antialiasing.
    const samples = [
      (OneUiIcons.check, 344),
      (OneUiIcons.chevronDown, 331),
      (OneUiIcons.chevronUp, 332),
      // CanvasKit and Skwasm quantize the long diagonals differently from Skia.
      (OneUiIcons.chevronRight, kIsWeb ? 354 : 335),
      (OneUiIcons.menu, 614),
      (OneUiIcons.person, 1151),
      (OneUiIcons.refresh, 740),
      (OneUiIcons.locationOutline, 937),
      (OneUiIcons.lightMode, 809),
      (OneUiIcons.darkMode, 733),
      (OneUiIcons.privacy, 1037),
      (OneUiIcons.power, 497),
      (OneUiIcons.cloud, 1879),
    ];
    for (final (icon, area) in samples) {
      await tester.pumpWidget(_host(OneUiIcon(icon)));
      final image = await _pixels(tester);
      var ink = 0.0;
      for (var i = 3; i < image.bytes.lengthInBytes; i += 4) {
        ink += image.bytes.getUint8(i) / 255;
      }
      expect(ink, closeTo(area, area * .03), reason: icon.name);
    }
    await tester.pumpWidget(_host(const OneUiIcon(OneUiIcons.addFilled)));
    final add = await _pixels(tester);
    expect(_pixel(add, 36, 36).a, 0);
    expect(_pixel(add, 23, 23).a, 1);
  });

  testWidgets('SESL optical offsets mirror inside the 24 dp action slot', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      final rtl = direction == TextDirection.rtl;
      for (final (icon, left, right) in [
        (OneUiIcons.back, 6.212, 15.788),
        (OneUiIcons.moreVert, 10.1, 13.1),
        (OneUiIcons.add, 2.875, 21.125),
        (OneUiIcons.close, 4.75, 19.25),
        (OneUiIcons.search, 3.5, 20.925),
        (OneUiIcons.searchCompact, 3.5, 20.925),
        (OneUiIcons.copy, 2.0, 21.0),
        (OneUiIcons.paste, 3.0, 21.0),
        (OneUiIcons.cut, 2.0, 23.0),
        (OneUiIcons.share, 3.1, 21.0),
        (OneUiIcons.info, 8 / 3, 64 / 3),
      ]) {
        await tester.pumpWidget(_host(OneUiIcon(icon), direction: direction));
        final image = await _pixels(tester);
        final occupied = [
          for (var x = 0; x < image.width; x++)
            if (Iterable.generate(image.height)
                .any((y) => _pixel(image, x, y).a >= .5))
              x,
        ];
        final mirror =
            rtl &&
            const [
              OneUiIcons.back,
              OneUiIcons.moreVert,
              OneUiIcons.copy,
              OneUiIcons.paste,
              OneUiIcons.cut,
            ].contains(icon);
        final reason = '${icon.name} $direction';
        expect(
          occupied.first,
          closeTo(3 * (mirror ? 24 - right : left), .7),
          reason: reason,
        );
        expect(
          occupied.last + 1,
          closeTo(3 * (mirror ? 24 - left : right), .7),
          reason: reason,
        );
      }
    }
  });

  testWidgets(
    'Clock, Messages and My Files icons retain S25 geometry in both directions',
    (tester) async {
      // S25 icons at 3px/dp. Each sample measures ink coverage and its
      // centroid on a row or column of the icon, relative to its 24dp slot.
      final samples = {
        OneUiAppTabIcons.alarm: [
          (Axis.horizontal, 14, 0, 18, 5.93, 15.02),
          (Axis.horizontal, 30, 28, 45, 4.52, 35.41),
          (Axis.horizontal, 37, 8, 22, 4.49, 13.50),
          (Axis.vertical, 40, 22, 42, 4.50, 36.27),
        ],
        OneUiAppTabIcons.alarmSelected: [
          (Axis.horizontal, 37, 8, 22, 10.74, 16.61),
          (Axis.horizontal, 59, 15, 31, 12.08, 23.56),
        ],
        OneUiAppTabIcons.worldClock: [
          (Axis.horizontal, 29, 20, 33, 4.57, 27.37),
          (Axis.horizontal, 46, 35, 45, 4.56, 38.31),
          (Axis.horizontal, 61, 10, 38, 8.15, 33.70),
        ],
        OneUiAppTabIcons.worldClockSelected: [
          (Axis.horizontal, 31, 27, 46, 14.30, 35.99),
          (Axis.horizontal, 47, 39, 65, 15.42, 50.31),
          (Axis.vertical, 20, 23, 41, 13.57, 30.70),
        ],
        OneUiAppTabIcons.stopwatch: [
          (Axis.horizontal, 11, 20, 48, 22.09, 35.99),
          (Axis.horizontal, 24, 45, 62, 13.12, 51.86),
          (Axis.vertical, 35, 24, 41, 12.48, 32.87),
        ],
        OneUiIcons.timeZoneConverter: [
          (Axis.horizontal, 22, 0, 20, 4.50, 12.00),
          (Axis.horizontal, 22, 32, 61, 4.51, 48.00),
          (Axis.vertical, 29, 0, 20, 4.51, 12.50),
          (Axis.vertical, 29, 20, 35, 4.50, 31.72),
          (Axis.vertical, 34, 35, 50, 4.51, 40.30),
          (Axis.vertical, 34, 50, 72, 4.52, 59.48),
        ],
        OneUiIcons.conversationFilter: [
          (Axis.horizontal, 17, 0, 52, 46.20, 26.14),
          (Axis.horizontal, 37, 0, 30, 22.97, 14.62),
          (Axis.horizontal, 56, 0, 30, 23.13, 14.61),
        ],
        OneUiIcons.toolbarSearch: [
          (Axis.horizontal, 31, 0, 23, 4.62, 12.13),
          (Axis.horizontal, 31, 37, 66, 4.64, 50.39),
          (Axis.horizontal, 56, 45, 66, 6.49, 56.50),
        ],
        // The slot offset belongs to the toolbar, not the vector.
        OneUiIcons.toolbarMore: [
          (Axis.horizontal, 17, 17, 54, 8.86, 36.00),
          (Axis.horizontal, 36, 17, 54, 8.79, 36.00),
          (Axis.horizontal, 54, 17, 54, 8.87, 36.00),
        ],
        OneUiIcons.searchCompact: [
          (Axis.horizontal, 31, 0, 22, 4.54, 12.75),
          (Axis.horizontal, 61, 49, 68, 4.07, 60.45),
          (Axis.vertical, 31, 4, 21, 4.50, 12.72),
        ],
        OneUiIcons.searchVoice: [
          (Axis.horizontal, 18, 10, 62, 19.81, 36.00),
          (Axis.horizontal, 33, 8, 24, 4.54, 17.96),
          (Axis.horizontal, 61, 15, 57, 29.51, 35.99),
          (Axis.vertical, 36, 43, 56, 4.53, 50.91),
        ],
      };
      for (final direction in TextDirection.values) {
        for (final MapEntry(key: icon, value: lines) in samples.entries) {
          await tester.pumpWidget(_host(OneUiIcon(icon), direction: direction));
          // Integrate each 3x reference pixel over a 4×4 grid. A single
          // native sample at the edge of Messages' filter rounds differently
          // in CanvasKit. This keeps the same rows, columns and tolerances.
          const samples = 4;
          final image = await _pixels(tester, samples: samples);
          expect((image.width, image.height), (72 * samples, 72 * samples));
          for (final (axis, line, start, end, ink, center) in lines) {
            var area = 0.0;
            var moment = 0.0;
            for (var i = start * samples; i < end * samples; i++) {
              for (var j = line * samples; j < (line + 1) * samples; j++) {
                final (x, y) = axis == Axis.horizontal ? (i, j) : (j, i);
                final opacity = _pixel(image, x, y).a / (samples * samples);
                area += opacity;
                moment += ((i + .5) / samples) * opacity;
              }
            }
            final reason = '${icon.name} $direction $axis $line';
            expect(area, closeTo(ink, .45), reason: reason);
            expect(moment / area, closeTo(center, .4), reason: reason);
          }
        }
      }
    },
  );

  testWidgets('unselected Timer sides follow the S25 outline at 3px per dp', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const OneUiIcon(OneUiAppTabIcons.timer)));
    final image = await _pixels(tester);
    expect((image.width, image.height), (72, 72));

    // Centroids from the unselected timer in the S25 Stopwatch capture.
    const leftOutline = {
      23: 21.39,
      26: 22.82,
      29: 25.66,
      32: 29.34,
      35: 31.94,
      38: 30.36,
      41: 27.01,
    };
    for (final MapEntry(key: y, value: measuredX) in leftOutline.entries) {
      var area = 0.0;
      var moment = 0.0;
      for (var x = 16; x < 35; x++) {
        final opacity = _pixel(image, x, y).a;
        area += opacity;
        moment += (x + .5) * opacity;
      }
      expect(area, greaterThan(4), reason: 'outline at row $y');
      expect(moment / area, closeTo(measuredX, .45), reason: 'row $y');
    }

    // The S25 wall broadens above the waist, and the sand reaches both edges.
    const coverage = [
      (31, 16, 35, 7.89),
      (48, 27, 45, 14.60),
      (50, 27, 45, 16.52),
    ];
    for (final (y, start, end, expected) in coverage) {
      var area = 0.0;
      for (var x = start; x < end; x++) {
        area += _pixel(image, x, y).a;
      }
      expect(area, closeTo(expected, .55), reason: 'coverage at row $y');
    }
  });

  testWidgets('inherited Flutter opacity dims the composited dark glyph', (
    tester,
  ) async {
    const icon = OneUiIcon(_sampleIcon);
    const flutterTheme = IconThemeData(opacity: .4);
    final foreground = OneUiThemeData.dark().colorScheme.onSurface;

    await tester.pumpWidget(
      _host(const IconTheme(data: flutterTheme, child: icon), dark: true),
    );
    final dimmed = _pixel(await _pixels(tester), 36, 36);
    expect(dimmed.a, closeTo(.4, .005));
    expect(dimmed.r, closeTo(foreground.r, .015));
    expect(dimmed.g, closeTo(foreground.g, .015));
    expect(dimmed.b, closeTo(foreground.b, .015));

    await tester.pumpWidget(
      _host(
        const IconTheme(
          data: flutterTheme,
          child: OneUiIconTheme(
            data: OneUiIconThemeData(opacity: .65),
            child: OneUiIcon(_sampleIcon, color: Color(0x80EEDDBB)),
          ),
        ),
        dark: true,
      ),
    );
    final overridden = _pixel(await _pixels(tester), 36, 36);
    expect(overridden.a, closeTo(.65 * 128 / 255, .005));
    expect(overridden.r, closeTo(238 / 255, .015));
    expect(overridden.g, closeTo(221 / 255, .015));
    expect(overridden.b, closeTo(187 / 255, .02));
  });

  testWidgets('disclosure obeys ambient dimming and has one explicit label', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    const widget = IconTheme(
      data: IconThemeData(opacity: .5),
      child: OneUiChevron(semanticLabel: 'Details'),
    );
    await tester.pumpWidget(_host(widget, dark: true));
    expect(find.semantics.byLabel('Details'), findsOneWidget);
    expect(find.semantics.byLabel('chevronRight'), findsNothing);
    final image = await _pixels(tester);
    expect((image.width, image.height), (48, 48));
    var largestAlpha = 0.0;
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final alpha = _pixel(image, x, y).a;
        if (alpha > largestAlpha) largestAlpha = alpha;
      }
    }
    expect(largestAlpha, closeTo(.5, .005));
    semantics.dispose();
  });

  testWidgets('capped count keeps its trailing plus in RTL', (tester) async {
    final semantics = tester.ensureSemantics();

    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        _host(const OneUiBadge(count: 143), direction: direction),
      );
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: find.text('99+'), matching: find.byType(RichText)),
      );
      final digits = paragraph.getBoxesForSelection(
        const TextSelection(baseOffset: 0, extentOffset: 2),
      );
      final plus = paragraph.getBoxesForSelection(
        const TextSelection(baseOffset: 2, extentOffset: 3),
      );
      expect(plus.single.left, greaterThanOrEqualTo(digits.single.right));
      expect(find.semantics.byLabel('143'), findsOneWidget);
      expect(find.semantics.byLabel('99+'), findsNothing);
    }

    const label = 'جديد';
    await tester.pumpWidget(
      _host(const OneUiBadge(label: label), direction: TextDirection.rtl),
    );
    expect(
      tester.widget<Text>(find.text(label)).textDirection,
      TextDirection.rtl,
    );
    expect(find.semantics.byLabel(label), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('high-contrast badge text meets 4.5:1 on standard surfaces', (
    tester,
  ) async {
    for (final dark in [false, true]) {
      for (final fill in [
        const Color(0xFFF55429),
        const Color(0xFF2B2540),
        const Color(0x70F55429),
      ]) {
        await tester.pumpWidget(
          _host(
            OneUiBadge(count: 12, backgroundColor: fill),
            dark: dark,
            highContrast: true,
          ),
        );
        final color = tester.widget<Text>(find.text('12')).style!.color!;
        final theme = dark ? OneUiThemeData.dark() : OneUiThemeData.light();
        final effectiveFill = Color.alphaBlend(
          fill,
          theme.colorScheme.background,
        );
        final luminance = effectiveFill.computeLuminance();
        final foreground = color.computeLuminance();
        final ratio = (luminance > foreground)
            ? (luminance + .05) / (foreground + .05)
            : (foreground + .05) / (luminance + .05);
        expect(ratio, greaterThanOrEqualTo(4.5), reason: '$fill on $dark');
      }
    }
  });

  testWidgets(
    'badge scale reverses from the presented width on the same anchor',
    (tester) async {
      const childKey = ValueKey('icon-target');
      const badgeOffset = Offset(2, -1);

      Widget badge(bool visible, {bool reduceMotion = false}) => _host(
        OneUiBadge(
          offset: badgeOffset,
          isVisible: visible,
          child: const SizedBox.square(key: childKey, dimension: 24),
        ),
        direction: TextDirection.rtl,
        reduceMotion: reduceMotion,
      );

      final dot = find.descendant(
        of: find.byType(OneUiBadge),
        matching: find.byType(DecoratedBox),
      );
      await tester.pumpWidget(badge(true));
      final initial = tester.getRect(dot);
      expect(initial.left, tester.getTopLeft(find.byKey(childKey)).dx - 2);
      expect(initial.width, 6);

      await tester.pumpWidget(badge(false));
      await tester.pump(const Duration(milliseconds: 50));
      final halfway = tester.getRect(dot);
      expect(halfway.width, allOf(greaterThan(0), lessThan(6)));
      expect(halfway.center, initial.center);

      await tester.pumpWidget(badge(true));
      expect(tester.getRect(dot).width, closeTo(halfway.width, .001));
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.getRect(dot).width, greaterThan(halfway.width));
      await tester.pumpAndSettle();
      expect(tester.getRect(dot), initial);

      await tester.pumpWidget(badge(false, reduceMotion: true));
      expect(tester.getRect(dot).width, 0);
      await tester.pumpWidget(badge(true, reduceMotion: true));
      expect(tester.getRect(dot), initial);
    },
  );

  testWidgets('dot and capped-count pill have round painted ends', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const OneUiBadge(dotSize: 11), dark: true));
    final dot = await _pixels(tester);
    expect((dot.width, dot.height), (33, 33));
    expect(_pixel(dot, 0, 0).a, 0);
    expect(_pixel(dot, 1, 16).a, greaterThan(.9));
    expect(_pixel(dot, 16, 1).a, greaterThan(.9));

    await tester.pumpWidget(_host(const OneUiBadge(count: 143), dark: true));
    final pill = await _pixels(tester);
    expect(pill.height, 51);
    expect(pill.width, greaterThan(pill.height));
    expect(_pixel(pill, 0, 0).a, 0);
    expect(_pixel(pill, pill.width - 1, 0).a, 0);
    expect(_pixel(pill, 1, pill.height ~/ 2).a, greaterThan(.9));
    expect(_pixel(pill, pill.width - 2, pill.height ~/ 2).a, greaterThan(.9));
    expect(_pixel(pill, pill.width ~/ 2, 1).a, greaterThan(.9));
  });

  testWidgets(
    'cancelling a press through an interrupted badge clears the press',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final presses = <String>[];
      Widget badge(bool visible) => _host(
        OneUiBadge(
          isVisible: visible,
          count: 7,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => presses.add('down'),
            onTap: () => presses.add('tap'),
            onTapCancel: () => presses.add('cancel'),
            child: const SizedBox.square(dimension: 48),
          ),
        ),
        direction: TextDirection.rtl,
      );

      await tester.pumpWidget(badge(true));
      final overlay = find.descendant(
        of: find.byType(OneUiBadge),
        matching: find.byType(DecoratedBox),
      );
      final hit = tester.getCenter(overlay);
      expect(find.semantics.byLabel('7'), findsOneWidget);
      final firstPress = await tester.startGesture(hit);
      await tester.pump(const Duration(milliseconds: 110));
      expect(presses, ['down']);

      await tester.pumpWidget(badge(false));
      await tester.pump(const Duration(milliseconds: 55));
      expect(find.semantics.byLabel('7'), findsNothing);
      final interruptedWidth = tester.getRect(overlay).width;
      await firstPress.cancel();
      expect(presses, ['down', 'cancel']);

      await tester.pumpWidget(badge(true));
      expect(tester.getRect(overlay).width, closeTo(interruptedWidth, .001));
      expect(find.semantics.byLabel('7'), findsOneWidget);
      await tester.tapAt(hit);
      expect(presses, ['down', 'cancel', 'down', 'tap']);
      await tester.pumpAndSettle();
      semantics.dispose();
    },
  );
}
