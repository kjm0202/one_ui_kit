import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _row = ValueKey('press-row');

Widget _host({
  required VoidCallback onTap,
  VoidCallback? onLongPress,
  bool enabled = true,
  bool reduced = false,
  bool visible = true,
  bool dark = false,
  double pressScale = .96,
  Duration pressDuration = const Duration(milliseconds: 100),
  Duration releaseDuration = const Duration(milliseconds: 350),
  Curve pressCurve = Curves.linear,
  Curve? releaseCurve,
  bool listRipple = false,
}) => OneUiApp(
  themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: TickerMode(
      enabled: visible,
      child: ListView(
        children: [
          OneUiTappable(
            key: _row,
            enabled: enabled,
            onTap: onTap,
            onLongPress: onLongPress,
            pressScale: pressScale,
            pressDuration: pressDuration,
            releaseDuration: releaseDuration,
            pressCurve: pressCurve,
            releaseCurve: releaseCurve,
            listRipple: listRipple,
            child: const SizedBox(height: 84),
          ),
          const SizedBox(height: 1200),
        ],
      ),
    ),
  ),
);

double _scale(WidgetTester tester) => tester
    .widget<ScaleTransition>(
      find.descendant(
        of: find.byKey(_row),
        matching: find.byType(ScaleTransition),
      ),
    )
    .scale
    .value;

bool _scaling(WidgetTester tester) => tester
    .widget<ScaleTransition>(
      find.descendant(
        of: find.byKey(_row),
        matching: find.byType(ScaleTransition),
      ),
    )
    .scale
    .isAnimating;

Color? _paintedOverlay(WidgetTester tester, Finder surface) {
  final feedback = find.descendant(
    of: surface,
    matching: find.byType(AnimatedContainer),
  );
  final paint = find.descendant(
    of: feedback,
    matching: find.byWidgetPredicate(
      (w) => w is DecoratedBox && w.position == DecorationPosition.background,
    ),
  );
  return (tester.widget<DecoratedBox>(paint).decoration as ShapeDecoration)
      .color;
}

double _paintedAlpha(WidgetTester tester, Finder surface) =>
    _paintedOverlay(tester, surface)?.a ?? 0;

