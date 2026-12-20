import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/src/foundation/foundation.dart';
import 'package:one_ui_kit/src/icons/icons.dart';
import 'package:one_ui_kit/src/inputs/inputs.dart';

Widget _host(
  Widget child, {
  bool rtl = false,
  bool reduced = false,
  bool dark = false,
}) => WidgetsApp(
  color: OneUiColors.primary,
  pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
    settings: settings,
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
  ),
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: OneUiTheme(
          data: dark ? OneUiThemeData.dark() : OneUiThemeData.light(),
          child: Center(
            child: SizedBox(width: 320, child: Align(child: child)),
          ),
        ),
      ),
    ),
  ),
);

Finder _icon(OneUiIconData data) =>
    find.byWidgetPredicate((w) => w is OneUiIcon && w.icon == data);

void main() {
  group('OneUiSwitch', () {
    for (final dark in [false, true]) {
      testWidgets(
        'official switch colors and independent 150ms track (dark=$dark)',
        (tester) async {
          const accent = Color(0xFF123456);
          Future<void> show(bool value, {Color? inactiveColor}) =>
              tester.pumpWidget(
                _host(
                  OneUiSwitch(
                    value: value,
                    compact: true,
                    activeColor: accent,
                    inactiveColor: inactiveColor,
                    onChanged: (_) {},
                  ),
                  dark: dark,
                ),
              );
          final control = find.byType(OneUiSwitch);
          final track = find.descendant(
            of: control,
            matching: find.byType(AnimatedContainer),
          );
          final decoration = find.descendant(
            of: track,
            matching: find.byType(DecoratedBox),
          );
          Color? color() =>
              (tester.widget<DecoratedBox>(decoration.first).decoration
                      as BoxDecoration)
                  .color;
          final off = dark ? const Color(0xFF636368) : const Color(0xFFA3A3A7);
          await show(false);
          expect(color(), off);
          expect(
            (tester.widget<DecoratedBox>(decoration.last).decoration
                    as BoxDecoration)
                .color,
            const Color(0xFFFCFCFF),
          );
          await show(true);
          expect(
            tester.widget<AnimatedContainer>(track).duration,
            const Duration(milliseconds: 150),
          );
          await tester.pump(const Duration(milliseconds: 75));
          expect(
            color(),
            Color.lerp(off, accent, const Cubic(.22, .25, 0, 1).transform(.5)),
          );
          await tester.pump(const Duration(milliseconds: 75));
          expect(color(), accent);
          await tester.pumpAndSettle();
          await show(false, inactiveColor: const Color(0xFFABCDEF));
          await tester.pumpAndSettle();
          expect(color(), const Color(0xFFABCDEF));
        },
      );
    }
    testWidgets('tap, semantics and keyboard', (tester) async {
      var value = false;
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (_, setState) => OneUiSwitch(
              value: value,
              focusNode: focus,
              semanticsLabel: 'Wi-Fi',
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      final finder = find.bySemanticsLabel('Wi-Fi');
      expect(
        tester
                .getSemantics(finder)
                .getSemanticsData()
                .flagsCollection
                .isToggled !=
            ui.Tristate.none,
        isTrue,
      );
      expect(
        tester
                .getSemantics(finder)
                .getSemanticsData()
                .flagsCollection
                .isToggled ==
            ui.Tristate.isTrue,
        isFalse,
      );
      await tester.tap(find.byType(OneUiSwitch));
      await tester.pumpAndSettle();
      expect(value, isTrue);
      expect(
        tester
                .getSemantics(finder)
                .getSemanticsData()
                .flagsCollection
                .isToggled ==
            ui.Tristate.isTrue,
        isTrue,
      );
      focus.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(value, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(value, isTrue);
    });

    testWidgets('horizontal drag and reduced motion', (tester) async {
      var value = false;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (_, setState) => OneUiSwitch(
              value: value,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
          reduced: true,
        ),
      );
      final center = tester.getCenter(find.byType(OneUiSwitch));
      final gesture = await tester.startGesture(center - const Offset(19, 0));
      await gesture.moveBy(const Offset(20, 0));
      await gesture.moveBy(const Offset(19, 0));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(value, isTrue);
      final thumb = find.descendant(
        of: find.byType(OneUiSwitch),
        matching: find.byWidgetPredicate(
          (w) => w is Align && w.alignment is AlignmentDirectional,
        ),
      );
      expect(
        tester.widget<Align>(thumb).alignment.resolve(TextDirection.ltr).x,
        1,
      );
      await tester.tap(find.byType(OneUiSwitch));
      await tester.pump();
      expect(
        tester.widget<Align>(thumb).alignment.resolve(TextDirection.ltr).x,
        -1,
      );
    });

    testWidgets('disabled switch has no tap action', (tester) async {
      await tester.pumpWidget(
        _host(
          const OneUiSwitch(
            value: true,
            onChanged: null,
            semanticsLabel: 'Disabled switch',
          ),
        ),
      );
      await tester.tap(find.byType(OneUiSwitch));
      final data = tester
          .getSemantics(find.bySemanticsLabel('Disabled switch'))
          .getSemanticsData();
      expect(data.flagsCollection.isEnabled == ui.Tristate.isTrue, isFalse);
      expect(data.hasAction(ui.SemanticsAction.tap), isFalse);
    });

    testWidgets(
      'dragging a switching thumb takes over at its visible position',
      (tester) async {
        for (final rtl in [false, true]) {
          final switchKey = ValueKey(rtl);
          var value = false;
          await tester.pumpWidget(
            _host(
              StatefulBuilder(
                builder: (_, setState) => OneUiSwitch(
                  key: switchKey,
                  value: value,
                  onChanged: (next) => setState(() => value = next),
                ),
              ),
              rtl: rtl,
            ),
          );
          final control = find.byKey(switchKey);
          final thumb = find.descendant(
            of: control,
            matching: find.byWidgetPredicate(
              (w) => w is Align && w.alignment is AlignmentDirectional,
            ),
          );
          double position() {
            final x = tester
                .widget<Align>(thumb)
                .alignment
                .resolve(rtl ? TextDirection.rtl : TextDirection.ltr)
                .x;
            return (1 + (rtl ? -x : x)) / 2;
          }

          await tester.tap(control);
          await tester.pump();
          // Let the thumb travel far enough for the 2dp reverse drag.
          await tester.pump(const Duration(milliseconds: 40));
          final before = position();
          expect(before, inExclusiveRange(2 / 12, .5));
          final gesture = await tester.startGesture(tester.getCenter(control));
          final sign = rtl ? 1.0 : -1.0;
          await gesture.moveBy(Offset(20 * sign, 0));
          await tester.pump();
          await gesture.moveBy(Offset(2 * sign, 0));
          await tester.pump();
          expect(position(), closeTo(before - 2 / 12, .01));

          await gesture.up();
          await tester.pumpAndSettle();
          expect(position(), 0);
          expect(value, isFalse);
        }
      },
    );
  });

  group('OneUiCheckbox', () {
    testWidgets('unchecked dark checkbox paints no checkmark path', (
      tester,
    ) async {
      bool? value = false;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (_, setState) => OneUiCheckbox(
              value: value,
              tristate: true,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
          dark: true,
        ),
      );
      final checkbox = find.byType(OneUiCheckbox);
      final drawing = find.descendant(
        of: checkbox,
        matching: find.byType(CustomPaint),
      );
      expect(drawing, paintsExactlyCountTimes(#drawPath, 0));
      await tester.tap(checkbox);
      await tester.pumpAndSettle();
      expect(drawing, paintsExactlyCountTimes(#drawPath, 1));
      await tester.tap(checkbox);
      await tester.pumpAndSettle();
      expect(drawing, paintsExactlyCountTimes(#drawPath, 1));
      await tester.tap(checkbox);
      await tester.pumpAndSettle();
      expect(drawing, paintsExactlyCountTimes(#drawPath, 0));
    });

    testWidgets('cycles tri-state and exposes mixed semantics', (tester) async {
      bool? value = false;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (_, setState) => OneUiCheckbox(
              value: value,
              tristate: true,
              semanticsLabel: 'Select all',
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      final finder = find.byType(OneUiCheckbox);
      await tester.tap(finder);
      await tester.pumpAndSettle();
      expect(value, isTrue);
      expect(
        tester
                .getSemantics(find.bySemanticsLabel('Select all'))
                .getSemanticsData()
                .flagsCollection
                .isChecked ==
            ui.CheckedState.isTrue,
        isTrue,
      );
      await tester.tap(finder);
      await tester.pumpAndSettle();
      expect(value, isNull);
      expect(
        tester
                .getSemantics(find.bySemanticsLabel('Select all'))
                .getSemanticsData()
                .flagsCollection
                .isChecked ==
            ui.CheckedState.mixed,
        isTrue,
      );
      await tester.tap(finder);
      await tester.pumpAndSettle();
      expect(value, isFalse);
      expect(tester.getSize(finder), const Size.square(40));
    });

    testWidgets('binary and disabled', (tester) async {
      bool? value = true;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (_, setState) => OneUiCheckbox(
              value: value,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(OneUiCheckbox));
      await tester.pumpAndSettle();
      expect(value, isFalse);
      await tester.pumpWidget(
        _host(const OneUiCheckbox(value: false, onChanged: null)),
      );
      await tester.tap(find.byType(OneUiCheckbox));
      expect(tester.takeException(), isNull);
    });
  });

  group('OneUiRadio', () {
    testWidgets('custom ring transitions without resizing the hit target', (
      tester,
    ) async {
      const outline = BorderSide(color: Color(0xFFA3A3A7), width: 1.5);
      const radio = OneUiRadio<int>(
        value: 1,
        groupValue: 0,
        inactiveBorder: outline,
        onChanged: null,
      );
      final control = find.byType(OneUiRadio<int>);
      BorderSide ring() {
        final circle = find.descendant(
          of: control,
          matching: find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.decoration is BoxDecoration &&
                (w.decoration! as BoxDecoration).border is Border,
          ),
        );
        final box =
            tester.widget<Container>(circle).decoration! as BoxDecoration;
        return (box.border! as Border).top;
      }

      await tester.pumpWidget(_host(radio));
      expect(tester.getSize(control), const Size.square(40));
      expect(ring(), outline);
      await tester.pumpWidget(
        _host(
          const OneUiRadio<int>(
            value: 1,
            groupValue: 1,
            inactiveBorder: outline,
            onChanged: null,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 40));
      expect(ring().width, inExclusiveRange(1.5, 2));
      await tester.pumpAndSettle();
      expect(ring().width, 2);
      expect(tester.getSize(control), const Size.square(40));
    });

    testWidgets('exclusive group selection and toggleable', (tester) async {
      int? selected = 1;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (_, setState) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OneUiRadio<int>(
                  value: 1,
                  groupValue: selected,
                  semanticsLabel: 'First',
                  onChanged: (v) => setState(() => selected = v),
                ),
                OneUiRadio<int>(
                  value: 2,
                  groupValue: selected,
                  toggleable: true,
                  semanticsLabel: 'Second',
                  onChanged: (v) => setState(() => selected = v),
                ),
                OneUiRadio<int>(
                  value: 3,
                  groupValue: selected,
                  onChanged: null,
                  semanticsLabel: 'Disabled radio',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.byType(OneUiRadio<int>).at(0));
      expect(selected, 1);
      await tester.tap(find.byType(OneUiRadio<int>).at(1));
      await tester.pumpAndSettle();
      expect(selected, 2);
      final data = tester
          .getSemantics(find.bySemanticsLabel('Second'))
          .getSemanticsData();
      expect(data.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
      expect(data.flagsCollection.isChecked == ui.CheckedState.isTrue, isTrue);
      await tester.tap(find.byType(OneUiRadio<int>).at(2));
      expect(selected, 2);
      await tester.tap(find.byType(OneUiRadio<int>).at(1));
      await tester.pumpAndSettle();
      expect(selected, isNull);
    });
  });

  group('OneUiSlider', () {
    testWidgets(
      'seek bar inactive color follows light and dark SESL defaults with overrides',
      (tester) async {
        for (final dark in [false, true]) {
          for (final override in <Color?>[null, const Color(0xFFABCDEF)]) {
            await tester.pumpWidget(
              _host(
                OneUiSlider(
                  style: OneUiSliderStyle.seekBar,
                  value: 0,
                  onChanged: (_) {},
                  inactiveColor: override,
                ),
                dark: dark,
              ),
            );
            final rail = find.descendant(
              of: find.byType(OneUiSlider),
              matching: find.byType(CustomPaint),
            );
            expect(
              rail,
              paints..rrect(
                color:
                    override ??
                    (dark ? const Color(0x26FCFCFF) : const Color(0x1A17171A)),
              ),
            );
          }
        }
      },
    );
    testWidgets('14dp track and thumb share both endpoints in LTR and RTL', (
      tester,
    ) async {
      for (final rtl in [false, true]) {
        for (final value in [0.0, 1.0]) {
          await tester.pumpWidget(
            _host(
              OneUiSlider(value: value, onChanged: (_) {}),
              rtl: rtl,
            ),
          );
          final track = find.descendant(
            of: find.byType(OneUiSlider),
            matching: find.byType(CustomPaint),
          );
          final trackRect = tester.getRect(track);
          final pill = RRect.fromRectAndRadius(
            Rect.fromLTWH(0, (trackRect.height - 14) / 2, trackRect.width, 14),
            const Radius.circular(7),
          );
          final pattern = paints..rrect(rrect: pill);
          if (value == 1) {
            pattern.rrect(rrect: pill, color: OneUiColors.primary);
          }
          expect(track, pattern);
          final thumb = tester.getRect(
            find.descendant(
              of: find.byType(OneUiSlider),
              matching: find.byType(AnimatedScale),
            ),
          );
          expect(thumb.size, const Size.square(20));
          if ((value == 0) != rtl) {
            expect(thumb.left, trackRect.left);
          } else {
            expect(thumb.right, trackRect.right);
          }
        }
      }
    });

    testWidgets('notched dots are 6dp with theme-aware neutral colors', (
      tester,
    ) async {
      for (final dark in [false, true]) {
        await tester.pumpWidget(
          _host(
            OneUiSlider(
              value: .5,
              style: OneUiSliderStyle.notched,
              showThumb: false,
              onChanged: (_) {},
            ),
            dark: dark,
          ),
        );
        final track = find.descendant(
          of: find.byType(OneUiSlider),
          matching: find.byType(CustomPaint),
        );
        final inactive = dark
            ? const Color(0x66FFFFFF)
            : const Color(0x4D000000);
        expect(track, paintsExactlyCountTimes(#drawCircle, 5));
        expect(
          track,
          paints
            ..circle(radius: 3, color: const Color(0x66FFFFFF))
            ..circle(radius: 3, color: const Color(0x66FFFFFF))
            ..circle(radius: 3, color: const Color(0x66FFFFFF))
            ..circle(radius: 3, color: inactive)
            ..circle(radius: 3, color: inactive),
        );
      }
    });

    testWidgets('tap, drag and change lifecycle', (tester) async {
      var value = 0.0;
      final starts = <double>[], ends = <double>[];
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (_, setState) => OneUiSlider(
              value: value,
              min: 0,
              max: 100,
              onChanged: (v) => setState(() => value = v),
              onChangeStart: starts.add,
              onChangeEnd: ends.add,
            ),
          ),
        ),
      );
      final rect = tester.getRect(find.byType(OneUiSlider));
      await tester.tapAt(rect.center);
      await tester.pumpAndSettle();
      expect(value, closeTo(50, 1));
      expect(starts, [0]);
      expect(ends.single, closeTo(50, 1));
      await tester.dragFrom(rect.center, const Offset(145, 0));
      await tester.pumpAndSettle();
      expect(value, greaterThan(90));
      expect(starts.length, 2);
      expect(ends.length, 2);
    });

    testWidgets('notched default divisions, no thumb and icon', (tester) async {
      var value = 0.0;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (_, setState) => OneUiSlider(
              value: value,
              style: OneUiSliderStyle.notched,
              icon: OneUiIcons.volumeUp,
              showThumb: false,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      final rect = tester.getRect(find.byType(OneUiSlider));
      await tester.tapAt(Offset(rect.left + rect.width * .72, rect.center.dy));
      await tester.pumpAndSettle();
      expect(value, .75);
      await tester.dragFrom(
        Offset(rect.left + rect.width * .72, rect.center.dy),
        const Offset(-110, 0),
      );
      await tester.pumpAndSettle();
      expect(value, .25);
      expect(_icon(OneUiIcons.volumeUp), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(OneUiSlider),
          matching: find.byType(AnimatedScale),
        ),
        findsNothing,
      );
    });

    testWidgets('RTL drag, keyboard and disabled slider', (tester) async {
      var value = 0.0;
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (_, setState) => OneUiSlider(
              value: value,
              divisions: 4,
              focusNode: focus,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
          rtl: true,
        ),
      );
      final rect = tester.getRect(find.byType(OneUiSlider));
      await tester.dragFrom(
        Offset(rect.right - 12, rect.center.dy),
        const Offset(-160, 0),
      );
      await tester.pumpAndSettle();
      expect(value, .5);
      focus.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(value, .75);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(value, .5);
      await tester.pumpWidget(
        _host(const OneUiSlider(value: .5, onChanged: null)),
      );
      await tester.tap(find.byType(OneUiSlider));
      expect(tester.widget<OneUiSlider>(find.byType(OneUiSlider)).value, .5);
    });
  });

  group('OneUiSearchBar', () {
    testWidgets('52dp default layout, optional leading icon and voice action', (
      tester,
    ) async {
      await tester.pumpWidget(_host(const OneUiSearchBar()));
      expect(tester.getSize(find.byType(OneUiSearchBar)).height, 52);
      expect(_icon(OneUiIcons.search), findsNothing);
      expect(_icon(OneUiIcons.mic), findsOneWidget);

      await tester.pumpWidget(
        _host(
          const OneUiSearchBar(showLeadingIcon: true, showVoiceIcon: false),
        ),
      );
      expect(_icon(OneUiIcons.search), findsOneWidget);
      expect(_icon(OneUiIcons.mic), findsNothing);

      var voicePresses = 0;
      await tester.pumpWidget(
        _host(
          OneUiSearchBar(
            showVoiceIcon: false,
            onVoicePressed: () => voicePresses++,
          ),
        ),
      );
      await tester.tap(_icon(OneUiIcons.mic));
      await tester.pumpAndSettle();
      expect(voicePresses, 1);
      await tester.pumpWidget(
        _host(
          OneUiSearchBar(enabled: false, onVoicePressed: () => voicePresses++),
        ),
      );
      await tester.tap(_icon(OneUiIcons.mic));
      expect(voicePresses, 1);
    });

    testWidgets(
      'Galaxy AI has a tinted pill and gradient text and microphone',
      (tester) async {
        await tester.pumpWidget(
          _host(const OneUiSearchBar(style: OneUiSearchBarStyle.galaxyAi)),
        );
        final gradientSurface = find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).gradient != null,
        );
        final decoration =
            tester.widget<DecoratedBox>(gradientSurface).decoration
                as BoxDecoration;
        final colors = OneUiThemeData.light().colorScheme;
        expect((decoration.gradient! as LinearGradient).colors, [
          Color.alphaBlend(
            OneUiColors.galaxyAiStart.withValues(alpha: .12),
            colors.containerBackground,
          ),
          Color.alphaBlend(
            OneUiColors.galaxyAiEnd.withValues(alpha: .12),
            colors.containerBackground,
          ),
        ]);
        expect(find.byType(ShaderMask), findsNWidgets(2));
        await tester.enterText(find.byType(EditableText), 'Galaxy');
        await tester.pumpAndSettle();
        final editor = tester.widget<EditableText>(find.byType(EditableText));
        expect(editor.controller.text, 'Galaxy');
        expect(editor.style.foreground?.shader, isNotNull);
      },
    );

    testWidgets('collapsed microphone invokes voice without expanding', (
      tester,
    ) async {
      var voicePresses = 0;
      final expansionChanges = <bool>[];
      await tester.pumpWidget(
        _host(
          OneUiCollapsedSearch(
            onVoicePressed: () => voicePresses++,
            onExpandedChanged: expansionChanges.add,
          ),
        ),
      );
      expect(_icon(OneUiIcons.search), findsOneWidget);
      expect(_icon(OneUiIcons.mic), findsOneWidget);
      await tester.tap(_icon(OneUiIcons.mic));
      await tester.pumpAndSettle();
      expect(voicePresses, 1);
      expect(expansionChanges, isEmpty);
      expect(find.byType(EditableText), findsNothing);
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(expansionChanges, [true]);
      expect(tester.getSize(find.byType(OneUiSearchBar)).height, 52);
      expect(_icon(OneUiIcons.search), findsNothing);
      await tester.tap(_icon(OneUiIcons.mic));
      await tester.pumpAndSettle();
      expect(voicePresses, 2);
      expect(expansionChanges, [true]);
    });

    testWidgets('typing, clear, submit and blur mode', (tester) async {
      final changes = <String>[], submissions = <String>[];
      var clears = 0;
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _host(
          OneUiSearchBar(
            controller: controller,
            useBlur: true,
            onChanged: changes.add,
            onSubmitted: submissions.add,
            onClear: () => clears++,
          ),
        ),
      );
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(_icon(OneUiIcons.close), findsNothing);
      await tester.tap(find.byType(EditableText));
      await tester.enterText(find.byType(EditableText), 'Galaxy');
      await tester.pumpAndSettle();
      expect(changes.last, 'Galaxy');
      expect(_icon(OneUiIcons.close), findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(submissions, ['Galaxy']);
      await tester.tap(_icon(OneUiIcons.close));
      await tester.pumpAndSettle();
      expect(clears, 1);
      expect(controller.text, isEmpty);
      expect(changes.last, '');
      expect(_icon(OneUiIcons.close), findsNothing);
    });

    testWidgets('controlled expansion reports intent without changing state', (
      tester,
    ) async {
      final changes = <bool>[];
      var expanded = false;
      late StateSetter rebuild;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (_, setState) {
              rebuild = setState;
              return OneUiCollapsedSearch(
                expanded: expanded,
                onExpandedChanged: changes.add,
              );
            },
          ),
          reduced: true,
        ),
      );
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(changes, [true]);
      expect(find.byType(EditableText), findsNothing);
      rebuild(() => expanded = true);
      await tester.pumpAndSettle();
      expect(find.byType(EditableText), findsOneWidget);
      await tester.tap(_icon(OneUiIcons.back));
      await tester.pumpAndSettle();
      expect(changes, [true, false]);
      expect(find.byType(EditableText), findsOneWidget);
      rebuild(() => expanded = false);
      await tester.pumpAndSettle();
      expect(find.byType(EditableText), findsNothing);
    });

    testWidgets('disabled search ignores clear and trailing actions', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'Query');
      addTearDown(controller.dispose);
      var taps = 0;
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        _host(
          OneUiSearchBar(
            enabled: false,
            controller: controller,
            focusNode: focus,
            onClear: () => taps++,
            trailing: GestureDetector(
              onTap: () => taps++,
              child: const SizedBox.square(dimension: 24, child: Text('Mic')),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Mic'), warnIfMissed: false);
      await tester.tap(_icon(OneUiIcons.close));
      await tester.tap(find.byType(EditableText), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(taps, 0);
      expect(controller.text, 'Query');
      expect(focus.hasFocus, isFalse);
    });

    testWidgets('collapsed search expands and retains query after collapse', (
      tester,
    ) async {
      final expanded = <bool>[];
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _host(
          OneUiCollapsedSearch(
            controller: controller,
            onExpandedChanged: expanded.add,
          ),
        ),
      );
      expect(find.byType(EditableText), findsNothing);
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.byType(OneUiSearchBar), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'Settings');
      await tester.pumpAndSettle();
      await tester.tap(_icon(OneUiIcons.back));
      await tester.pumpAndSettle();
      expect(find.byType(EditableText), findsNothing);
      expect(controller.text, 'Settings');
      expect(expanded, [true, false]);
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'Settings',
      );
    });
  });

  group('OneUiTextField', () {
    testWidgets('tap focuses, typing, limit and focused border', (
      tester,
    ) async {
      final focus = FocusNode();
      final controller = TextEditingController();
      addTearDown(focus.dispose);
      addTearDown(controller.dispose);
      final changes = <String>[];
      await tester.pumpWidget(
        _host(
          OneUiTextField(
            label: 'Name',
            hintText: 'Enter name',
            helperText: 'Required',
            maxLength: 5,
            focusNode: focus,
            controller: controller,
            onChanged: changes.add,
          ),
        ),
      );
      expect(find.text('Required'), findsOneWidget);
      await tester.tap(find.byType(EditableText));
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isTrue);
      final container = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(OneUiTextField),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final shape =
          (container.decoration! as ShapeDecoration).shape
              as OneUiSquircleBorder;
      expect(shape.side.color, OneUiColors.primary);
      await tester.enterText(find.byType(EditableText), 'Samsung');
      await tester.pumpAndSettle();
      expect(controller.text, 'Samsu');
      expect(changes.last, 'Samsu');
    });

    testWidgets('obscure and error style', (tester) async {
      await tester.pumpWidget(
        _host(
          const OneUiTextField(
            obscureText: true,
            errorText: 'Incorrect password',
          ),
        ),
      );
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).obscureText,
        isTrue,
      );
      expect(
        tester.widget<Text>(find.text('Incorrect password')).style?.color,
        OneUiTheme.of(tester.element(find.text('Incorrect password')))
            .colorScheme
            .error,
      );
      final container = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(OneUiTextField),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final shape =
          (container.decoration! as ShapeDecoration).shape
              as OneUiSquircleBorder;
      expect(
        shape.side.color,
        OneUiTheme.of(tester.element(find.byType(OneUiTextField)))
            .colorScheme
            .error,
      );
    });

    testWidgets('disabled and readOnly', (tester) async {
      final focus = FocusNode();
      final controller = TextEditingController(text: 'Original');
      addTearDown(focus.dispose);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _host(
          OneUiTextField(
            enabled: false,
            controller: controller,
            focusNode: focus,
          ),
        ),
      );
      await tester.tap(find.byType(OneUiTextField));
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isFalse);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).readOnly,
        isTrue,
      );
      await tester.pumpWidget(
        _host(
          OneUiTextField(
            readOnly: true,
            controller: controller,
            focusNode: focus,
          ),
        ),
      );
      await tester.tap(find.byType(EditableText));
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isTrue);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).readOnly,
        isTrue,
      );
      expect(controller.text, 'Original');
    });
  });
}
