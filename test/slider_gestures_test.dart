import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/src/app/one_ui_app.dart';
import 'package:one_ui_kit/src/icons/one_ui_icons.dart';
import 'package:one_ui_kit/src/inputs/one_ui_range_slider.dart';
import 'package:one_ui_kit/src/inputs/one_ui_slider.dart';

Widget _list(Widget child, {ScrollController? controller, bool rtl = false}) =>
    OneUiApp(
      home: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: ListView(
          controller: controller,
          children: [
            const SizedBox(height: 170),
            child,
            const SizedBox(height: 1400),
          ],
        ),
      ),
    );

void main() {
  testWidgets('seek bar track expands and collapses over 250ms', (
    tester,
  ) async {
    await tester.pumpWidget(
      OneUiApp(
        home: Center(
          child: SizedBox(
            width: 312,
            child: OneUiSlider(
              style: OneUiSliderStyle.seekBar,
              value: .5,
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    final slider = find.byType(OneUiSlider);
    final rail = find.descendant(
      of: slider,
      matching: find.byType(CustomPaint),
    );
    void expectHeight(double height) => expect(
      rail,
      paints..rrect(
        rrect: RRect.fromRectAndRadius(
          Rect.fromLTWH(0, (48 - height) / 2, 280, height),
          Radius.circular(height / 2),
        ),
        color: const Color(0x1A17171A),
      ),
    );
    expectHeight(3);
    final gesture = await tester.startGesture(tester.getCenter(slider));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 125));
    final middle = const Cubic(.33, 0, .2, 1).transform(.5);
    expectHeight(3 + 10 * middle);
    await tester.pump(const Duration(milliseconds: 125));
    expectHeight(13);
    await gesture.cancel();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 125));
    expectHeight(13 - 10 * middle);
    await tester.pump(const Duration(milliseconds: 125));
    expectHeight(3);
    await tester.pumpAndSettle();
  });
  for (final rtl in [false, true]) {
    testWidgets('a tap can open a collapsed range on either side (RTL=$rtl)', (
      tester,
    ) async {
      final reports = <OneUiRangeValues>[];
      await tester.pumpWidget(
        _list(
          OneUiRangeSlider(
            values: const OneUiRangeValues(.5, .5),
            divisions: 4,
            onChanged: reports.add,
          ),
          rtl: rtl,
        ),
      );
      final bounds = tester.getRect(find.byType(OneUiRangeSlider));
      final delta = Offset((bounds.width - 42) * (rtl ? -.25 : .25), 0);
      await tester.tapAt(bounds.center - delta);
      await tester.tapAt(bounds.center + delta);
      expect(reports, const [
        OneUiRangeValues(.25, .5),
        OneUiRangeValues(.5, .75),
      ]);
    });
  }

  testWidgets(
    'focus, reversal and disabling during a seek do not leave a pressed thumb',
    (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      var enabled = true;
      var value = .5;
      late StateSetter update;
      await tester.pumpWidget(
        OneUiApp(
          home: Center(
            child: SizedBox(
              width: 312,
              child: StatefulBuilder(
                builder: (context, setState) {
                  update = setState;
                  return OneUiSlider(
                    style: OneUiSliderStyle.seekBar,
                    focusNode: focus,
                    divisions: 100,
                    value: value,
                    onChanged: enabled
                        ? (next) => setState(() => value = next)
                        : null,
                  );
                },
              ),
            ),
          ),
        ),
      );
      final thumb = find.descendant(
        of: find.byType(OneUiSlider),
        matching: find.byType(ScaleTransition),
      );
      double scale() => tester.widget<ScaleTransition>(thumb).scale.value;
      focus.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(value, .51);
      final drag = await tester.startGesture(tester.getCenter(thumb));
      await drag.moveBy(const Offset(28, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 190));
      expect(value, .61);
      expect(scale(), 0);
      await drag.moveBy(const Offset(-56, 0));
      await tester.pump();
      expect(value, .41);
      update(() => enabled = false);
      await tester.pump();
      expect(scale(), 1.0);
      update(() => enabled = true);
      await tester.pump();
      await drag.moveBy(const Offset(56, 0));
      await drag.up();
      await tester.pumpAndSettle();
      expect(value, .41);
      expect(scale(), 1.0);
      await tester.tap(find.byType(OneUiSlider));
      await tester.pumpAndSettle();
      expect(value, .5);
      expect(scale(), 1.0);
    },
  );

  testWidgets(
    'a list seek bar keeps its press clock through drag recognition',
    (tester) async {
      final changes = <double>[];
      await tester.pumpWidget(
        _list(
          OneUiSlider(
            style: OneUiSliderStyle.seekBar,
            value: .5,
            onChanged: changes.add,
          ),
        ),
      );
      final thumb = find.descendant(
        of: find.byType(OneUiSlider),
        matching: find.byType(ScaleTransition),
      );
      double scale() => tester.widget<ScaleTransition>(thumb).scale.value;
      final gesture = await tester.startGesture(tester.getCenter(thumb));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(changes, isEmpty);
      expect(scale(), closeTo(.5, 1e-6));
      await gesture.moveBy(const Offset(30, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(scale(), 0);
      expect(changes.single, greaterThan(.5));
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(scale(), 1.0);
    },
  );

  testWidgets(
    'standalone seek bar keeps one gesture through a vertical detour',
    (tester) async {
      final starts = <double>[], changes = <double>[], ends = <double>[];
      await tester.pumpWidget(
        OneUiApp(
          home: Center(
            child: SizedBox(
              width: 312,
              child: OneUiSlider(
                style: OneUiSliderStyle.seekBar,
                value: .5,
                onChangeStart: starts.add,
                onChanged: changes.add,
                onChangeEnd: ends.add,
              ),
            ),
          ),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(OneUiSlider)),
      );
      await gesture.moveBy(const Offset(0, 40));
      await tester.pump();
      expect(ends, isEmpty);
      await gesture.moveBy(const Offset(28, 0));
      await tester.pump();
      expect(changes.single, closeTo(.6, 1e-6));
      await gesture.moveBy(const Offset(-84, -40));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(starts, [.5]);
      expect(ends.single, closeTo(.3, 1e-6));
    },
  );

  for (final style in OneUiRangeSliderStyle.values) {
    testWidgets('a held $style handle stays pressed through a drag reversal', (
      tester,
    ) async {
      final trim = style == OneUiRangeSliderStyle.trim;
      final events = <String>[];
      var values = const OneUiRangeValues(.25, .75);
      await tester.pumpWidget(
        _list(
          StatefulBuilder(
            builder: (context, setState) => OneUiRangeSlider(
              style: style,
              values: values,
              onChangeStart: (_) => events.add('start'),
              onChanged: (next) {
                events.add('change');
                setState(() => values = next);
              },
              onChangeEnd: (_) => events.add('end'),
            ),
          ),
        ),
      );

      final lower = find.byType(AnimatedScale).first;
      double scale() => tester
          .widget<ScaleTransition>(
            find.descendant(of: lower, matching: find.byType(ScaleTransition)),
          )
          .scale
          .value;
      final down = tester.getCenter(lower);
      final drag = await tester.startGesture(down);
      await tester.pump(const Duration(milliseconds: 110));
      await tester.pump(const Duration(milliseconds: 75));
      expect(scale(), closeTo(trim ? 1.06 : 1, 1e-6));
      expect(events, isEmpty);
      await drag.moveBy(const Offset(30, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 75));
      expect(scale(), trim ? 1.12 : 1);
      expect(values.start, greaterThan(.25));
      await drag.moveBy(const Offset(-60, 0));
      await tester.pump();
      expect(values.start, lessThan(.25));
      expect(scale(), trim ? 1.12 : 1);
      await drag.cancel();
      await tester.pumpAndSettle();
      expect(scale(), 1);
      expect(events, ['start', 'change', 'change', 'end']);

      events.clear();
      final scroll = await tester.startGesture(tester.getCenter(lower));
      await tester.pump(const Duration(milliseconds: 110));
      await tester.pump(const Duration(milliseconds: 150));
      expect(scale(), trim ? 1.12 : 1);
      await scroll.moveBy(const Offset(4, -50));
      await scroll.moveBy(const Offset(0, -30));
      await scroll.up();
      await tester.pumpAndSettle();
      expect(scale(), 1);
      expect(events, isEmpty);
    });

    testWidgets('a $style drag follows a corrected active endpoint', (
      tester,
    ) async {
      var values = const OneUiRangeValues(.25, .75);
      late StateSetter redraw;
      await tester.pumpWidget(
        _list(
          StatefulBuilder(
            builder: (context, setState) {
              redraw = setState;
              return OneUiRangeSlider(
                style: style,
                values: values,
                onChanged: (next) => setState(() => values = next),
              );
            },
          ),
        ),
      );
      final lower = tester.getCenter(find.byType(AnimatedScale).first);
      final upper = tester.getCenter(find.byType(AnimatedScale).last);
      final span = (upper.dx - lower.dx) * 2;
      final gesture = await tester.startGesture(lower + const Offset(5, 0));
      await gesture.moveBy(const Offset(40, 0));
      await tester.pump();
      expect(values.start, closeTo(.25 + 40 / span, 1e-6));
      redraw(() => values = const OneUiRangeValues(.4, .75));
      await tester.pump();
      await gesture.moveBy(const Offset(-12, 0));
      await tester.pump();
      expect(values.start, closeTo(.4 - 12 / span, 1e-6));
      await gesture.up();
    });
  }

  testWidgets(
    'discrete seek thumbs land on physical pixels at 3x in both directions',
    (tester) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(1080, 2340);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      for (final direction in TextDirection.values) {
        var value = 41.0;
        await tester.pumpWidget(
          OneUiApp(
            home: Directionality(
              textDirection: direction,
              child: Center(
                child: SizedBox(
                  width: 312,
                  child: StatefulBuilder(
                    builder: (context, update) => OneUiSlider(
                      style: OneUiSliderStyle.seekBar,
                      value: value,
                      max: 100,
                      divisions: 100,
                      onChanged: (next) => update(() => value = next),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final thumb = find.descendant(
          of: find.byType(OneUiSlider),
          matching: find.byType(ScaleTransition),
        );
        final rtl = direction == TextDirection.rtl;
        double offsetPx() {
          final center = tester.getCenter(thumb).dx * 3;
          return rtl ? 960 - center : center - 120;
        }

        expect(offsetPx(), closeTo(344, 1e-6));
        final gesture = await tester.startGesture(tester.getCenter(thumb));
        await gesture.moveBy(Offset(rtl ? -8.4 : 8.4, 0));
        await tester.pump();
        expect(value, 44);
        expect(offsetPx(), closeTo(370, 1e-6));
        await gesture.moveBy(Offset(rtl ? 8.4 : -8.4, 0));
        await tester.pump();
        expect(value, 41);
        expect(offsetPx(), closeTo(344, 1e-6));
        await gesture.up();
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets('SESL seek bar follows S25 rail, endpoint, and thumb size', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      final reports = <double>[];
      await tester.pumpWidget(
        OneUiApp(
          home: Directionality(
            textDirection: direction,
            child: Center(
              child: SizedBox(
                width: 312,
                child: OneUiSlider(
                  style: OneUiSliderStyle.seekBar,
                  value: 2,
                  max: 6,
                  divisions: 6,
                  onChanged: reports.add,
                ),
              ),
            ),
          ),
        ),
      );
      final slider = find.byType(OneUiSlider);
      final bounds = tester.getRect(slider);
      final rail = find.descendant(
        of: slider,
        matching: find.byType(CustomPaint),
      );
      final thumb = find.descendant(
        of: slider,
        matching: find.byType(ScaleTransition),
      );
      final rtl = direction == TextDirection.rtl;
      expect(bounds.size, const Size(312, 48));
      expect(tester.getSize(rail), const Size(280, 48));
      expect(tester.getSize(thumb), const Size.square(40 / 3));
      expect(
        tester.getCenter(thumb).dx,
        closeTo(bounds.left + 16 + 280 * (rtl ? 2 / 3 : 1 / 3), 1e-6),
      );
      expect(
        rail,
        paints..rrect(
          rrect: RRect.fromRectAndRadius(
            const Rect.fromLTWH(0, 22.5, 280, 3),
            const Radius.circular(1.5),
          ),
          color: const Color(0x1A17171A),
        ),
      );
      expect(rail, paintsExactlyCountTimes(#drawCircle, 0));
      await tester.tapAt(bounds.centerLeft + const Offset(1, 0));
      await tester.tapAt(bounds.centerRight - const Offset(1, 0));
      expect(reports, rtl ? [6, 0] : [0, 6]);
      await tester.pumpAndSettle();
    }
  });

  for (final reduced in [false, true]) {
    testWidgets(
      'SESL seek bar press, release, and quick tap (reduced=$reduced)',
      (tester) async {
        final changed = <double>[];
        await tester.pumpWidget(
          OneUiApp(
            home: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(disableAnimations: reduced),
                child: Center(
                  child: SizedBox(
                    width: 312,
                    child: OneUiSlider(
                      style: OneUiSliderStyle.seekBar,
                      value: .4,
                      divisions: 100,
                      onChanged: changed.add,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final slider = find.byType(OneUiSlider);
        final thumb = find.descendant(
          of: slider,
          matching: find.byType(ScaleTransition),
        );
        double scale() => tester.widget<ScaleTransition>(thumb).scale.value;
        const restingScale = 1.0;
        const pressedScale = 0.0;
        const halfwayScale = (restingScale + pressedScale) / 2;

        final gesture = await tester.startGesture(tester.getCenter(thumb));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        if (reduced) {
          expect(scale(), restingScale);
        } else {
          expect(scale(), closeTo(halfwayScale, 1e-6));
        }
        await tester.pump(const Duration(milliseconds: 50));
        expect(scale(), reduced ? restingScale : pressedScale);
        await gesture.cancel();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(
          scale(),
          reduced
              ? restingScale
              : closeTo(
                  pressedScale +
                      (restingScale - pressedScale) *
                          const Cubic(.33, 0, .1, 1).transform(.5),
                  1e-6,
                ),
        );
        await tester.pump(const Duration(milliseconds: 150));
        expect(scale(), restingScale);
        expect(changed, isEmpty);

        final box = tester.getRect(slider);
        await tester.tapAt(Offset(box.left + 16 + 280 * .7, box.center.dy));
        await tester.pump();
        expect(changed, [.7]);
        expect(scale(), reduced ? restingScale : pressedScale);
        await tester.pump(const Duration(milliseconds: 20));
        await tester.pump(const Duration(milliseconds: 300));
        expect(scale(), restingScale);
      },
    );
  }

  testWidgets('standalone seek bar tracks small drags from the first contact', (
    tester,
  ) async {
    final starts = <double>[], changes = <double>[], ends = <double>[];
    await tester.pumpWidget(
      OneUiApp(
        home: Center(
          child: SizedBox(
            width: 312,
            child: OneUiSlider(
              style: OneUiSliderStyle.seekBar,
              value: .4,
              divisions: 100,
              onChangeStart: starts.add,
              onChanged: changes.add,
              onChangeEnd: ends.add,
            ),
          ),
        ),
      ),
    );
    final box = tester.getRect(find.byType(OneUiSlider));
    final drag = await tester.startGesture(
      Offset(box.left + 16 + 280 * .7, box.center.dy),
    );
    expect(starts, [.4]);
    expect(changes, [.7]);
    await drag.moveBy(const Offset(3, 0));
    await drag.up();
    await tester.pumpAndSettle();
    expect(starts, [.4]);
    expect(changes, [.7, .71]);
    expect(ends, [.71]);
  });

  testWidgets('seek bar in a scrollable does not seek during a vertical drag', (
    tester,
  ) async {
    final changes = <double>[];
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      _list(
        OneUiSlider(
          style: OneUiSliderStyle.seekBar,
          value: .4,
          onChanged: changes.add,
        ),
        controller: scroll,
      ),
    );
    final box = tester.getRect(find.byType(OneUiSlider));
    final drag = await tester.startGesture(box.center);
    await drag.moveBy(const Offset(12, -50));
    await drag.moveBy(const Offset(8, -30));
    await drag.up();
    await tester.pumpAndSettle();
    expect(scroll.offset, greaterThan(0));
    expect(changes, isEmpty);
  });

  testWidgets('brightness paints the system palettes and mirrors warning end', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        await tester.pumpWidget(
          OneUiApp(
            themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
            home: Directionality(
              textDirection: direction,
              child: const Center(
                child: SizedBox(
                  width: 240,
                  height: 32,
                  child: OneUiSlider(
                    style: OneUiSliderStyle.brightness,
                    value: 0,
                    onChanged: _ignoreValue,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final rail = find.descendant(
          of: find.byType(OneUiSlider),
          matching: find.byType(CustomPaint),
        );
        final warningX = direction == TextDirection.ltr ? 204.0 : 0.0;
        expect(
          rail,
          paints
            ..rrect(
              rrect: RRect.fromRectAndRadius(
                const Rect.fromLTWH(0, 9, 240, 14),
                const Radius.circular(7),
              ),
              color: dark ? const Color(0x26FCFCFF) : const Color(0x1A17171A),
            )
            ..rect(
              rect: Rect.fromLTWH(warningX, 9, 36, 14),
              color: const Color(0xFFF7C0BD),
            ),
        );
      }
    }
  });

  testWidgets('holding brightness still leaves the thumb and value unchanged', (
    tester,
  ) async {
    final changes = <double>[];
    await tester.pumpWidget(
      _list(
        OneUiSlider(
          style: OneUiSliderStyle.brightness,
          value: .4,
          onChanged: changes.add,
        ),
      ),
    );
    final thumb = find.byType(AnimatedScale);
    final gesture = await tester.startGesture(tester.getCenter(thumb));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(thumb).scale, 1);
    expect(changes, isEmpty);
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(thumb).scale, 1);
    expect(changes, isEmpty);
  });

  testWidgets(
    'a collapsed track fits a narrow icon layout and keeps its value',
    (tester) async {
      final changes = <double>[];
      await tester.pumpWidget(
        OneUiApp(
          home: Center(
            child: SizedBox(
              width: 20,
              child: OneUiSlider(
                icon: OneUiIcons.volumeUp,
                value: .5,
                onChanged: changes.add,
              ),
            ),
          ),
        ),
      );
      final box = tester.getRect(find.byType(OneUiSlider));
      final thumb = tester.getRect(find.byType(AnimatedScale));
      expect(thumb.size, const Size.square(5));
      expect(thumb.right, box.right);
      await tester.tapAt(thumb.center);
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  for (final direction in TextDirection.values) {
    testWidgets(
      'brightness margins preserve the entire hit area in $direction',
      (tester) async {
        final values = <double>[];
        await tester.pumpWidget(
          OneUiApp(
            home: Directionality(
              textDirection: direction,
              child: Center(
                child: SizedBox(
                  width: 272,
                  height: 32,
                  child: OneUiSlider(
                    style: OneUiSliderStyle.brightness,
                    trackPadding: const EdgeInsetsDirectional.only(
                      start: 12,
                      end: 22,
                    ),
                    value: .5,
                    onChanged: values.add,
                  ),
                ),
              ),
            ),
          ),
        );
        final box = tester.getRect(find.byType(OneUiSlider));
        final thumb = tester.getRect(find.byType(AnimatedScale));
        final rtl = direction == TextDirection.rtl;
        expect(box.size, const Size(272, 32));
        expect(thumb.size, const Size.square(20));
        expect(thumb.center.dx - box.left, rtl ? 141 : 131);
        await tester.tapAt(box.centerLeft + const Offset(1, 0));
        await tester.tapAt(box.centerRight - const Offset(1, 0));
        expect(values, rtl ? [1.0, 0.0] : [0.0, 1.0]);
        final quarter = rtl ? box.right - 76.5 : box.left + 76.5;
        await tester.tapAt(Offset(quarter, box.center.dy));
        expect(values.last, closeTo(.25, .001));
      },
    );
  }

  for (final range in [false, true]) {
    testWidgets('a fast mostly vertical drag scrolls the list (range=$range)', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final events = <String>[];
      final slider = range
          ? OneUiRangeSlider(
              values: const OneUiRangeValues(.25, .75),
              onChangeStart: (_) => events.add('start'),
              onChanged: (_) => events.add('changed'),
              onChangeEnd: (_) => events.add('end'),
            )
          : OneUiSlider(
              value: .5,
              onChangeStart: (_) => events.add('start'),
              onChanged: (_) => events.add('changed'),
              onChangeEnd: (_) => events.add('end'),
            );
      await tester.pumpWidget(_list(slider, controller: controller));
      final center = tester.getCenter(find.byWidget(slider));
      final vertical = await tester.startGesture(center);
      await vertical.moveBy(const Offset(26, -78));
      await vertical.moveBy(const Offset(20, -55));
      await vertical.up();
      await tester.pumpAndSettle();
      expect(events, isEmpty);
      expect(controller.offset, greaterThan(0));

      controller.jumpTo(0);
      await tester.pump();
      final horizontal = await tester.startGesture(center);
      await horizontal.moveBy(const Offset(78, -26));
      await horizontal.moveBy(const Offset(55, -20));
      await horizontal.cancel();
      await tester.pumpAndSettle();
      expect(controller.offset, 0);
      expect(events.first, 'start');
      expect(events.last, 'end');
      expect(events.where((event) => event == 'end'), hasLength(1));
      events.clear();
      await tester.tapAt(center + const Offset(100, 0));
      await tester.pumpAndSettle();
      expect(events, ['start', 'changed', 'end']);
    });

    testWidgets(
      'last division returns the exact configured endpoint (range=$range)',
      (tester) async {
        double? reported;
        final slider = range
            ? OneUiRangeSlider(
                values: const OneUiRangeValues(-.1, .1),
                min: -.1,
                max: .2,
                divisions: 3,
                onChanged: (next) => reported = next.end,
              )
            : OneUiSlider(
                value: 0,
                min: -.1,
                max: .2,
                divisions: 3,
                onChanged: (next) => reported = next,
              );
        await tester.pumpWidget(_list(slider));
        final track = tester.getRect(find.byWidget(slider));
        await tester.tapAt(Offset(track.right - 1, track.center.dy));
        expect(reported, .2);
      },
    );
  }

  for (final rtl in [false, true]) {
    testWidgets('an unchanged step leaves coincident handles free (RTL=$rtl)', (
      tester,
    ) async {
      var values = const OneUiRangeValues(.75, .75);
      await tester.pumpWidget(
        _list(
          Center(
            child: SizedBox(
              width: 600,
              child: StatefulBuilder(
                builder: (context, update) => OneUiRangeSlider(
                  divisions: 4,
                  values: values,
                  onChanged: (next) => update(() => values = next),
                ),
              ),
            ),
          ),
          rtl: rtl,
        ),
      );
      final bounds = tester.getRect(find.byType(OneUiRangeSlider));
      final direction = rtl ? -1.0 : 1.0;
      final handle = bounds.center + Offset(580 * .25 * direction, 0);
      final gesture = await tester.startGesture(handle);
      await gesture.moveBy(Offset(25 * direction, 0));
      await tester.pump();
      expect(values, const OneUiRangeValues(.75, .75));
      await gesture.moveBy(Offset(-115 * direction, 0));
      await tester.pump();
      expect(values, const OneUiRangeValues(.5, .75));
      await gesture.up();
    });

    testWidgets('a range drag stays continuous on a 3x rotation (RTL=$rtl)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(1080, 2400);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      var values = const OneUiRangeValues(.25, .75);
      await tester.pumpWidget(
        _list(
          StatefulBuilder(
            builder: (context, update) => OneUiRangeSlider(
              values: values,
              onChanged: (next) => update(() => values = next),
            ),
          ),
          rtl: rtl,
        ),
      );
      final bounds = tester.getRect(find.byType(OneUiRangeSlider));
      final direction = rtl ? -1.0 : 1.0;
      final handle = bounds.center - Offset(318 * .25 * direction, 0);
      final gesture = await tester.startGesture(
        handle + Offset(6 * direction, 0),
      );
      await gesture.moveBy(Offset(20 * direction, 0));
      await tester.pump();
      final beforeResize = values.start;
      expect(beforeResize, closeTo(.25 + 20 / 318, 1e-6));
      tester.view.physicalSize = const Size(1800, 1080);
      await tester.pump();
      await gesture.moveBy(Offset(12 * direction, 0));
      await tester.pump();
      expect(values.start, closeTo(beforeResize + 12 / 558, 1e-6));
      expect(values.end, .75);
      await gesture.up();
    });

    testWidgets('drag direction separates overlapping handles (RTL=$rtl)', (
      tester,
    ) async {
      var values = const OneUiRangeValues(.5, .5);
      await tester.pumpWidget(
        _list(
          StatefulBuilder(
            builder: (context, update) => OneUiRangeSlider(
              values: values,
              onChanged: (next) => update(() => values = next),
            ),
          ),
          rtl: rtl,
        ),
      );
      final center = tester.getCenter(find.byType(OneUiRangeSlider));
      final direction = rtl ? -1.0 : 1.0;
      await tester.dragFrom(
        center - Offset(4 * direction, 0),
        Offset(90 * direction, 0),
      );
      await tester.pumpAndSettle();
      expect(values.start, .5);
      expect(values.end, greaterThan(.55));
    });

    testWidgets(
      'dragging a nearby lower handle keeps the grab offset (RTL=$rtl)',
      (tester) async {
        const initialValues = OneUiRangeValues(.47, .53);
        var values = initialValues;
        final changes = <OneUiRangeValues>[];
        await tester.pumpWidget(
          _list(
            Center(
              child: SizedBox(
                width: 600,
                child: StatefulBuilder(
                  builder: (context, update) => OneUiRangeSlider(
                    values: values,
                    onChanged: (next) {
                      changes.add(next);
                      update(() => values = next);
                    },
                  ),
                ),
              ),
            ),
            rtl: rtl,
          ),
        );
        final bounds = tester.getRect(find.byType(OneUiRangeSlider));
        final direction = rtl ? -1.0 : 1.0;
        final lowerX = bounds.center.dx - direction * 558 * .03;
        final down = Offset(lowerX + 14 * direction, bounds.center.dy);
        final gesture = await tester.startGesture(down);
        await gesture.moveBy(Offset(20 * direction, 0));
        await tester.pump();
        await gesture.up();
        expect(changes, hasLength(1));
        expect(values.start, closeTo(initialValues.start + 20 / 558, 1e-6));
        expect(values.end, initialValues.end);
      },
    );
  }

  for (final style in [OneUiSliderStyle.regular, OneUiSliderStyle.notched]) {
    testWidgets('a $style thumb retains the grab through a width change', (
      tester,
    ) async {
      var value = .5;
      var width = 600.0;
      late StateSetter redraw;
      final notched = style == OneUiSliderStyle.notched;
      await tester.pumpWidget(
        _list(
          StatefulBuilder(
            builder: (context, update) {
              redraw = update;
              return Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: width,
                  child: OneUiSlider(
                    style: style,
                    divisions: notched ? 40 : null,
                    value: value,
                    onChanged: (next) => update(() => value = next),
                  ),
                ),
              );
            },
          ),
        ),
      );
      final thumb = tester.getCenter(find.byType(AnimatedScale));
      final gesture = await tester.startGesture(thumb + const Offset(8, 0));
      await gesture.moveBy(const Offset(20, 0));
      await tester.pump();
      expect(value, closeTo(notched ? .525 : .5 + 20 / 580, 1e-6));
      redraw(() => width = 360);
      await tester.pump();
      await gesture.moveBy(const Offset(36, 0));
      await tester.pump();
      expect(value, closeTo(notched ? .65 : .5 + 20 / 580 + 36 / 340, 1e-6));
      await gesture.up();
    });
  }

  for (final rtl in [false, true]) {
    testWidgets(
      'trim handles frame the thumbnails from the outside (RTL=$rtl)',
      (tester) async {
        const thumbnails = ValueKey('timeline');
        await tester.pumpWidget(
          _list(
            OneUiRangeSlider(
              style: OneUiRangeSliderStyle.trim,
              values: const OneUiRangeValues(.25, .75),
              trackHeight: 68,
              track: const SizedBox(key: thumbnails),
              onChanged: (_) {},
            ),
            rtl: rtl,
          ),
        );
        final track = tester.getRect(find.byKey(thumbnails));
        for (final handle in find.byType(AnimatedScale).evaluate()) {
          final bounds = tester.getRect(find.byWidget(handle.widget));
          final onLeft = bounds.center.dx < track.center.dx;
          expect(bounds.top, track.top);
          expect(bounds.bottom, track.bottom);
          expect(bounds.width, 16);
          final handleBox =
              (handle.widget as AnimatedScale).child! as Container;
          final decoration = handleBox.decoration! as BoxDecoration;
          final corners = decoration.borderRadius! as BorderRadius;
          expect(decoration.color, const Color(0xFFFFFFFF));
          expect(corners.topLeft.x, onLeft ? 4 : 0);
          expect(corners.topRight.x, onLeft ? 0 : 4);
          expect(corners.bottomLeft.x, onLeft ? 4 : 0);
          expect(corners.bottomRight.x, onLeft ? 0 : 4);
        }
        expect(
          find.descendant(
            of: find.byType(OneUiRangeSlider),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is DecoratedBox &&
                  widget.decoration is BoxDecoration &&
                  (widget.decoration as BoxDecoration).border != null,
            ),
          ),
          findsNothing,
        );
      },
    );
  }

  for (final reduced in [false, true]) {
    testWidgets(
      'notched and range keep their independent scale through the press (reduce=$reduced)',
      (tester) async {
        final sliders = <Widget>[
          const OneUiSlider(
            style: OneUiSliderStyle.notched,
            value: .5,
            onChanged: _ignoreValue,
          ),
          OneUiRangeSlider(
            values: const OneUiRangeValues(.25, .75),
            onChanged: (_) {},
          ),
        ];
        for (final slider in sliders) {
          final fixed = reduced || slider is OneUiRangeSlider;
          await tester.pumpWidget(
            _list(
              MediaQuery(
                data: MediaQueryData(disableAnimations: reduced),
                child: slider,
              ),
            ),
          );
          final thumb = find.byType(AnimatedScale).first;
          final transform = find.descendant(
            of: thumb,
            matching: find.byType(ScaleTransition),
          );
          double scale() =>
              tester.widget<ScaleTransition>(transform).scale.value;
          expect(scale(), 1);
          final gesture = await tester.startGesture(tester.getCenter(thumb));
          await gesture.moveBy(const Offset(30, 0));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 75));
          expect(scale(), closeTo(fixed ? 1 : 1.06, 1e-6));
          await tester.pump(const Duration(milliseconds: 75));
          expect(scale(), closeTo(fixed ? 1 : 1.12, 1e-6));
          await gesture.up();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 75));
          expect(scale(), closeTo(fixed ? 1 : 1.06, 1e-6));
          await tester.pump(const Duration(milliseconds: 75));
          expect(scale(), 1);
        }
      },
    );
  }

  testWidgets('continuing a drag preserves an external endpoint change', (
    tester,
  ) async {
    var values = const OneUiRangeValues(.25, .75);
    late StateSetter update;
    await tester.pumpWidget(
      _list(
        StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return OneUiRangeSlider(
              values: values,
              onChanged: (next) => setState(() => values = next),
            );
          },
        ),
      ),
    );
    final track = tester.getRect(find.byType(OneUiRangeSlider));
    final lower = Offset(
      track.left + 21 + (track.width - 42) * .25,
      track.center.dy,
    );
    final gesture = await tester.startGesture(lower);
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    update(() => values = OneUiRangeValues(values.start, .6));
    await tester.pump();
    await gesture.moveBy(const Offset(12, 0));
    await tester.pump();
    await gesture.up();
    expect(values.start, greaterThan(.25));
    expect(values.end, .6);
  });

  testWidgets(
    'releasing after the slider bounds change reports the visible value',
    (tester) async {
      double max = 100;
      double value = 50;
      double? ended;
      late StateSetter update;
      await tester.pumpWidget(
        _list(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return OneUiSlider(
                value: value,
                max: max,
                onChanged: (next) => setState(() => value = next),
                onChangeEnd: (next) => ended = next,
              );
            },
          ),
        ),
      );
      final center = tester.getCenter(find.byType(OneUiSlider));
      final gesture = await tester.startGesture(center);
      await gesture.moveBy(const Offset(120, 0));
      await tester.pump();
      expect(value, greaterThan(50));
      update(() {
        max = 20;
        value = 10;
      });
      await tester.pump();
      await gesture.up();
      expect(ended, 10);
    },
  );
}

void _ignoreValue(double _) {}
