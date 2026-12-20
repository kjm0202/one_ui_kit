import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _host(
  Widget child, {
  TextDirection direction = TextDirection.ltr,
  OneUiThemeData? theme,
  IconThemeData? flutterTheme,
  OneUiIconThemeData? iconTheme,
  bool reduceMotion = false,
}) {
  if (iconTheme != null) {
    child = OneUiIconTheme(data: iconTheme, child: child);
  }
  if (flutterTheme != null) {
    child = IconTheme(data: flutterTheme, child: child);
  }
  if (theme != null) {
    child = OneUiTheme(data: theme, child: child);
  }
  return Directionality(
    textDirection: direction,
    child: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Center(child: child),
    ),
  );
}

const _boundary = ValueKey('capture');
const _asymmetric = OneUiIconData(
  name: 'asymmetric',
  paths: ['M 2 3 L 9 3 L 9 19 L 2 19 Z'],
  matchTextDirection: true,
);

Widget _capture(Widget child) => RepaintBoundary(key: _boundary, child: child);

Future<({ByteData bytes, int width, int height})> _pixels(
  WidgetTester tester,
) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_boundary),
  );
  return (await tester.runAsync(() async {
    final image = boundary.toImageSync();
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
  final i = (y * image.width + x) * 4;
  return Color.fromARGB(
    image.bytes.getUint8(i + 3),
    image.bytes.getUint8(i),
    image.bytes.getUint8(i + 1),
    image.bytes.getUint8(i + 2),
  );
}

int _alpha(({ByteData bytes, int width, int height}) image, int x, int y) =>
    image.bytes.getUint8((y * image.width + x) * 4 + 3);

void main() {
  group('SVG path parser and data', () {
    test('absolute M/L/H/V/Z and repeated implicit line commands', () {
      final path = parseOneUiSvgPath('M2 3 12 3 V13 H2 L2 3 Z');
      expect(path.getBounds(), const Rect.fromLTRB(2, 3, 12, 13));
      expect(path.contains(const Offset(7, 8)), isTrue);
      expect(path.computeMetrics().single.isClosed, isTrue);
      expect(path.computeMetrics().single.length, closeTo(40, 0.01));
    });

    test(
      'relative commands, sign delimiters and close resets current point',
      () {
        final path = parseOneUiSvgPath(
          'm2,3 10,0 v10 h-10 l0-10 z m15 0 h5 v5 h-5z',
        );
        expect(path.getBounds(), const Rect.fromLTRB(2, 3, 22, 13));
        expect(path.contains(const Offset(18, 4)), isTrue);
        expect(path.contains(const Offset(15, 4)), isFalse);
        expect(path.computeMetrics().length, 2);
      },
    );

    test('cubic and smooth cubic reflect only cubic predecessor', () {
      final actual = parseOneUiSvgPath('M0 0 C2 6 8 6 10 0 S18-6 20 0');
      final expected = parseOneUiSvgPath('M0 0 C2 6 8 6 10 0 C12-6 18-6 20 0');
      final a = actual.computeMetrics().single;
      final b = expected.computeMetrics().single;
      expect(a.length, closeTo(b.length, 0.001));
      for (var i = 0; i <= 20; i++) {
        expect(
          (a.getTangentForOffset(a.length * i / 20)!.position -
                  b.getTangentForOffset(b.length * i / 20)!.position)
              .distance,
          lessThan(0.001),
        );
      }
      final relative = parseOneUiSvgPath('m0 0 c2 6 8 6 10 0 s8-6 10 0');
      expect(relative.computeMetrics().single.length, closeTo(a.length, 0.001));
      final reset = parseOneUiSvgPath('M0 0 C2 6 8 6 10 0 L12 0 S18-6 20 0');
      final resetExpected = parseOneUiSvgPath(
        'M0 0 C2 6 8 6 10 0 L12 0 C12 0 18-6 20 0',
      );
      expect(
        reset.computeMetrics().single.length,
        closeTo(resetExpected.computeMetrics().single.length, 0.001),
      );
    });

    test('quadratic curves and scientific notation', () {
      final absolute = parseOneUiSvgPath('M1e-5 1E-4 Q5 10 10 0 q5-10 10 0');
      final relative = parseOneUiSvgPath(
        'm.00001 .0001 q4.99999 9.9999 9.99999-.0001 q5-10 10 0',
      );
      expect(absolute.getBounds().left, closeTo(0.00001, 0.00001));
      expect(
        absolute.computeMetrics().single.length,
        closeTo(relative.computeMetrics().single.length, 0.001),
      );
    });

    test('empty, multiple subpaths, winding and invalid tokens', () {
      expect(parseOneUiSvgPath('   ').computeMetrics(), isEmpty);
      final donut = parseOneUiSvgPath('M0 0 H20 V20 H0 Z M5 5 H15 V15 H5 Z')
        ..fillType = PathFillType.evenOdd;
      expect(donut.contains(const Offset(2, 2)), isTrue);
      expect(donut.contains(const Offset(10, 10)), isFalse);
      for (final malformed in [
        'L 2 3',
        'M 2',
        'M 0 0 X 1 2',
        'M 0 0 @ L 1 2',
        'M 0 0 Z 1 2',
        'M 1e999 0',
      ]) {
        expect(
          () => parseOneUiSvgPath(malformed),
          throwsFormatException,
          reason: malformed,
        );
      }
    });

    test('value equality, fill rule and memoized list identity', () {
      const a = OneUiIconData(
        name: 'custom',
        paths: ['M0 0 H4 V4 Z'],
        fillEvenOdd: true,
      );
      final b = OneUiIconData(
        name: 'custom',
        paths: ['M0 0 H4 V4 Z'],
        fillEvenOdd: true,
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.toString(), contains('custom'));
      expect(a.parsedPaths, same(a.parsedPaths));
      expect(a.parsedPaths.single, same(a.parsedPaths.single));
      expect(a.parsedPaths.single.fillType, PathFillType.evenOdd);
      expect(() => a.parsedPaths.clear(), throwsUnsupportedError);
      expect(a, isNot(const OneUiIconData(name: 'custom', paths: [])));
      expect(
        a,
        isNot(
          const OneUiIconData(
            name: 'custom',
            paths: ['M0 0 H4 V4 Z'],
            fillEvenOdd: true,
            strokePathIndices: [0],
          ),
        ),
      );
    });

    test('kit playback discs use transparent play and pause cutouts', () {
      final play = OneUiIcons.playFilled.parsedPaths.single;
      final pause = OneUiIcons.pauseFilled.parsedPaths.single;
      for (final disc in [play, pause]) {
        expect(disc.contains(const Offset(12, 4)), isTrue);
        expect(disc.contains(const Offset(1, 1)), isFalse);
      }
      expect(play.contains(const Offset(12, 12)), isFalse);
      expect(pause.contains(const Offset(12, 12)), isTrue);
      expect(pause.contains(const Offset(10, 12)), isFalse);
      expect(pause.contains(const Offset(14, 12)), isFalse);
    });

    test(
      'all 174 icons have finite, nonempty geometry within their viewboxes',
      () {
        expect(OneUiIcons.all, hasLength(174));
        expect(OneUiIcons.all.map((icon) => icon.name).toSet(), hasLength(174));
        for (final icon in OneUiIcons.all) {
          expect(icon.paths, isNotEmpty, reason: icon.name);
          final parsed = icon.parsedPaths;
          expect(parsed, same(icon.parsedPaths), reason: icon.name);
          expect(parsed, hasLength(icon.paths.length), reason: icon.name);
          Rect? bounds;
          for (final path in parsed) {
            final rect = path.getBounds();
            expect(rect.isFinite, isTrue, reason: icon.name);
            expect(path.computeMetrics(), isNotEmpty, reason: icon.name);
            bounds = bounds?.expandToInclude(rect) ?? rect;
          }
          expect(bounds!.isEmpty, isFalse, reason: icon.name);
          expect(bounds.left, greaterThanOrEqualTo(0), reason: icon.name);
          expect(bounds.top, greaterThanOrEqualTo(0), reason: icon.name);
          expect(
            bounds.right,
            lessThanOrEqualTo(icon.viewBoxWidth),
            reason: icon.name,
          );
          expect(
            bounds.bottom,
            lessThanOrEqualTo(icon.viewBoxHeight),
            reason: icon.name,
          );
          expect(
            icon.strokePathIndices.every((i) => i >= 0 && i < parsed.length),
            isTrue,
            reason: icon.name,
          );
        }
      },
    );
  });

  group('Icon painting and theme', () {
    test('theme copy, equality and interpolation', () {
      const a = OneUiIconThemeData(
        color: Color(0xFFFF0000),
        size: 20,
        opacity: .2,
      );
      const b = OneUiIconThemeData(
        color: Color(0xFF0000FF),
        size: 40,
        opacity: .8,
      );
      expect(a.copyWith(), a);
      expect(a.copyWith().hashCode, a.hashCode);
      expect(a.copyWith(size: 25).size, 25);
      final mid = OneUiIconThemeData.lerp(a, b, .5);
      expect(mid.color, Color.lerp(a.color, b.color, .5));
      expect(mid.size, 30);
      expect(mid.opacity, closeTo(.5, 1e-9));
      expect(OneUiIconThemeData.lerp(a, b, 0), same(a));
      expect(OneUiIconThemeData.lerp(a, b, 1), same(b));
    });

    testWidgets('all catalog icons paint visible pixels in a single gallery', (
      tester,
    ) async {
      const columns = 10;
      const cell = 32;
      final rows = (OneUiIcons.all.length / columns).ceil();
      await tester.pumpWidget(
        _host(
          _capture(
            SizedBox(
              width: columns * cell.toDouble(),
              height: rows * cell.toDouble(),
              child: Wrap(
                children: [
                  for (final icon in OneUiIcons.all)
                    SizedBox.square(
                      dimension: cell.toDouble(),
                      child: Center(child: OneUiIcon(icon)),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final image = await _pixels(tester);
      for (var i = 0; i < OneUiIcons.all.length; i++) {
        final left = (i % columns) * cell;
        final top = (i ~/ columns) * cell;
        var painted = 0;
        for (var y = top; y < top + cell; y++) {
          for (var x = left; x < left + cell; x++) {
            if (_alpha(image, x, y) > 0) painted++;
          }
        }
        expect(painted, greaterThan(8), reason: OneUiIcons.all[i].name);
      }
    });

    testWidgets('size and color resolve explicit, One UI, Flutter and scheme', (
      tester,
    ) async {
      const red = Color(0xFFFF0000);
      const green = Color(0xFF00FF00);
      const blue = Color(0xFF0000FF);
      final dark = OneUiThemeData.dark();
      final cases = [
        (
          icon: const OneUiIcon(_asymmetric, size: 48, color: red),
          one: const OneUiIconThemeData(size: 36, color: green),
          flutter: const IconThemeData(size: 24, color: blue),
          size: 48.0,
          color: red,
        ),
        (
          icon: const OneUiIcon(_asymmetric),
          one: const OneUiIconThemeData(size: 36, color: green),
          flutter: const IconThemeData(size: 24, color: blue),
          size: 36.0,
          color: green,
        ),
        (
          icon: const OneUiIcon(_asymmetric),
          one: null,
          flutter: const IconThemeData(size: 32, color: blue),
          size: 32.0,
          color: blue,
        ),
        (
          icon: const OneUiIcon(_asymmetric),
          one: null,
          flutter: const IconThemeData(size: 30),
          size: 30.0,
          color: dark.colorScheme.onSurface,
        ),
        (
          icon: const OneUiIcon(_asymmetric),
          one: null,
          flutter: null,
          size: 24.0,
          color: dark.colorScheme.onSurface,
        ),
      ];
      for (final c in cases) {
        await tester.pumpWidget(
          _host(
            _capture(c.icon),
            theme: dark,
            iconTheme: c.one,
            flutterTheme: c.flutter,
          ),
        );
        expect(tester.getSize(find.byType(OneUiIcon)), Size.square(c.size));
        final image = await _pixels(tester);
        expect(
          _pixel(image, (c.size * .2).round(), (c.size * .4).round()),
          c.color,
        );
      }
    });

    testWidgets(
      'merge inherits missing fields and opacity affects explicit color',
      (tester) async {
        const red = Color(0xFFFF0000);
        await tester.pumpWidget(
          _host(
            OneUiIconTheme.merge(
              data: const OneUiIconThemeData(size: 30),
              child: Builder(
                builder: (context) {
                  expect(
                    OneUiIconTheme.of(context),
                    const OneUiIconThemeData(color: red, size: 30, opacity: .5),
                  );
                  return _capture(const OneUiIcon(_asymmetric, color: red));
                },
              ),
            ),
            iconTheme: const OneUiIconThemeData(
              color: red,
              size: 20,
              opacity: .5,
            ),
          ),
        );
        expect(tester.getSize(find.byType(OneUiIcon)), const Size.square(30));
        final image = await _pixels(tester);
        expect(_alpha(image, 6, 12), closeTo(128, 1));
      },
    );

    testWidgets('RTL mirroring and explicit direction/flag overrides', (
      tester,
    ) async {
      Future<({ByteData bytes, int width, int height})> paint(
        Widget widget,
        TextDirection direction,
      ) async {
        await tester.pumpWidget(_host(_capture(widget), direction: direction));
        return _pixels(tester);
      }

      final ltr = await paint(const OneUiIcon(_asymmetric), TextDirection.ltr);
      final rtl = await paint(const OneUiIcon(_asymmetric), TextDirection.rtl);
      expect(_alpha(ltr, 5, 10), 255);
      expect(_alpha(ltr, 18, 10), 0);
      expect(_alpha(rtl, 5, 10), 0);
      expect(_alpha(rtl, 18, 10), 255);
      final overridden = await paint(
        const OneUiIcon(_asymmetric, matchTextDirection: false),
        TextDirection.rtl,
      );
      expect(_alpha(overridden, 5, 10), 255);
      final explicit = await paint(
        const OneUiIcon(_asymmetric, textDirection: TextDirection.rtl),
        TextDirection.ltr,
      );
      expect(_alpha(explicit, 18, 10), 255);
      final nonDirectional = await paint(
        const OneUiIcon(
          OneUiIconData(name: 'fixed', paths: ['M2 3 H9 V19 H2 Z']),
        ),
        TextDirection.rtl,
      );
      expect(_alpha(nonDirectional, 5, 10), 255);
    });

    testWidgets('non-square viewbox scales uniformly and is centered', (
      tester,
    ) async {
      const icon = OneUiIconData(
        name: 'rectangle',
        viewBoxWidth: 20,
        viewBoxHeight: 10,
        paths: ['M0 0 H20 V10 H0 Z'],
      );
      await tester.pumpWidget(_host(_capture(const OneUiIcon(icon, size: 40))));
      final image = await _pixels(tester);
      expect(_alpha(image, 20, 5), 0);
      expect(_alpha(image, 1, 11), 255);
      expect(_alpha(image, 38, 29), 255);
      expect(_alpha(image, 20, 35), 0);
    });

    testWidgets('semantic label is exposed only when supplied', (tester) async {
      final semantics = tester.ensureSemantics();

      await tester.pumpWidget(
        _host(const OneUiIcon(OneUiIcons.search, semanticLabel: 'Find')),
      );
      expect(find.semantics.byLabel('Find'), findsOneWidget);
      await tester.pumpWidget(_host(const OneUiIcon(OneUiIcons.search)));
      expect(find.semantics.byLabel('Find'), findsNothing);
      expect(find.semantics.byLabel('search'), findsNothing);
      semantics.dispose();
    });

    testWidgets('calendar retains its sides and bottom outline', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(_capture(const OneUiIcon(OneUiIcons.calendar, size: 48))),
      );
      final image = await _pixels(tester);
      expect(_alpha(image, 9, 28), greaterThan(128));
      expect(_alpha(image, 39, 28), greaterThan(128));
      expect(_alpha(image, 24, 40), greaterThan(128));
      expect(_alpha(image, 24, 36), 0);
    });

    testWidgets('chevron has size 16, variant color and mirrored pixels', (
      tester,
    ) async {
      final theme = OneUiThemeData.dark();
      await tester.pumpWidget(
        _host(_capture(const OneUiChevron()), theme: theme),
      );
      expect(tester.getSize(find.byType(OneUiChevron)), const Size.square(16));
      final ltr = await _pixels(tester);
      await tester.pumpWidget(
        _host(
          _capture(const OneUiChevron()),
          theme: theme,
          direction: TextDirection.rtl,
        ),
      );
      final rtl = await _pixels(tester);
      var difference = 0;
      var reflectedDifference = 0;
      var painted = 0;
      for (var y = 0; y < 16; y++) {
        for (var x = 0; x < 16; x++) {
          final a = _alpha(ltr, x, y);
          difference += (a - _alpha(rtl, x, y)).abs();
          reflectedDifference += (a - _alpha(rtl, 15 - x, y)).abs();
          // At 1x CanvasKit splits this diagonal equally across two pixels.
          if (a >= 128) {
            painted++;
            final pixel = _pixel(ltr, x, y);
            final expected = theme.colorScheme.onSurfaceVariant;
            expect(pixel.r, closeTo(expected.r, .015));
            expect(pixel.g, closeTo(expected.g, .015));
            expect(pixel.b, closeTo(expected.b, .015));
          }
        }
      }
      expect(painted, greaterThanOrEqualTo(20));
      expect(difference, greaterThan(0));
      expect(reflectedDifference, lessThan(difference / 5));
    });
  });

  group('Badge', () {
    testWidgets('standalone dot and accessible custom label', (tester) async {
      final semantics = tester.ensureSemantics();

      await tester.pumpWidget(
        _host(_capture(const OneUiBadge(semanticLabel: 'New item'))),
      );
      expect(tester.getSize(find.byType(OneUiBadge)), const Size.square(6));
      final image = await _pixels(tester);
      expect(_pixel(image, 3, 3), const Color(0xFFE65B17));
      expect(find.semantics.byLabel('New item'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('wrapped dot follows top-end and offset in LTR/RTL', (
      tester,
    ) async {
      const childKey = ValueKey('badge-child');
      const badge = OneUiBadge(
        dotSize: 8,
        offset: Offset(2, -1),
        child: SizedBox(key: childKey, width: 32, height: 24),
      );
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(_host(badge, direction: direction));
        final child = tester.getRect(find.byKey(childKey));
        final dot = tester.getRect(find.byType(DecoratedBox));
        expect(dot.top, child.top - 1);
        expect(dot.size, const Size.square(8));
        if (direction == TextDirection.ltr) {
          expect(dot.right, child.right + 2);
        } else {
          expect(dot.left, child.left - 2);
        }
        expect(tester.getSize(find.byType(OneUiBadge)), child.size);
      }
    });

    testWidgets('count cap, custom labels, text styling and semantics', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();

      for (final c in [(5, '5'), (99, '99'), (100, '99+')]) {
        await tester.pumpWidget(_host(OneUiBadge(count: c.$1)));
        expect(find.text(c.$2), findsOneWidget);
        expect(find.semantics.byLabel('${c.$1}'), findsOneWidget);
        final text = tester.widget<Text>(find.text(c.$2));
        expect(text.style!.fontSize, 11);
        final size = tester.getSize(find.byType(OneUiBadge));
        expect(size.height, 17);
        expect(size.width, greaterThanOrEqualTo(17));
        final minimum = tester
            .widget<ConstrainedBox>(
              find
                  .descendant(
                    of: find.byType(OneUiBadge),
                    matching: find.byType(ConstrainedBox),
                  )
                  .first,
            )
            .constraints;
        expect(minimum.minWidth, 17);
        expect(minimum.minHeight, 17);
        expect(text.style!.fontWeight, FontWeight.w700);
        expect(text.style!.color, const Color(0xFFFFFFFF));
      }
      await tester.pumpWidget(_host(const OneUiBadge(count: 51, maxCount: 9)));
      expect(find.text('9+'), findsOneWidget);
      await tester.pumpWidget(_host(const OneUiBadge(count: 51, label: 'N')));
      expect(find.text('N'), findsOneWidget);
      expect(find.semantics.byLabel('N'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('visibility animation, semantics and reduced motion', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();

      Widget host(bool visible, {bool reduced = false}) => _host(
        _capture(OneUiBadge(count: 5, isVisible: visible)),
        reduceMotion: reduced,
      );
      await tester.pumpWidget(host(true));
      expect(find.semantics.byLabel('5'), findsOneWidget);
      await tester.pumpWidget(host(false));
      expect(find.semantics.byLabel('5'), findsNothing);
      expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 0);
      await tester.pumpAndSettle();
      final hidden = await _pixels(tester);
      expect(_alpha(hidden, hidden.width ~/ 2, hidden.height ~/ 2), 0);
      await tester.pumpWidget(host(true, reduced: true));
      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).duration,
        Duration.zero,
      );
      await tester.pumpAndSettle();
      expect(find.semantics.byLabel('5'), findsOneWidget);
      semantics.dispose();
    });
  });
}
