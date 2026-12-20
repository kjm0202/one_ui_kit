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
  TextDirection direction = TextDirection.ltr,
}) async {
  await tester.pumpWidget(
    OneUiApp(
      themeMode: OneUiThemeMode.dark,
      home: MediaQuery(
        data: MediaQueryData(
          devicePixelRatio: 3,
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

void main() {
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