void main() {
  test('default recoil uses the official SESL timings and curves', () {
    const tappable = OneUiTappable(child: SizedBox());
    expect(tappable.pressScale, .96);
    expect(tappable.pressDuration, const Duration(milliseconds: 100));
    expect(tappable.releaseDuration, const Duration(milliseconds: 350));
    expect(tappable.pressCurve, Curves.linear);
    expect(tappable.releaseCurve, const Cubic(.22, .25, 0, 1));
  });

  testWidgets(
    'a quick tap calls back immediately and paints visible feedback',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(_host(onTap: () => taps++, onLongPress: () {}));
      await tester.tap(find.byKey(_row));
      expect(taps, 1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      expect(_scale(tester), lessThan(.995));
      await tester.pumpAndSettle();
      expect(_scale(tester), 1);
      await tester.pumpWidget(_host(onTap: () => taps++, pressScale: 1));
      await tester.tap(find.byKey(_row));
      expect(taps, 2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      expect(_paintedAlpha(tester, find.byKey(_row)), greaterThan(0));
      expect(_scale(tester), 1);
      await tester.pumpAndSettle();
      expect(_paintedAlpha(tester, find.byKey(_row)), 0);
    },
  );

  for (final dark in [false, true]) {
    testWidgets(
      'sesl_default_button_recoil_background truncates the resolved tint, dark=$dark',
      (tester) async {
        final manager = FocusManager.instance;
        final strategy = manager.highlightStrategy;
        manager.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
        addTearDown(() => manager.highlightStrategy = strategy);
        await tester.pumpWidget(
          OneUiApp(
            themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
            home: Center(
              child: OneUiButton(label: 'Target', onPressed: () {}),
            ),
          ),
        );
        final target = find.byType(OneUiButton);
        Focus.of(tester.element(find.text('Target'))).requestFocus();
        await tester.pumpAndSettle();
        expect(
          _paintedOverlay(tester, target)?.toARGB32(),
          dark ? 0x28FFFFFF : 0x14000000,
        );
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);
        await mouse.moveTo(tester.getCenter(target));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          _paintedOverlay(tester, target)?.toARGB32(),
          dark ? 0x1EFFFFFF : 0x0F000000,
        );
        await mouse.down(tester.getCenter(target));
        await tester.pumpAndSettle();
        expect(
          _paintedOverlay(tester, target)?.toARGB32(),
          dark ? 0x33FFFFFF : 0x1A000000,
        );
        await mouse.up();
        await tester.pumpAndSettle();
      },
    );
  }
  testWidgets('dark press overlay preserves its hue throughout a fade', (
    tester,
  ) async {
    await tester.pumpWidget(_host(onTap: () {}, dark: true));
    final row = find.byKey(_row);
    final gesture = await tester.startGesture(tester.getCenter(row));
    await tester.pump(const Duration(milliseconds: 110));
    await tester.pump(const Duration(milliseconds: 40));
    final entering = _paintedOverlay(tester, row)!;
    final enteringScale = _scale(tester);
    expect(entering.a, inExclusiveRange(0, OneUiColors.darkPressedOverlay.a));
    expect(entering.withValues(alpha: 1), OneUiColors.white);
    await gesture.cancel();
    await tester.pump();
    expect(_paintedAlpha(tester, row), closeTo(entering.a, .0001));
    expect(_scale(tester), closeTo(enteringScale, .0001));
    await tester.pump(const Duration(milliseconds: 40));
    final leaving = _paintedOverlay(tester, row)!;
    final progress = OneUiMotion.standard.transform(40 / 350);
    // SeslRecoilDrawable releases independently of the state-list animator.
    const exit = Cubic(.17, .17, .67, 1);
    expect(
      leaving.a,
      closeTo(entering.a * (1 - exit.transform(40 / 350)), .001),
    );
    expect(
      _scale(tester),
      closeTo(enteringScale + (1 - enteringScale) * progress, .001),
    );
    expect(leaving.withValues(alpha: 1), OneUiColors.white);
    await tester.pumpAndSettle();
    expect(_paintedAlpha(tester, row), 0);
  });

  testWidgets('list tint and scale reverse independently without a jump', (
    t,
  ) async {
    void tap() {}
    final row = find.byKey(_row);
    for (final custom in [false, true]) {
      final exit = custom ? Curves.linear : null;
      Widget host() => _host(onTap: tap, listRipple: true, releaseCurve: exit);
      await t.pumpWidget(host());
      final finger = await t.startGesture(t.getCenter(row));
      await t.pump(const Duration(milliseconds: 110));
      await t.pump(const Duration(milliseconds: 40));
      final tint = _paintedAlpha(t, row);
      final scale = _scale(t);
      expect(tint, closeTo(26 / 255 * .4, .001));
      expect(scale, closeTo(1 - .04 * .4, .001));
      await finger.cancel();
      await t.pump();
      expect(_paintedAlpha(t, row), closeTo(tint, .0001));
      expect(_scale(t), closeTo(scale, .0001));
      await t.pump(const Duration(milliseconds: 70));
      await t.pumpWidget(host());
      await t.pump(const Duration(milliseconds: 105));
      final colorT = (exit ?? const Cubic(.17, .17, .67, 1)).transform(.5);
      final scaleT = (exit ?? const Cubic(.22, .25, 0, 1)).transform(.5);
      expect(_paintedAlpha(t, row), closeTo(tint * (1 - colorT), .0001));
      expect(_scale(t), closeTo(scale + (1 - scale) * scaleT, .0001));
      await t.pumpAndSettle();
    }
  });

  testWidgets(
    'list hover takes priority over focus without removing the ring',
    (t) async {
      const child = Key('list content');
      final manager = FocusManager.instance;
      final strategy = manager.highlightStrategy;
      manager.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
      addTearDown(() => manager.highlightStrategy = strategy);
      final row = find.byKey(_row);
      final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      var taps = 0;
      Widget host({bool enabled = true}) => OneUiApp(
        home: Center(
          child: OneUiTappable(
            key: _row,
            onTap: () => taps++,
            enabled: enabled,
            listRipple: true,
            pressedOverlay: const Color(0x80123456),
            child: const SizedBox(key: child, width: 160, height: 54),
          ),
        ),
      );
      void check(int alpha) {
        expect(_paintedOverlay(t, row)?.toARGB32(), (alpha << 24) | 0x123456);
        final decoration =
            t
                    .widget<AnimatedContainer>(
                      find.descendant(
                        of: row,
                        matching: find.byType(AnimatedContainer),
                      ),
                    )
                    .foregroundDecoration
                as ShapeDecoration?;
        expect((decoration!.shape as OutlinedBorder).side.width, 2);
      }

      await t.pumpWidget(host());
      Focus.of(t.element(find.byKey(child))).requestFocus();
      await t.pumpAndSettle();
      check(102);
      final center = t.getCenter(row);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(center);
      await t.pumpAndSettle();
      check(76);
      final finger = await t.startGesture(center);
      await t.pumpAndSettle();
      check(128);
      await finger.cancel();
      await t.pumpAndSettle();
      check(76);
      await mouse.moveTo(Offset.zero);
      await t.pumpAndSettle();
      check(102);
      await t.pumpWidget(host(enabled: false));
      await t.pumpAndSettle();
      expect(_paintedAlpha(t, row), 0);
      expect(taps, 0);
      await mouse.removePointer();
    },
  );

  testWidgets('reduced motion ends a running list fade on the first frame', (
    t,
  ) async {
    void tap() {}
    final row = find.byKey(_row);
    await t.pumpWidget(_host(onTap: tap, listRipple: true));
    final finger = await t.startGesture(t.getCenter(row));
    await t.pump(const Duration(milliseconds: 110));
    await t.pump(const Duration(milliseconds: 110));
    await finger.cancel();
    await t.pump();
    await t.pump(const Duration(milliseconds: 40));
    expect(_paintedAlpha(t, row), greaterThan(0));
    expect(_scale(t), lessThan(1));
    await t.pumpWidget(_host(onTap: tap, listRipple: true, reduced: true));
    expect(_paintedAlpha(t, row), 0);
    expect(_scale(t), 1);
    await t.pumpAndSettle();
  });

  testWidgets(
    'motion preference change preserves a focused editor and selection',
    (t) async {
      const edit = Key('editable');
      const pad = Key('touch area');
      final text = TextEditingController(text: 'sample text');
      final focus = FocusNode();
      addTearDown(text.dispose);
      addTearDown(focus.dispose);
      Widget host(bool reduced) => OneUiApp(
        home: MediaQuery(
          data: MediaQueryData(
            disableAnimations: reduced,
            size: const Size(800, 600),
          ),
          child: Center(
            child: OneUiTappable(
              listRipple: true,
              key: _row,
              onTap: () {},
              child: SizedBox(
                width: 200,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    EditableText(
                      key: edit,
                      controller: text,
                      focusNode: focus,
                      showCursor: false,
                      style: const TextStyle(fontSize: 16),
                      cursorColor: const Color(0xff111111),
                      backgroundCursorColor: const Color(0xffcccccc),
                    ),
                    // A bare SizedBox does not participate in hit testing.
                    // The browser would treat this as a tap outside the field.
                    const TextFieldTapRegion(
                      child: ColoredBox(
                        color: Color(0x00000000),
                        child: SizedBox(key: pad, width: 160, height: 48),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpWidget(host(false));
      final editor = find.byKey(edit);
      await t.showKeyboard(editor);
      final state = t.state<EditableTextState>(editor);
      final render = state.renderEditable;
      for (final range in const [
        TextSelection.collapsed(offset: 3),
        TextSelection(baseOffset: 1, extentOffset: 5),
      ]) {
        text.selection = range;
        await t.pump();
        final finger = await t.startGesture(t.getCenter(find.byKey(pad)));
        await t.pump(const Duration(milliseconds: 110));
        await t.pump(const Duration(milliseconds: 110));
        expect(_scale(t), closeTo(.96, .001));
        await finger.cancel();
        await t.pump();
        await t.pump(const Duration(milliseconds: 30));
        expect(focus.hasPrimaryFocus, isTrue, reason: 'before motion changes');
        expect(render.selection, range);
        for (final reduced in [true, false]) {
          await t.pumpWidget(host(reduced));
          expect(_scale(t), 1);
          expect(t.state<EditableTextState>(editor), same(state));
          expect(state.renderEditable, same(render));
          expect(focus.hasPrimaryFocus, isTrue);
          expect(t.testTextInput.isVisible, isTrue);
          expect(render.selection, range);
          expect(text.text, 'sample text');
        }
      }
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Clock-style motion is an asymmetric color-only fade', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        onTap: () => taps++,
        pressScale: 1,
        pressDuration: const Duration(milliseconds: 100),
        releaseDuration: const Duration(milliseconds: 300),
        pressCurve: Curves.linear,
        releaseCurve: Curves.linear,
      ),
    );
    final button = find.byKey(_row);
    final gesture = await tester.startGesture(tester.getCenter(button));
    await tester.pump(const Duration(milliseconds: 110));
    const pressed = 26 / 255;
    await tester.pump(const Duration(milliseconds: 50));
    expect(_paintedAlpha(tester, button), closeTo(pressed / 2, .001));
    await tester.pump(const Duration(milliseconds: 50));
    expect(_paintedAlpha(tester, button), closeTo(pressed, .001));
    expect(_scale(tester), 1);
    await gesture.cancel();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(_paintedAlpha(tester, button), closeTo(pressed / 2, .001));
    expect(_scale(tester), 1);
    expect(taps, 0);
    await tester.pump(const Duration(milliseconds: 150));
    expect(_paintedAlpha(tester, button), 0);
  });

  testWidgets('settings row reaches sampled contrast on hold and quick tap', (
    tester,
  ) async {
    var taps = 0;
    const target = ValueKey('motion row');
    await tester.pumpWidget(
      OneUiApp(
        darkTheme: OneUiThemeData.dark(),
        themeMode: OneUiThemeMode.light,
        home: ListView(
          children: [
            OneUiCardGroup(
              margin: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                OneUiListTile(
                  key: target,
                  title: 'Motion',
                  onTap: () => taps++,
                ),
                OneUiListTile(title: 'Eye comfort', onTap: () {}),
              ],
            ),
          ],
        ),
      ),
    );
    final row = find.byKey(target);
    final adjacent = find.widgetWithText(OneUiListTile, 'Eye comfort');
    final bounds = tester.getRect(row);
    final gesture = await tester.startGesture(bounds.center);
    await tester.pump(const Duration(milliseconds: 110));
    const pressed = 27 / 255;
    await tester.pump(const Duration(milliseconds: 50));
    expect(_paintedAlpha(tester, row), closeTo(pressed / 2, .001));
    await tester.pump(const Duration(milliseconds: 50));
    expect(_paintedAlpha(tester, row), closeTo(pressed, .001));
    expect(
      Color.alphaBlend(
        _paintedOverlay(tester, row)!,
        OneUiColors.lightContainerBackground,
      ).toARGB32(),
      0xFFE1E1E4,
    );
    expect(_paintedAlpha(tester, adjacent), 0);
    expect(tester.getRect(row), bounds);
    await gesture.cancel();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 175));
    expect(
      _paintedAlpha(tester, row),
      closeTo(pressed * (1 - OneUiMotion.sineOut33.transform(.5)), .001),
    );
    await tester.pump(const Duration(milliseconds: 175));
    expect(_paintedAlpha(tester, row), 0);
    expect(taps, 0);

    await tester.tap(row);
    expect(taps, 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 49));
    expect(_paintedAlpha(tester, row), closeTo(pressed, .005));
    expect(tester.getRect(row), bounds);
    await tester.pumpAndSettle();
    expect(_paintedAlpha(tester, row), 0);
  });

  testWidgets('scrolling a row never synthesizes tap feedback on release', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(_host(onTap: () => taps++));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_row)),
    );
    await gesture.moveBy(const Offset(0, -24));
    await tester.pump();
    expect(_scale(tester), 1);
    await gesture.up();
    await tester.pump();
    expect(_scaling(tester), isFalse);
    await tester.pump(const Duration(milliseconds: 32));
    expect(_scale(tester), 1);
    expect(taps, 0);
    final held = await tester.startGesture(tester.getCenter(find.byKey(_row)));
    await tester.pump(const Duration(milliseconds: 110));
    await tester.pump(const Duration(milliseconds: 180));
    expect(_scale(tester), closeTo(.96, .001));
    await held.moveBy(const Offset(0, -24));
    await tester.pump();
    expect(_scaling(tester), isTrue);
    expect(_scale(tester), closeTo(.96, .001));
    await tester.pump(const Duration(milliseconds: 32));
    expect(_scale(tester), greaterThan(.96));
    await held.up();
    await tester.pumpAndSettle();
    expect(_scale(tester), 1);
    expect(taps, 0);
  });

  testWidgets('cancelling an accepted long press releases the row', (
    tester,
  ) async {
    var taps = 0, longs = 0;
    await tester.pumpWidget(
      _host(onTap: () => taps++, onLongPress: () => longs++),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_row)),
    );
    await tester.pump(const Duration(milliseconds: 550));
    await tester.pump(const Duration(milliseconds: 180));
    expect(longs, 1);
    expect(_scale(tester), closeTo(.96, .001));
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(_scale(tester), 1);
    expect(taps, 0);
  });

  testWidgets('a quick tap is already settled when frames resume late', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(_host(onTap: () => taps++));
    await tester.tap(find.byKey(_row));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(taps, 1);
    expect(_scale(tester), 1);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets(
    'hiding or disabling a pressed row leaves no feedback to resume',
    (tester) async {
      void tap() {}
      await tester.pumpWidget(_host(onTap: tap));
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(_row)),
      );
      await tester.pump(const Duration(milliseconds: 110));
      await tester.pump(const Duration(milliseconds: 180));
      expect(_scale(tester), closeTo(.96, .001));
      await tester.pumpWidget(_host(onTap: tap, visible: false));
      await tester.pumpWidget(_host(onTap: tap));
      expect(_scaling(tester), isFalse);
      await gesture.cancel();
      await tester.tap(find.byKey(_row));
      await tester.pumpWidget(_host(onTap: tap, enabled: false));
      expect(_scaling(tester), isFalse);
      await tester.pumpAndSettle();
      expect(_scale(tester), 1);

      await tester.pumpWidget(_host(onTap: tap, reduced: true));
      await tester.tap(find.byKey(_row));
      await tester.pump();
      expect(_scaling(tester), isFalse);
      expect(_scale(tester), 1);
    },
  );
}
