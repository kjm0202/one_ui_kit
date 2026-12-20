import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import 'fixtures/samsung_sections.dart';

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

Future<void> _expectSections(
  WidgetTester tester,
  OneUiIconData icon,
  TextDirection direction,
) async {
  await tester.pumpWidget(_host(OneUiIcon(icon), direction: direction));
  // Integrate the full area of one physical pixel. A single sample at
  // the edge of Messages' filter rounds differently in CanvasKit.
  const n = iconSamples;
  final image = await _pixels(tester, samples: n);
  expect((image.width, image.height), (72 * n, 72 * n));
  for (final (axis, line, start, end, ink, center) in samsungSections[icon]!) {
    var area = 0.0;
    var moment = 0.0;
    for (var i = start * n; i < end * n; i++) {
      for (var j = line * n; j < (line + 1) * n; j++) {
        final (x, y) = axis == Axis.horizontal ? (i, j) : (j, i);
        final opacity = _pixel(image, x, y).a / (n * n);
        area += opacity;
        moment += ((i + .5) / n) * opacity;
      }
    }
    final reason = '${icon.name} $direction $axis $line';
    expect(area, closeTo(ink, .25), reason: reason);
    expect(moment / area, closeTo(center, .2), reason: reason);
  }
}

void main() {
  testWidgets('Samsung widget glyphs preserve their 3x ink coverage', (
    tester,
  ) async {
    expect(samsungInkArea, hasLength(13));
    for (final MapEntry(key: icon, value: area) in samsungInkArea.entries) {
      await tester.pumpWidget(_host(OneUiIcon(icon)));
      final image = await _pixels(tester, samples: iconSamples);
      var alpha = 0;
      for (var i = 3; i < image.bytes.lengthInBytes; i += 4) {
        alpha += image.bytes.getUint8(i);
      }
      final ink = alpha / (255 * iconSamples * iconSamples);
      expect(ink, closeTo(area, area * .01), reason: icon.name);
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
      expect(samsungSections, hasLength(12));
      expect(samsungSections.values.expand((v) => v), hasLength(47));
      for (final direction in TextDirection.values) {
        for (final icon in samsungSections.keys) {
          if (icon == OneUiAppTabIcons.timer) continue;
          await _expectSections(tester, icon, direction);
        }
      }
    },
  );

  testWidgets('Timer walls and sand follow the unselected APK vector', (
    tester,
  ) async {
    expect(samsungSections[OneUiAppTabIcons.timer], hasLength(10));
    for (final direction in TextDirection.values) {
      await _expectSections(tester, OneUiAppTabIcons.timer, direction);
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
