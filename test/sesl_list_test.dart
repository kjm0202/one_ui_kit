import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _host({
  required OneUiColorScheme colors,
  double density = 3,
  double width = 360,
  bool contrast = false,
  bool settings = true,
}) => OneUiApp(
  home: OneUiTheme(
    data: OneUiThemeData.light().copyWith(colorScheme: colors),
    child: MediaQuery(
      data: MediaQueryData(
        size: Size(width, 760),
        devicePixelRatio: density,
        highContrast: contrast,
      ),
      child: Center(
        child: SizedBox(
          width: width,
          child: OneUiCardGroup.settings(
            children: [
              if (settings)
                OneUiListTile.settings(
                  title: 'Setting',
                  showVerticalDivider: true,
                  onTap: () {},
                  trailing: const SizedBox.square(dimension: 32),
                )
              else
                OneUiListTile(title: 'Setting', onTap: () {}),
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    ),
  ),
);

void main() {
  final split = find.byType(OneUiVerticalDivider);
  final line = find.byType(OneUiDivider);
  testWidgets('Settings uses the window inset and snaps line widths', (
    t,
  ) async {
    for (final (density, width, horizontalPx, splitPx, inset) in [
      (1.0, 250.9, 1, 1, 10),
      (161 / 160, 250.0, 3, 2, 10),
      (1.5, 250.0, 3, 2, 10),
      (2.0, 251.0, 3, 2, 16),
      (2.499, 278.0, 3, 2, 16),
      (2.5, 308.0, 3, 2, 16),
      (2.625, 320.0, 3, 2, 16),
      (3.0, 360.0, 3, 2, 16),
      (4.0, 360.0, 3, 2, 16),
    ]) {
      await t.pumpWidget(
        _host(colors: OneUiColorScheme.light(), density: density, width: width),
      );
      final divider = t.widget<OneUiDivider>(line);
      expect(divider.indent, inset);
      expect(divider.endIndent, inset);
      expect(t.getSize(line).height * density, closeTo(horizontalPx, .001));
      expect(t.getSize(split).width * density, closeTo(splitPx, .001));
      expect(
        t.widget<OneUiVerticalDivider>(split).color,
        const Color(0xFFCCCCCE),
      );
    }
  });

  testWidgets('physical thickness survives a fractional paint origin', (
    t,
  ) async {
    const key = Key('separator pixels');
    for (final (density, horizontal, vertical) in [
      (2.0, 1, 1),
      (321 / 160, 3, 2),
      (390 / 160, 3, 2),
      (2.625, 3, 2),
      (3.0, 3, 2),
    ]) {
      for (final split in [false, true]) {
        for (final pixel in [4.0, 4.25]) {
          await t.pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: MediaQuery(
                data: MediaQueryData(devicePixelRatio: density),
                child: Center(
                  child: RepaintBoundary(
                    key: key,
                    child: SizedBox.square(
                      dimension: 16,
                      child: Builder(
                        builder: (context) {
                          final width = OneUiSpacing.listDividerThicknessOf(
                            context,
                            split: split,
                          );
                          return Stack(
                            children: [
                              if (split)
                                Positioned(
                                  top: 0,
                                  bottom: 0,
                                  left: pixel / density,
                                  child: OneUiVerticalDivider(
                                    thickness: width,
                                    color: OneUiColors.black,
                                  ),
                                )
                              else
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  top: pixel / density,
                                  child: OneUiDivider(
                                    thickness: width,
                                    color: OneUiColors.black,
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          final boundary = t.renderObject<RenderRepaintBoundary>(
            find.byKey(key),
          );
          final alpha = (await t.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: density);
            try {
              final data = (await image.toByteData(
                format: ui.ImageByteFormat.rawRgba,
              ))!;
              return List.generate(image.width, (i) {
                final x = split ? i : image.width ~/ 2;
                final y = split ? image.height ~/ 2 : i;
                return data.getUint8(4 * (y * image.width + x) + 3) / 255;
              });
            } finally {
              image.dispose();
            }
          }))!;
          final expected = split ? vertical : horizontal;
          // On a fractional origin adjacent pixels can share coverage.
          expect(
            alpha.reduce((a, b) => a + b),
            closeTo(expected, .06),
            reason: 'density=$density vertical=$split origin=$pixel',
          );
          if (pixel == 4) {
            expect(alpha.skip(4).take(expected), everyElement(closeTo(1, .02)));
          }
        }
      }
    }
  });

  testWidgets('dark split outline respects custom and high contrast colors', (
    t,
  ) async {
    final dark = OneUiColorScheme.dark();
    for (final (theme, contrast, expected) in [
      (dark, false, const Color(0xFF636368)),
      (dark, true, dark.divider),
      (
        dark.copyWith(divider: const Color(0xFF123456)),
        false,
        const Color(0xFF123456),
      ),
    ]) {
      await t.pumpWidget(_host(colors: theme, contrast: contrast));
      final ink = t.widget<Container>(
        find.descendant(of: split, matching: find.byType(Container)),
      );
      expect(ink.color, expected);
    }
  });

  for (final settings in [true, false]) {
    testWidgets('rows paint the themed list ripple, settings=$settings', (
      t,
    ) async {
      for (final (scheme, expected) in [
        (OneUiColorScheme.light(), const Color(0x1B000000)),
        (
          OneUiColorScheme.light(pureWhiteSurface: true),
          const Color(0x1A000000),
        ),
        (OneUiColorScheme.dark(), const Color(0x29FFFFFF)),
        (
          OneUiColorScheme.dark().copyWith(
            listRipple: const Color(0x45123456),
            pressedOverlay: const Color(0xFF654321),
          ),
          const Color(0x45123456),
        ),
      ]) {
        await t.pumpWidget(_host(colors: scheme, settings: settings));
        final touch = await t.startGesture(t.getCenter(find.text('Setting')));
        await t.pump();
        await t.pump(const Duration(milliseconds: 120));
        final paint = find.descendant(
          of: find.byType(AnimatedContainer),
          matching: find.byType(DecoratedBox),
        );
        final shape =
            t.widget<DecoratedBox>(paint).decoration as ShapeDecoration;
        expect(shape.color, expected);
        await touch.up();
        await t.pumpAndSettle();
      }
    });
  }
}
