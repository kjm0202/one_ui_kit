import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _key = ValueKey('control');

Future<void> _show(WidgetTester t, Widget child) => t.pumpWidget(
  OneUiApp(
    home: Center(
      child: RepaintBoundary(key: _key, child: child),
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
    testWidgets('Health duration RangeSlider, dark=$dark', (t) async {
      // program_filter_duration_slider overrides the 4dp Material track
      // with 14dp. BaseSlider.O adds half the difference to 16dp.
      await t.pumpWidget(
        OneUiApp(
          themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
          home: Center(
            child: RepaintBoundary(
              key: _key,
              child: SizedBox(
                width: 242,
                child: OneUiRangeSlider(
                  min: 0,
                  max: 50,
                  values: const OneUiRangeValues(10, 40),
                  divisions: 5,
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      final origin = t.getTopLeft(find.byKey(_key));
      expect(t.getSize(find.byKey(_key)), const Size(242, 48));
      final handles = find.byType(AnimatedScale);
      for (final (index, x) in [61.0, 181.0].indexed) {
        expect(t.getCenter(handles.at(index)) - origin, Offset(x, 24));
        expect(t.getSize(handles.at(index)), const Size.square(20));
      }
      expect(await _rgba(t, 13, 24), 0);
      expect(await _rgba(t, 15, 24), 0xC9C9CCFF);
      expect(await _rgba(t, 120, 16), 0);
      expect(await _rgba(t, 120, 17), 0x387AFFFF);
      expect(await _rgba(t, 61, 15), 0x387AFFFF);
      expect(await _rgba(t, 61, 17), 0xFCFCFFFF);
      final touch = await t.startGesture(t.getCenter(handles.first));
      await t.pumpAndSettle();
      expect(await _rgba(t, 61, 13), 0);
      await touch.up();
    });
  }

  testWidgets('Health interval keeps both overrides and dark high contrast', (
    t,
  ) async {
    await t.pumpWidget(
      OneUiApp(
        themeMode: OneUiThemeMode.dark,
        home: MediaQuery(
          data: const MediaQueryData(highContrast: true),
          child: Center(
            child: RepaintBoundary(
              key: _key,
              child: SizedBox(
                width: 242,
                child: OneUiRangeSlider(
                  values: const OneUiRangeValues(.2, .8),
                  activeColor: const Color(0xFF123456),
                  inactiveColor: const Color(0xFF765432),
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(await _rgba(t, 24, 24), 0x765432FF);
    expect(await _rgba(t, 120, 24), 0x123456FF);
    expect(await _rgba(t, 61, 24), 0x010102FF);
  });

  testWidgets('S25 Gallery editor has two 16 by 36 handles at default height', (
    t,
  ) async {
    const key = ValueKey('filmstrip');
    await _show(
      t,
      OneUiRangeSlider(
        style: OneUiRangeSliderStyle.trim,
        values: const OneUiRangeValues(.25, .75),
        track: const SizedBox(key: key),
        onChanged: (_) {},
      ),
    );
    expect(t.getSize(find.byKey(key)).height, 36);
    final handles = find.descendant(
      of: find.byType(OneUiRangeSlider),
      matching: find.byType(AnimatedScale),
    );
    expect(handles, findsNWidgets(2));
    for (final i in [0, 1]) {
      expect(t.getSize(handles.at(i)), const Size(16, 36));
    }
  });

  for (final dark in [false, true]) {
    testWidgets(
      'My Files recent chip mirrors the 20dp delete icon and its 6dp margins, dark=$dark',
      (t) async {
        for (final direction in TextDirection.values) {
          var deleted = false;
          await t.pumpWidget(
            OneUiApp(
              themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
              home: Directionality(
                textDirection: direction,
                child: Center(
                  child: RepaintBoundary(
                    key: _key,
                    child: OneUiChip(
                      label: 'PDF',
                      style: OneUiChipStyle.filesRecent,
                      onTap: () {},
                      onDeleted: () => deleted = true,
                    ),
                  ),
                ),
              ),
            ),
          );
          final chip = t.getRect(find.byKey(_key));
          final icon = t.getRect(find.byType(OneUiIcon));
          expect(chip.height, 32);
          expect(icon.size, const Size.square(20));
          expect(
            direction == TextDirection.ltr
                ? chip.right - icon.right
                : icon.left - chip.left,
            6,
          );
          expect(icon.top - chip.top, 6);
          expect(
            await _rgba(t, chip.width / 2, 2),
            dark ? 0x3A3A3DFF : 0xE4E4E7FF,
          );
          await t.tapAt(icon.center);
          await t.pumpAndSettle();
          expect(deleted, isTrue);
        }
      },
    );
  }

  testWidgets(
    'My Files filter insets the stroke without shrinking its target',
    (t) async {
      var tapped = false;
      await _show(
        t,
        OneUiChip(
          style: OneUiChipStyle.filesFilter,
          label: 'PDF',
          onSelected: (value) => tapped = value,
        ),
      );
      final target = t.getRect(find.byType(OneUiChip));
      expect(target.height, 40);
      expect(t.getTopLeft(find.text('PDF')).dx - target.left, 16);
      expect(await _rgba(t, target.width / 2, 3), 0);
      expect(await _rgba(t, target.width / 2, 4), 0xCCCCCEFF);
      expect(await _rgba(t, target.width / 2, 5), 0);
      await t.tapAt(target.topCenter + const Offset(0, 2));
      await t.pumpAndSettle();
      expect(tapped, isTrue);
    },
  );

  testWidgets('sesl_btn_check_to_on_026 tick exposes the background', (
    t,
  ) async {
    await _show(
      t,
      ColoredBox(
        color: const Color(0xFF127856),
        child: OneUiCheckbox(
          value: true,
          activeColor: const Color(0xFF3754EF),
          onChanged: (_) {},
        ),
      ),
    );
    expect(await _rgba(t, 19, 23), 0x127856FF);
    expect(await _rgba(t, 20, 14), 0x3754EFFF);
  });

  testWidgets('mixed and high-contrast checkbox marks center inside the disc', (
    t,
  ) async {
    await _show(
      t,
      OneUiCheckbox(
        tristate: true,
        value: null,
        activeColor: const Color(0xFF3754EF),
        onChanged: (_) {},
      ),
    );
    // 40×40 target centers the r=10 disc at (20, 20), dash spans x=15..25 at y=20.
    expect(await _rgba(t, 16, 20), 0xFFFFFFFF);
    expect(await _rgba(t, 20, 20), 0xFFFFFFFF);
    expect(await _rgba(t, 24, 20), 0xFFFFFFFF);
    expect(await _rgba(t, 16, 16), 0x3754EFFF);
    expect(await _rgba(t, 20, 16), 0x3754EFFF);
    expect(await _rgba(t, 20, 24), 0x3754EFFF);

    await t.pumpWidget(
      OneUiApp(
        home: MediaQuery(
          data: const MediaQueryData(highContrast: true),
          child: Center(
            child: RepaintBoundary(
              key: _key,
              child: OneUiCheckbox(
                value: true,
                activeColor: const Color(0xFF3754EF),
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    expect(await _rgba(t, 19, 23), 0xFFFFFFFF);
    expect(await _rgba(t, 20, 14), 0x3754EFFF);
  });
  for (final compact in [false, true]) {
    testWidgets(
      'sesl_switchthumb_off transparent rim and scale (compact=$compact)',
      (t) async {
        await _show(
          t,
          OneUiSwitch(compact: compact, value: false, onChanged: (_) {}),
        );
        expect(t.getSize(find.byKey(_key)), const Size(50, 44));
        // Track starts at x=9. Thumb center x=19, r=8. Outer r=10 has zero alpha.
        expect(await _rgba(t, 10, 22), 0xA3A3A7FF);
        expect(await _rgba(t, 12, 22), 0xFCFCFFFF);
        final gesture = await t.startGesture(t.getCenter(find.byKey(_key)));
        await t.pump(kPressTimeout);
        await t.pump(const Duration(milliseconds: 200));
        expect(await _rgba(t, 12, 22), 0xA3A3A7FF);
        expect(await _rgba(t, 13, 22), 0xFCFCFFFF);
        await gesture.cancel();
        await t.pumpAndSettle();
      },
    );
  }

  for (final dark in [false, true]) {
    testWidgets('Clock divider selector 23% outline (dark=$dark)', (t) async {
      await _show(
        t,
        OneUiTheme(
          data: dark ? OneUiThemeData.dark() : OneUiThemeData.light(),
          child: OneUiActionBar(
            compact: true,
            actions: const [
              OneUiToolbarAction(icon: OneUiIcons.close, label: 'Cancel'),
              OneUiToolbarAction(icon: OneUiIcons.check, label: 'Save'),
            ],
          ),
        ),
      );
      final divider = find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.constraints == BoxConstraints.tight(const Size(1, 16)),
      );
      expect(
        t.widget<Container>(divider).color,
        dark ? const Color(0x3BA3A3A7) : const Color(0x3B848487),
      );
    });
    testWidgets('My Files home plate overrides drawable height (dark=$dark)', (
      t,
    ) async {
      await _show(
        t,
        OneUiTheme(
          data: dark ? OneUiThemeData.dark() : OneUiThemeData.light(),
          child: const OneUiCollapsedSearch(compact: true),
        ),
      );
      final plate = find.byKey(const ValueKey('one-ui-collapsed-search-track'));
      expect(t.getSize(plate), const Size(245, 53));
      final box =
          t
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: plate,
                          matching: find.byWidgetPredicate(
                            (w) =>
                                w is DecoratedBox &&
                                w.decoration is BoxDecoration,
                          ),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(
        box.color,
        dark ? const Color(0xFF313131) : const Color(0xFFFCFCFF),
      );
      expect(box.borderRadius, BorderRadius.circular(26));
      expect(
        box.border,
        Border.all(
          color: dark ? const Color(0xFF3A3A3D) : const Color(0xFFE4E4E7),
          width: .5,
        ),
      );
    });
  }

  for (final style in [OneUiSliderStyle.regular, OneUiSliderStyle.brightness]) {
    for (final reduced in [false, true]) {
      testWidgets('SeslAbsSeekBar mode 5 drag ($style, reduce=$reduced)', (
        t,
      ) async {
        await _show(
          t,
          MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: SizedBox(
              width: 312,
              child: OneUiSlider(style: style, value: .5, onChanged: (_) {}),
            ),
          ),
        );
        final thumb = find.descendant(
          of: find.byType(OneUiSlider),
          matching: find.byType(ScaleTransition),
        );
        double scale() => t.widget<ScaleTransition>(thumb).scale.value;
        final gesture = await t.startGesture(t.getCenter(thumb));
        await gesture.moveBy(const Offset(30, 0));
        await t.pump();
        await t.pump(const Duration(milliseconds: 50));
        expect(scale(), reduced ? 1 : .5);
        await t.pump(const Duration(milliseconds: 200));
        expect(scale(), reduced ? 1 : 0);
        final height = reduced ? 14.0 : 22.0;
        expect(
          find.descendant(
            of: find.byType(OneUiSlider),
            matching: find.byType(CustomPaint),
          ),
          paints..rrect(
            rrect: RRect.fromRectAndRadius(
              Rect.fromLTWH(0, (40 - height) / 2, 312, height),
              Radius.circular(height / 2),
            ),
          ),
        );
        await gesture.cancel();
        await t.pump();
        await t.pump(const Duration(milliseconds: 150));
        expect(
          scale(),
          closeTo(reduced ? 1 : const Cubic(.33, 0, .1, 1).transform(.5), .001),
        );
        await t.pumpAndSettle();
        expect(scale(), 1);
      });
    }
  }

  for (final direction in TextDirection.values) {
    testWidgets(
      'Clock track alignment keeps the whole 50×114 target ($direction)',
      (t) async {
        final changes = <bool>[];
        await _show(
          t,
          Directionality(
            textDirection: direction,
            child: SizedBox(
              width: 50,
              height: 114,
              child: OneUiSwitch(
                value: false,
                onChanged: changes.add,
                trackAlignment: AlignmentDirectional.centerStart,
              ),
            ),
          ),
        );
        final target = t.getRect(find.byType(OneUiSwitch));
        final track = t.getRect(
          find.descendant(
            of: find.byType(OneUiSwitch),
            matching: find.byType(AnimatedContainer),
          ),
        );
        expect(target.size, const Size(50, 114));
        expect(track.size, const Size(32, 20));
        expect(track.center.dy, target.center.dy);
        expect(
          track.left - target.left,
          direction == TextDirection.ltr ? 0 : 18,
        );
        await t.tapAt(target.bottomRight - const Offset(2, 2));
        await t.pumpAndSettle();
        expect(changes, [true]);
      },
    );
  }
}
