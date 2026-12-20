import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Finder _action(String name) => find.byWidgetPredicate(
  (widget) => widget is OneUiTappable && widget.semanticsLabel == name,
);

Future<void> _show(
  WidgetTester tester,
  OneUiClockActions controls, {
  double width = 360,
  double scale = 1,
  Size screen = Size.zero,
  OneUiThemeMode mode = OneUiThemeMode.dark,
  TextDirection direction = TextDirection.ltr,
}) async {
  await tester.pumpWidget(
    OneUiApp(
      themeMode: mode,
      home: MediaQuery(
        data: MediaQueryData(
          devicePixelRatio: 3,
          size: screen,
          textScaler: TextScaler.linear(scale),
        ),
        child: Directionality(
          textDirection: direction,
          child: Center(
            child: SizedBox(width: width, child: controls),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Color _fill(WidgetTester t, String label) {
  final button = find.descendant(
    of: _action(label),
    matching: find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration! as BoxDecoration).shape == BoxShape.circle,
    ),
  );
  return (t.widget<Container>(button).decoration! as BoxDecoration).color!;
}

void main() {
  testWidgets('Clock Compose and timer layer lists resolve each background', (
    t,
  ) async {
    // ClockPackage StopwatchButtonsKt and timer.xml's *_btn_background.
    for (final dark in [false, true]) {
      final mode = dark ? OneUiThemeMode.dark : OneUiThemeMode.light;
      for (final phase in OneUiClockPhase.values) {
        final running = phase == OneUiClockPhase.running;
        final ready = phase == OneUiClockPhase.ready;
        final expected = running
            ? (dark ? 0xFF642E2D : 0xFFF7D8D7)
            : (dark ? 0xFF3A3A6A : 0xFFC8C8F6);
        await _show(
          t,
          OneUiClockActions.stopwatch(
            phase: phase,
            primary: 'Action',
            secondary: 'Lap',
            onPrimary: () {},
            onSecondary: ready ? null : () {},
          ),
          mode: mode,
        );
        expect(_fill(t, 'Action').toARGB32(), expected);
        expect(
          _fill(t, 'Lap').toARGB32(),
          dark
              ? (ready ? 0x664F4F4F : 0x994F4F4F)
              : (ready ? 0xC2FFFFFF : 0xD6FFFFFF),
        );
        await _show(
          t,
          OneUiClockActions.timer(
            phase: phase,
            primary: 'Action',
            secondary: ready ? null : 'Cancel',
            onPrimary: () {},
            onSecondary: ready ? null : () {},
          ),
          mode: mode,
          screen: const Size(360, 780),
        );
        expect(
          _fill(t, 'Action').toARGB32(),
          dark
              ? expected
              : running
              ? 0xFFF7DAD9
              : 0xFFCBCBF6,
        );
        if (!ready) {
          expect(_fill(t, 'Cancel').toARGB32(), dark ? 0x994F4F4F : 0xD6FFFFFF);
          expect(
            t.getTopLeft(_action('Action')).dx -
                t.getTopRight(_action('Cancel')).dx,
            90,
          );
        }
      }
      await _show(
        t,
        const OneUiClockActions.timer(primary: 'Start'),
        mode: mode,
      );
      expect(_fill(t, 'Start').toARGB32(), dark ? 0x663A3A6A : 0x66CBCBF6);
    }
  });

  testWidgets('Phone clock applies orientation and smallest-width scaling', (
    t,
  ) async {
    for (final controls in [
      const OneUiClockActions.timer(primary: 'Start'),
      const OneUiClockActions.stopwatch(primary: 'Start', secondary: 'Lap'),
    ]) {
      for (final (size, diameter) in [
        (const Size(360, 780), 98.0),
        (const Size(780, 360), 88.0),
        (const Size(324, 720), controls.secondary == null ? 264 / 3 : 265 / 3),
        (const Size(720, 324), controls.secondary == null ? 237 / 3 : 238 / 3),
      ]) {
        await _show(t, controls, screen: size, width: size.width);
        expect(t.getSize(_action('Start')).width, closeTo(diameter, 0.001));
      }
    }
  });

  testWidgets(
    'Stopwatch portrait spacing stays at 10% of the window less 72dp',
    (t) async {
      for (final phase in OneUiClockPhase.values) {
        await _show(
          t,
          OneUiClockActions.stopwatch(
            phase: phase,
            primary: 'Action',
            secondary: 'Auxiliary',
          ),
          screen: const Size(360, 780),
        );
        final origin = t.getTopLeft(find.byType(OneUiClockActions));
        expect(
          t.getTopLeft(_action('Auxiliary')).dx - origin.dx,
          closeTo(86 / 3, .001),
        );
        expect(
          t.getCenter(_action('Action')).dx - origin.dx,
          closeTo(847 / 3, .001),
        );
      }
    },
  );

  testWidgets('Stopwatch keeps Lap disabled and centers the Start label', (
    t,
  ) async {
    var starts = 0;
    await _show(
      t,
      OneUiClockActions.stopwatch(
        primary: '시작',
        secondary: '구간 기록',
        onPrimary: () => starts++,
      ),
    );
    final lap = _action('구간 기록');
    final start = _action('시작');
    expect(t.getSemantics(lap).label, '구간 기록');
    expect(t.getSemantics(start).label, '시작');
    expect(
      t.getSemantics(lap),
      isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
    );
    expect(
      t.getSemantics(start),
      isSemantics(isButton: true, isEnabled: true, hasTapAction: true),
    );
    expect(t.getSize(lap), const Size.square(98));
    expect(t.getCenter(start).dx - t.getCenter(lap).dx, 204);
    for (final label in ['구간 기록', '시작']) {
      final text = find.text(label);
      final style = t.widget<Text>(text).style!;
      expect(style.fontSize, 16);
      expect(style.fontWeight, FontWeight.w600);
      final x = (t.getTopLeft(text).dx - t.getTopLeft(_action(label)).dx) * 3;
      expect(x, closeTo(x.round(), .001));
    }
    final lapOpacity = find.ancestor(
      of: find.text('구간 기록'),
      matching: find.byType(Opacity),
    );
    expect(t.widget<Opacity>(lapOpacity.first).opacity, .6);
    await t.tap(lap, warnIfMissed: false);
    expect(starts, 0);
    await t.tap(start);
    await t.pumpAndSettle();
    expect(starts, 1);
  });

  testWidgets('A single timer action supports focus and keyboard activation', (
    t,
  ) async {
    var starts = 0;
    await _show(
      t,
      OneUiClockActions.timer(primary: 'Start', onPrimary: () => starts++),
    );
    expect(find.byType(OneUiTappable), findsOneWidget);
    expect(t.getSemantics(_action('Start')).label, 'Start');
    expect(
      t.getCenter(_action('Start')),
      t.getCenter(find.byType(OneUiClockActions)),
    );
    expect(t.widget<Text>(find.text('Start')).style!.fontSize, 17);
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(starts, 1);
  });

  testWidgets('Running and paused controls keep round targets in narrow RTL', (
    t,
  ) async {
    for (final phase in [OneUiClockPhase.running, OneUiClockPhase.paused]) {
      for (final width in [360.0, 250.0, 172.0]) {
        var secondaryTaps = 0;
        await _show(
          t,
          OneUiClockActions.timer(
            primary: '일시정지',
            secondary: '타이머 취소',
            onPrimary: () {},
            onSecondary: () => secondaryTaps++,
            phase: phase,
          ),
          width: width,
          scale: 2.5,
          direction: TextDirection.rtl,
        );
        final primary = t.getRect(_action('일시정지'));
        final secondary = t.getRect(_action('타이머 취소'));
        expect(t.getSemantics(_action('일시정지')).label, '일시정지');
        expect(t.getSemantics(_action('타이머 취소')).label, '타이머 취소');
        expect(primary.size, Size.square(width < 208 ? 80 : 98));
        expect(secondary.size, primary.size);
        expect(secondary.left - primary.right, greaterThanOrEqualTo(12));
        expect(t.takeException(), isNull);
        await t.tapAt(secondary.center);
        await t.pumpAndSettle();
        expect(secondaryTaps, 1);
      }
    }
  });
}
