import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/src/foundation/foundation.dart';
import 'package:one_ui_kit/src/pickers/pickers.dart';

const _blue = Color(0xFF3396FF);
const _red = Color(0xFFFF0000);
const _green = Color(0xFF008800);

Widget _host(Widget child, {bool dark = false, bool reducedMotion = false}) =>
    WidgetsApp(
      color: const Color(0xFF000000),
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, _, _) => builder(context),
      ),
      builder: (context, navigator) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
        child: OneUiTheme(
          data: dark ? OneUiThemeData.dark() : OneUiThemeData.light(),
          child: navigator!,
        ),
      ),
      home: Center(
        child: SingleChildScrollView(child: SizedBox(width: 412, child: child)),
      ),
    );

Finder _key(String value) => find.byKey(ValueKey(value));

void _size(WidgetTester tester, [Size size = const Size(440, 900)]) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('Galaxy picker labels', () {
    testWidgets('color tabs use the SESL text style and full 56dp target', (
      tester,
    ) async {
      _size(tester, const Size(340, 780));
      await tester.pumpWidget(
        _host(const OneUiColorPicker(initialColor: _blue), dark: true),
      );
      for (final label in ['Swatches', 'Spectrum']) {
        final text = find.text(label);
        final style = tester.widget<Text>(text).style!;
        expect(style.fontSize, 15);
        expect(style.fontWeight, FontWeight.w600);
        final target = find
            .ancestor(of: text, matching: find.byType(GestureDetector))
            .first;
        expect(tester.getSize(target).height, 56);
      }
      // The strip above the highlight also switches modes.
      await tester.tapAt(
        tester.getCenter(find.text('Spectrum')) - const Offset(0, 26),
      );
      await tester.pumpAndSettle();
      expect(_key('one-ui-spectrum'), findsOneWidget);
    });

    for (final color in [true, false]) {
      final name = color ? 'color' : 'time';
      testWidgets(
        '$name picker uses dialog actions and respects text scaling',
        (tester) async {
          _size(tester, const Size(340, 780));
          final confirm = color ? 'Apply' : 'Done';
          for (final scale in [1.0, 2.0]) {
            await tester.pumpWidget(
              _host(
                Directionality(
                  textDirection: scale == 1
                      ? TextDirection.ltr
                      : TextDirection.rtl,
                  child: MediaQuery(
                    data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                    child: color
                        ? OneUiColorPicker(initialColor: _blue, onApply: (_) {})
                        : OneUiTimePicker(
                            initialTime: const OneUiTimeOfDay(
                              hour: 7,
                              minute: 30,
                            ),
                            onDone: (_) {},
                          ),
                  ),
                ),
                dark: scale == 2,
              ),
            );
            await tester.pumpAndSettle();
            for (final label in ['Cancel', confirm]) {
              final text = find.text(label);
              final rich = tester.widget<RichText>(
                find.descendant(of: text, matching: find.byType(RichText)),
              );
              expect(rich.text.style!.fontSize, 17);
              expect(rich.text.style!.fontWeight, FontWeight.w600);
              expect(rich.textScaler.scale(17), 17 * scale);
              final target = find.ancestor(
                of: text,
                matching: find.byType(OneUiTappable),
              );
              expect(
                tester.getSize(target).height,
                greaterThanOrEqualTo(color ? 36 : 44),
              );
            }
            expect(
              find.byWidgetPredicate(
                (w) => w is SizedBox && w.width == 1 && w.height == 16,
              ),
              color && scale == 2 ? findsNothing : findsOneWidget,
            );
            expect(tester.takeException(), isNull);
          }
        },
      );
    }
  });

  group('OneUiColorPicker', () {
    testWidgets('preview paints full-height initial and current color halves', (
      tester,
    ) async {
      _size(tester);
      await tester.pumpWidget(
        _host(
          const OneUiColorPicker(initialColor: _blue, recentColors: [_green]),
        ),
      );
      final preview = _key('one-ui-color-preview');
      final halves = find.descendant(
        of: preview,
        matching: find.byType(ColoredBox),
      );
      expect(halves, findsNWidgets(2));
      final size = tester.getSize(preview);
      expect(size.width, greaterThan(40));
      expect(size.height, 36);
      expect(tester.getSize(halves.first).width, 28);
      expect(tester.getSize(halves.last).width, 28);
      for (final half in [halves.first, halves.last]) {
        expect(tester.getSize(half).width, greaterThan(0));
        expect(tester.getSize(half).height, 36);
      }
      expect(
        tester.getRect(halves.first).right,
        closeTo(tester.getRect(halves.last).left + 1, .01),
      );
      expect(tester.widget<ColoredBox>(halves.first).color, _blue);
      expect(tester.widget<ColoredBox>(halves.last).color, _blue);

      await tester.tap(_key('one-ui-recent-0'));
      await tester.pumpAndSettle();
      expect(tester.widget<ColoredBox>(halves.first).color, _blue);
      expect(tester.widget<ColoredBox>(halves.last).color, _green);

      await tester.tap(find.text('Spectrum'));
      await tester.pumpAndSettle();
      expect(tester.getSize(preview).width, greaterThan(40));
      for (final half in [halves.first, halves.last]) {
        expect(tester.getSize(half).width, greaterThan(0));
        expect(tester.getSize(half).height, 36);
      }
      expect(tester.widget<ColoredBox>(halves.first).color, _blue);
      expect(tester.widget<ColoredBox>(halves.last).color, _green);
    });

    testWidgets('swatches progress from pastel tints to deep shades', (
      tester,
    ) async {
      _size(tester);
      await tester.pumpWidget(
        _host(const OneUiColorPicker(initialColor: _blue)),
      );
      Color swatch(int row, int column) => tester
          .widget<ColoredBox>(
            find.descendant(
              of: _key('one-ui-swatch-${row * 11 + column}'),
              matching: find.byType(ColoredBox),
            ),
          )
          .color;

      expect(swatch(0, 0), const Color(0xFFFFFFFF));
      expect(swatch(9, 0), const Color(0xFF000000));
      for (var row = 0; row < 10; row++) {
        final neutral = swatch(row, 0);
        expect(neutral.r, neutral.g);
        expect(neutral.g, neutral.b);
      }
      expect(swatch(4, 1), const Color(0xFFFF0000));
      expect(swatch(4, 4), const Color(0xFF00FF00));
      expect(swatch(4, 8), const Color(0xFF0000FF));
    });

    testWidgets('eyedropper is visible but disabled by default and can hide', (
      tester,
    ) async {
      _size(tester);
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(const OneUiColorPicker(initialColor: _blue)),
      );
      final eyedropper = find.bySemanticsLabel('Eyedropper');
      expect(eyedropper, findsOneWidget);
      expect(
        tester.getCenter(eyedropper).dx,
        greaterThan(tester.getCenter(_key('one-ui-recent-4')).dx),
      );
      final data = tester.getSemantics(eyedropper).getSemanticsData();
      expect(data.flagsCollection.isEnabled, ui.Tristate.isFalse);
      expect(data.hasAction(ui.SemanticsAction.tap), isFalse);

      await tester.pumpWidget(
        _host(
          OneUiColorPicker(
            initialColor: _blue,
            showEyedropper: false,
            onEyedropperPressed: () {},
          ),
        ),
      );
      expect(eyedropper, findsNothing);
      semantics.dispose();
    });

    testWidgets('swatch selection updates RGB, Hex, and callback', (
      tester,
    ) async {
      _size(tester);
      final changes = <Color>[];
      await tester.pumpWidget(
        _host(
          OneUiColorPicker(initialColor: _blue, onColorChanged: changes.add),
        ),
      );
      expect(find.text('#3396FF'), findsOneWidget);
      expect(find.text('51'), findsOneWidget);
      expect(find.text('150'), findsOneWidget);
      expect(find.text('255'), findsOneWidget);
      expect(_key('one-ui-swatch-109'), findsOneWidget);
      expect(_key('one-ui-swatch-110'), findsNothing);
      await tester.tap(_key('one-ui-swatch-66'));
      await tester.pumpAndSettle();
      expect(changes, hasLength(1));
      final color = changes.single;
      expect(color.r, color.g);
      expect(color.g, color.b);
      final hex = (color.toARGB32() & 0xffffff)
          .toRadixString(16)
          .padLeft(6, '0')
          .toUpperCase();
      expect(find.text('#$hex'), findsOneWidget);
      expect(find.text((color.r * 255).round().toString()), findsNWidgets(3));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'mode switching and spectrum/brightness dragging preserve selection',
      (tester) async {
        _size(tester);
        final changes = <Color>[];
        await tester.pumpWidget(
          _host(
            OneUiColorPicker(initialColor: _blue, onColorChanged: changes.add),
          ),
        );
        await tester.tap(find.text('Spectrum'));
        await tester.pumpAndSettle();
        expect(_key('one-ui-spectrum'), findsOneWidget);
        expect(_key('one-ui-swatch-0'), findsNothing);
        final rect = tester.getRect(_key('one-ui-spectrum'));
        await tester.dragFrom(
          rect.topLeft + const Offset(25, 25),
          Offset(rect.width * .65, rect.height * .65),
        );
        await tester.pumpAndSettle();
        expect(changes, isNotEmpty);
        final spectrumColor = changes.last;
        final track = tester.getRect(_key('one-ui-brightness'));
        await tester.dragFrom(
          track.centerRight - const Offset(10, 0),
          Offset(-track.width * .8, 0),
        );
        await tester.pumpAndSettle();
        expect(
          HSVColor.fromColor(changes.last).value,
          lessThan(HSVColor.fromColor(spectrumColor).value),
        );
        final selected = changes.last;
        await tester.tap(find.text('Swatches'));
        await tester.pumpAndSettle();
        expect(_key('one-ui-swatch-0'), findsOneWidget);
        final hex = (selected.toARGB32() & 0xffffff)
            .toRadixString(16)
            .padLeft(6, '0')
            .toUpperCase();
        expect(find.text('#$hex'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('recent colors, eyedropper and footer callbacks', (
      tester,
    ) async {
      _size(tester);
      Color? selected, applied;
      var cancelled = 0, eyedropper = 0;
      await tester.pumpWidget(
        _host(
          OneUiColorPicker(
            initialColor: _blue,
            recentColors: const [_red, _green],
            onColorChanged: (c) => selected = c,
            onApply: (c) => applied = c,
            onCancel: () => cancelled++,
            onEyedropperPressed: () => eyedropper++,
          ),
        ),
      );
      await tester.tap(_key('one-ui-recent-1'));
      await tester.pumpAndSettle();
      expect(selected, _green);
      expect(find.text('#008800'), findsOneWidget);
      await tester.tap(find.text('Apply'));
      await tester.tap(find.text('Cancel'));
      await tester.tap(find.bySemanticsLabel('Eyedropper'));
      expect(applied, _green);
      expect(cancelled, 1);
      expect(eyedropper, 1);
    });

    for (final dark in [false, true]) {
      testWidgets('compact layout in ${dark ? 'dark' : 'light'} mode', (
        tester,
      ) async {
        _size(tester, const Size(320, 750));
        await tester.pumpWidget(
          _host(
            OneUiColorPicker(initialColor: _blue, onApply: (_) {}),
            dark: dark,
            reducedMotion: true,
          ),
        );
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(_key('one-ui-color-preview')).width,
          greaterThan(40),
        );
        await tester.tap(find.text('Spectrum'));
        await tester.pump();
        expect(_key('one-ui-spectrum'), findsOneWidget);
        expect(tester.takeException(), isNull);
        final align = tester.widget<AnimatedAlign>(find.byType(AnimatedAlign));
        expect(align.duration, Duration.zero);
      });
    }

    testWidgets('modal returns applied color and null on cancel', (
      tester,
    ) async {
      _size(tester);
      Color? result;
      var returned = false;
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (context) => GestureDetector(
              onTap: () async {
                result = await showOneUiColorPicker(
                  context: context,
                  initialColor: _blue,
                  recentColors: const [_red],
                  showEyedropper: false,
                );
                returned = true;
              },
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Eyedropper'), findsNothing);
      await tester.tap(_key('one-ui-recent-0'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(returned, isTrue);
      expect(result, _red);
      returned = false;
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(returned, isTrue);
      expect(result, isNull);
    });
  });

  group('OneUiTimeOfDay', () {
    test('format, period, replacing and value equality', () {
      const midnight = OneUiTimeOfDay(hour: 0, minute: 5);
      const noon = OneUiTimeOfDay(hour: 12, minute: 5);
      expect(midnight.hourOfPeriod, 12);
      expect(midnight.isPm, isFalse);
      expect(midnight.format(), '12:05 AM');
      expect(midnight.format(use24HourFormat: true), '00:05');
      expect(noon.isPm, isTrue);
      expect(noon.format(), '12:05 PM');
      expect(noon.replacing(hour: 23).format(), '11:05 PM');
      expect(noon.replacing(minute: 45).format(use24HourFormat: true), '12:45');
      expect(midnight.replacing(hour: 12), noon);
      expect(midnight.replacing(hour: 12).hashCode, noon.hashCode);
      expect(midnight, isNot(noon));
    });
  });

  group('OneUiWheelPicker', () {
    testWidgets('tapping a repeated row follows that copy through resizing', (
      tester,
    ) async {
      _size(tester);
      final changes = <int>[];
      Widget wheel(double extent, int initial) => _host(
        OneUiWheelPicker(
          items: const ['A', 'B'],
          looping: true,
          initialIndex: initial,
          itemExtent: extent,
          height: extent * 3,
          onSelectedItemChanged: changes.add,
        ),
        reducedMotion: true,
      );
      await tester.pumpWidget(wheel(60, 0));
      final wheelView = find.byType(ListWheelScrollView);
      final controller =
          tester.widget<ListWheelScrollView>(wheelView).controller!
              as FixedExtentScrollController;
      await tester.tapAt(tester.getCenter(wheelView) - const Offset(0, 55));
      await tester.pumpAndSettle();
      expect(controller.selectedItem, -1);
      expect(changes, [1]);
      controller.jumpToItem(-7);
      await tester.pumpAndSettle();
      await tester.pumpWidget(wheel(40, 1));
      await tester.pumpAndSettle();
      expect(controller.selectedItem, -7);
      expect(controller.offset, -280);
      await tester.pumpWidget(wheel(40, 0));
      await tester.pumpAndSettle();
      expect((controller.selectedItem + 7).abs(), 1);
      expect(controller.selectedItem.isEven, isTrue);
      expect(changes, [1]);
    });

    testWidgets('snaps and emits selection on scroll', (tester) async {
      _size(tester);
      final selected = <int>[];
      await tester.pumpWidget(
        _host(
          OneUiWheelPicker(
            items: const ['0', '1', '2', '3', '4'],
            initialIndex: 1,
            itemExtent: 60,
            height: 180,
            onSelectedItemChanged: selected.add,
          ),
        ),
      );
      await tester.drag(find.byType(ListWheelScrollView), const Offset(0, -65));
      await tester.pumpAndSettle();
      expect(selected.last, 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('looping wraps and keyboard moves in reduced motion', (
      tester,
    ) async {
      _size(tester);
      final selected = <int>[];
      await tester.pumpWidget(
        _host(
          OneUiWheelPicker(
            items: const ['A', 'B', 'C'],
            initialIndex: 2,
            looping: true,
            itemExtent: 60,
            height: 180,
            onSelectedItemChanged: selected.add,
          ),
          reducedMotion: true,
        ),
      );
      await tester.tapAt(tester.getCenter(find.byType(ListWheelScrollView)));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(selected.last, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(selected.last, 2);
    });
  });

  group('OneUiTimePicker', () {
    testWidgets(
      'alarm wheel drag hands keyboard control to the dragged column',
      (tester) async {
        _size(tester);
        final changes = <OneUiTimeOfDay>[];
        await tester.pumpWidget(
          _host(
            OneUiTimePicker.alarm(
              initialTime: const OneUiTimeOfDay(hour: 6, minute: 0),
              onTimeChanged: changes.add,
            ),
          ),
        );
        final wheels = find.byType(ListWheelScrollView);
        await tester.tapAt(tester.getCenter(wheels.first));
        await tester.pumpAndSettle();
        final drag = await tester.startGesture(tester.getCenter(wheels.at(1)));
        await drag.moveBy(const Offset(0, -20));
        await drag.moveBy(const Offset(0, -92));
        await tester.pump();
        final previous = changes.last;
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        await drag.cancel();
        await tester.pumpAndSettle();
        expect(changes.last, previous.replacing(minute: previous.minute + 1));
      },
    );

    testWidgets(
      'alarm digit tuning preserves a custom family and text scaling',
      (tester) async {
        _size(tester, const Size(280, 720));
        final picker = OneUiTimePicker.alarm(
          initialTime: const OneUiTimeOfDay(hour: 6, minute: 0),
          onTimeChanged: (_) {},
        );
        final hour = find.descendant(
          of: _key('one-ui-hour-wheel-true'),
          matching: find.text('06'),
        );

        await tester.pumpWidget(_host(picker));
        final systemStyle = tester.widget<Text>(hour).style!;
        expect(systemStyle.fontFamily, 'sec-num-fixed');
        expect(systemStyle.fontWeight, FontWeight.w600);
        expect(systemStyle.fontVariations, const [
          ui.FontVariation('wght', 600),
        ]);

        await tester.pumpWidget(
          _host(
            OneUiTheme(
              data: OneUiThemeData.light(fontFamily: 'monospace'),
              child: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(2)),
                child: picker,
              ),
            ),
          ),
        );
        final customStyle = tester.widget<Text>(hour).style!;
        expect(customStyle.fontFamily, 'monospace');
        expect(customStyle.fontWeight, FontWeight.w700);
        expect(customStyle.fontVariations, isNull);
        final paragraph = tester.widget<RichText>(
          find.descendant(of: hour, matching: find.byType(RichText)),
        );
        expect(paragraph.textScaler.scale(20), 40);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('alarm tap follows the measured one-hour motion and wraps', (
      tester,
    ) async {
      _size(tester);
      final changes = <OneUiTimeOfDay>[];
      await tester.pumpWidget(
        _host(
          OneUiTimePicker.alarm(
            initialTime: const OneUiTimeOfDay(hour: 23, minute: 5),
            onTimeChanged: changes.add,
          ),
        ),
      );
      final wheel = find.byType(ListWheelScrollView).first;
      final widget = tester.widget<ListWheelScrollView>(wheel);
      final controller = widget.controller! as FixedExtentScrollController;
      final start = controller.offset;
      final stride = widget.itemExtent;
      expect(stride, closeTo(242 / 3, .001));

      await tester.tapAt(tester.getCenter(wheel) + const Offset(0, 76));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect((controller.offset - start) / stride, closeTo(.343, .015));
      expect(changes, isEmpty);
      await tester.pump(const Duration(milliseconds: 190));
      expect((controller.offset - start) / stride, inExclusiveRange(.95, 1));
      expect(changes, [const OneUiTimeOfDay(hour: 0, minute: 5)]);
      await tester.pump(const Duration(milliseconds: 250));
      expect(controller.offset, closeTo(start + stride, .001));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
    });

    testWidgets('alarm fast flings keep their direction and settle on a row', (
      tester,
    ) async {
      _size(tester, const Size(1080, 2340));
      tester.view.devicePixelRatio = 3;
      await tester.pumpWidget(
        _host(
          OneUiTimePicker.alarm(
            initialTime: const OneUiTimeOfDay(hour: 6, minute: 0),
            onTimeChanged: (_) {},
          ),
        ),
      );
      final physics = tester
          .widget<ListWheelScrollView>(find.byType(ListWheelScrollView).first)
          .physics!;

      for (final (release, velocity, springAt400Ms, finalRow)
          in <(double, double, double, int)>[
            (390, 2611, 990, 5),
            (399, 2535, 986, 5),
            (-434, -3769, -1461, -9),
            (-432.5, -2205, -1033, -6),
            (388.5, 5891, 1933, 12),
            (-424.74, -4438, -1687, -11),
            (-434, -3880, -1546, -10),
            // Mirrored releases from the extra and boundary recordings.
            (241, 1920, 649, 3),
            (-241, -1920, -788, -5),
            (331, 3396, 1127, 6),
            (-324, -3415, -1264, -8),
            (509, 3425, 1258, 6),
            (-514, -3416, -1400, -8),
            (216, 1926, 632, 3),
            (-220, -1919, -772, -5),
            (270, 1909, 668, 3),
            (-272, -1907, -808, -5),
            (370, 3419, 1158, 6),
            (-371, -3419, -1298, -8),
            (462, 3424, 1294, 7),
            (-465, -3425, -1435, -9),
            (550, 3409, 1285, 6),
            (-552, -3402, -1425, -8),
            // Flutter has crossed a second row, but the last stationary
            // native sample was still just inside that row.
            (492, 3400, 1312, 7),
            (-491, -3411, -1452, -9),
            (344.1, 2729.8, 974, 5),
            (-342.7, -2753.5, -1115, -7),
            // Measured Android release metrics straddling row rounding.
            (328, 2779.41, 970, 5),
            (-328, -2779.41, -1109, -7),
            (518, 4409.44, 1611, 9),
            (-518, -4409.44, -1750, -11),
          ]) {
        final metrics = FixedExtentMetrics(
          minScrollExtent: double.negativeInfinity,
          maxScrollExtent: double.infinity,
          pixels: release / 3,
          viewportDimension: 725 / 3,
          axisDirection: AxisDirection.down,
          itemIndex: (release / 242).round(),
          devicePixelRatio: 3,
        );
        final simulation = physics.createBallisticSimulation(
          metrics,
          velocity / 3,
        )!;
        expect(simulation.x(0), closeTo(metrics.pixels, .001));
        expect(simulation.dx(0) * 3, closeTo(velocity, .001));
        var previous = simulation.x(0);
        for (final time in [1 / 120, 5 / 120, .1, .2]) {
          final current = simulation.x(time);
          expect((current - previous) * velocity.sign, greaterThan(0));
          const h = .00001;
          final slope =
              (simulation.x(time + h) - simulation.x(time - h)) / (2 * h);
          expect(simulation.dx(time), closeTo(slope, .01));
          previous = current;
        }
        // The spring's original 400ms position follows the release easing.
        expect(simulation.x(.4 + 2 / 120) * 3, closeTo(springAt400Ms, 3));
        expect(simulation.isDone(6), isTrue);
        expect(simulation.x(6) * 3, closeTo(finalRow * 242, .001));
      }

      // Equivalent logical gestures must not change target at a different DPR
      // or when a looping picker is already several cycles from the origin.
      for (final ratio in [1.0, 2.625, 3.0, 4.0]) {
        for (final origin in [-120, 120]) {
          for (final (velocity, advance) in [(520, 1), (640, 3), (-640, -5)]) {
            const stride = 242 / 3;
            final metrics = FixedExtentMetrics(
              minScrollExtent: double.negativeInfinity,
              maxScrollExtent: double.infinity,
              pixels: origin * stride + velocity.sign * 80,
              viewportDimension: 725 / 3,
              axisDirection: AxisDirection.down,
              itemIndex: origin + velocity.sign,
              devicePixelRatio: ratio,
            );
            final simulation = physics.createBallisticSimulation(
              metrics,
              velocity.toDouble(),
            )!;
            expect(simulation.x(6), closeTo((origin + advance) * stride, .001));
          }
        }
      }
    });

    testWidgets('a faster alarm fling never lands closer at a fixed release', (
      tester,
    ) async {
      _size(tester, const Size(1080, 2340));
      tester.view.devicePixelRatio = 3;
      await tester.pumpWidget(
        _host(
          OneUiTimePicker.alarm(
            initialTime: const OneUiTimeOfDay(hour: 6, minute: 0),
            onTimeChanged: (_) {},
          ),
        ),
      );
      final physics = tester
          .widget<ListWheelScrollView>(find.byType(ListWheelScrollView).first)
          .physics!;
      for (final direction in [-1, 1]) {
        for (final phase in [-1, 0, 1, 18, 36, 37, 121, 200]) {
          final release = direction * (242 + phase);
          final metrics = FixedExtentMetrics(
            minScrollExtent: double.negativeInfinity,
            maxScrollExtent: double.infinity,
            pixels: release / 3,
            viewportDimension: 725 / 3,
            axisDirection: AxisDirection.down,
            itemIndex: (release / 242).round(),
            devicePixelRatio: 3,
          );
          var lastDistance = 0.0;
          for (var speed = 1701; speed <= 6301; speed += 25) {
            final simulation = physics.createBallisticSimulation(
              metrics,
              speed * direction / 3,
            )!;
            final distance = (simulation.x(6) - metrics.pixels) * direction;
            expect(distance, greaterThanOrEqualTo(lastDistance));
            if (speed > 6001) expect(distance, lastDistance);
            lastDistance = distance;
          }
        }
      }
    });

    testWidgets('alarm snaps a slow drag and honors reduced motion for taps', (
      tester,
    ) async {
      _size(tester, const Size(1080, 2340));
      tester.view.devicePixelRatio = 3;
      var reduced = false;
      final changes = <OneUiTimeOfDay>[];
      late StateSetter redraw;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            redraw = setState;
            return _host(
              OneUiTimePicker.alarm(
                initialTime: const OneUiTimeOfDay(hour: 6, minute: 0),
                onTimeChanged: changes.add,
              ),
              reducedMotion: reduced,
            );
          },
        ),
      );
      final wheel = find.byType(ListWheelScrollView).first;
      final data = tester.widget<ListWheelScrollView>(wheel);
      final controller = data.controller! as FixedExtentScrollController;
      final start = controller.offset;
      Future<void> dragWheel({
        required double delta,
        required int steps,
      }) async {
        const frame = Duration(microseconds: 8333);
        final drag = await tester.startGesture(tester.getCenter(wheel));
        for (var i = 1; i <= steps; i++) {
          await drag.moveBy(Offset(0, delta / 3), timeStamp: frame * i);
          await tester.pump(frame);
        }
        await drag.up(timeStamp: frame * steps);
        await tester.pump();
      }

      await dragWheel(delta: -5.95, steps: 72);
      final beforeSnap = controller.offset;
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        controller.offset,
        inExclusiveRange(beforeSnap, start + data.itemExtent * 2),
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(controller.selectedItem, 8);
      expect(changes.last, const OneUiTimeOfDay(hour: 8, minute: 0));
      await dragWheel(delta: 7.35, steps: 64);
      await tester.pump(const Duration(milliseconds: 300));
      expect(controller.selectedItem, 6);
      expect(changes.last, const OneUiTimeOfDay(hour: 6, minute: 0));
      redraw(() => reduced = true);
      await tester.pump();
      await tester.tapAt(tester.getCenter(wheel) - const Offset(0, 76));
      await tester.pump();
      expect(controller.selectedItem, 5);
      expect(changes.last, const OneUiTimeOfDay(hour: 5, minute: 0));
    });

    testWidgets('12-hour mode changes period and minute interval', (
      tester,
    ) async {
      _size(tester);
      final times = <OneUiTimeOfDay>[];
      OneUiTimeOfDay? done;
      var cancelled = false;
      await tester.pumpWidget(
        _host(
          OneUiTimePicker(
            initialTime: const OneUiTimeOfDay(hour: 9, minute: 17),
            minuteInterval: 15,
            onTimeChanged: times.add,
            onDone: (t) => done = t,
            onCancel: () => cancelled = true,
          ),
        ),
      );
      final period = tester.widget<OneUiWheelPicker>(
        _key('one-ui-period-wheel'),
      );
      expect(period.items, ['am', 'pm']);
      expect(period.selectedTextStyle?.fontSize, 52);
      final hourX = tester.getCenter(_key('one-ui-hour-wheel-false')).dx;
      final colonX = tester.getCenter(find.text(':')).dx;
      final minuteX = tester.getCenter(_key('one-ui-minute-wheel-15')).dx;
      final periodX = tester.getCenter(_key('one-ui-period-wheel')).dx;
      expect(hourX, lessThan(colonX));
      expect(colonX, lessThan(minuteX));
      expect(minuteX, lessThan(periodX));
      expect(_key('one-ui-time-selection-overlay'), findsNothing);
      final minute = tester.widget<OneUiWheelPicker>(
        _key('one-ui-minute-wheel-15'),
      );
      expect(minute.items, ['00', '15', '30', '45']);
      expect(minute.initialIndex, 1);
      await tester.tap(find.text('pm'));
      await tester.pumpAndSettle();
      expect(times.last, const OneUiTimeOfDay(hour: 21, minute: 15));
      final wheel = find.descendant(
        of: _key('one-ui-minute-wheel-15'),
        matching: find.byType(ListWheelScrollView),
      );
      await tester.drag(wheel, const Offset(0, -82));
      await tester.pumpAndSettle();
      expect(times.last, const OneUiTimeOfDay(hour: 21, minute: 30));
      await tester.tap(find.text('Done'));
      await tester.tap(find.text('Cancel'));
      expect(done, times.last);
      expect(cancelled, isTrue);
    });

    testWidgets('period can precede hours and selection overlay can be shown', (
      tester,
    ) async {
      _size(tester);
      await tester.pumpWidget(
        _host(
          const OneUiTimePicker(
            initialTime: OneUiTimeOfDay(hour: 18, minute: 0),
            periodOnLeft: true,
            showSelectionOverlay: true,
          ),
        ),
      );
      final period = _key('one-ui-period-wheel');
      final hour = _key('one-ui-hour-wheel-false');
      expect(tester.getCenter(period).dx, lessThan(tester.getCenter(hour).dx));
      expect(tester.widget<OneUiWheelPicker>(period).initialIndex, 1);
      final overlay = _key('one-ui-time-selection-overlay');
      expect(tester.getSize(overlay).height, 82);
      expect(tester.getCenter(overlay).dy, tester.getCenter(hour).dy);
      expect(tester.takeException(), isNull);
    });

    testWidgets('24-hour mode and compact layout', (tester) async {
      _size(tester, const Size(280, 500));
      final times = <OneUiTimeOfDay>[];
      await tester.pumpWidget(
        _host(
          OneUiTimePicker(
            initialTime: const OneUiTimeOfDay(hour: 23, minute: 55),
            use24HourFormat: true,
            minuteInterval: 5,
            onTimeChanged: times.add,
          ),
          dark: true,
        ),
      );
      expect(_key('one-ui-period-wheel'), findsNothing);
      final hours = tester.widget<OneUiWheelPicker>(
        _key('one-ui-hour-wheel-true'),
      );
      expect(hours.items.first, '00');
      expect(hours.items.last, '23');
      expect(hours.items, hasLength(24));
      final wheel = find.descendant(
        of: _key('one-ui-hour-wheel-true'),
        matching: find.byType(ListWheelScrollView),
      );
      await tester.drag(wheel, Offset(0, -hours.itemExtent));
      await tester.pumpAndSettle();
      expect(times.last.hour, 0);
      expect(times.last.minute, 55);
      expect(tester.takeException(), isNull);
    });

    testWidgets('modal returns normalized time and honors reduced motion', (
      tester,
    ) async {
      _size(tester);
      OneUiTimeOfDay? result;
      var returned = false;
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (context) => GestureDetector(
              onTap: () async {
                result = await showOneUiTimePicker(
                  context: context,
                  initialTime: const OneUiTimeOfDay(hour: 18, minute: 58),
                  use24HourFormat: true,
                  minuteInterval: 5,
                  title: 'Choose time',
                  showSelectionOverlay: true,
                );
                returned = true;
              },
              child: const Text('Open'),
            ),
          ),
          reducedMotion: true,
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Choose time'), findsOneWidget);
      expect(_key('one-ui-time-selection-overlay'), findsOneWidget);
      expect(
        ModalRoute.of(tester.element(find.byType(OneUiTimePicker)))!
            .transitionDuration,
        Duration.zero,
      );
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(returned, isTrue);
      expect(result, const OneUiTimeOfDay(hour: 18, minute: 55));
      returned = false;
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(returned, isTrue);
      expect(result, isNull);
    });
  });
}
