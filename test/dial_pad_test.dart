import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _host({
  ValueChanged<String>? press,
  Map<String, VoidCallback> holds = const {},
  Map<String, String> labels = const {},
  bool hangul = false,
  bool reduced = false,
  bool rtl = false,
  Size size = const Size(360, 780),
  double textScale = 1,
}) => OneUiApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: size,
      devicePixelRatio: 3,
      disableAnimations: reduced,
      textScaler: TextScaler.linear(textScale),
    ),
    child: Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: size.width,
          height: 360,
          child: SingleChildScrollView(
            child: Column(
              children: [
                OneUiDialPad(
                  onPressed: press,
                  longPressActions: holds,
                  semanticLabels: labels,
                  showHangul: hangul,
                ),
                const SizedBox(height: 500),
              ],
            ),
          ),
        ),
      ),
    ),
  ),
);

Finder _key(String digit) =>
    find.ancestor(of: find.text(digit), matching: find.byType(OneUiTappable));

void main() {
  testWidgets('the twelve phone keys retain their order in RTL', (
    tester,
  ) async {
    final digits = <String>[];
    await tester.pumpWidget(_host(press: digits.add, rtl: true));
    expect(find.text('ㄴㄹ'), findsNothing);
    expect(find.text('JKL'), findsOneWidget);
    expect(
      tester.getCenter(_key('1')).dx,
      lessThan(tester.getCenter(_key('2')).dx),
    );
    for (final digit in '123456789*0#'.split('')) {
      await tester.tap(_key(digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(digits.join(), '123456789*0#');
  });

  testWidgets('localizable names and holds expose one action per gesture', (
    tester,
  ) async {
    final digits = <String>[];
    await tester.pumpWidget(
      _host(
        press: digits.add,
        holds: {'0': () => digits.add('+')},
        labels: {'*': '별표'},
        hangul: true,
      ),
    );
    expect(find.text('ㄴㄹ'), findsOneWidget);
    expect(
      tester.getSemantics(_key('*')),
      isSemantics(
        label: '별표',
        isButton: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(_key('0')),
      isSemantics(label: '0', hasLongPressAction: true, hasTapAction: true),
    );
    await tester.longPress(_key('0'));
    await tester.tap(_key('0'));
    await tester.pumpAndSettle();
    expect(digits, ['+', '0']);
  });

  for (final reduced in [false, true]) {
    testWidgets(
      'scrolling starts star feedback at contact without typing, reduced=$reduced',
      (tester) async {
        final digits = <String>[];
        await tester.pumpWidget(_host(press: digits.add, reduced: reduced));
        final key = _key('*');
        final clip = find.descendant(of: key, matching: find.byType(ClipOval));
        double width() => tester
            .widget<ClipOval>(clip)
            .clipper!
            .getClip(tester.getSize(key))
            .width;
        final scale = find
            .ancestor(
              of: find.text('*'),
              matching: find.byType(ScaleTransition),
            )
            .first;
        final gesture = await tester.startGesture(tester.getCenter(key));
        await tester.pump();
        expect(
          tester.widget<ScaleTransition>(scale).scale.value,
          reduced ? 1 : .75,
        );
        expect(width(), reduced ? 80 : 48);
        await tester.pump(const Duration(milliseconds: 65));
        expect(width(), closeTo(reduced ? 80 : 72, 1));
        await gesture.moveBy(const Offset(0, -66));
        await gesture.moveBy(const Offset(0, -40));
        await gesture.up();
        await tester.pumpAndSettle();
        expect(digits, isEmpty);
      },
    );
  }

  testWidgets('disabled and secondary-button presses do not type or bounce', (
    tester,
  ) async {
    final digits = <String>[];
    for (final disabled in [true, false]) {
      await tester.pumpWidget(_host(press: disabled ? null : digits.add));
      final key = _key('3');
      expect(
        tester.getSemantics(key),
        isSemantics(
          label: '3',
          isButton: true,
          isEnabled: !disabled,
          hasTapAction: !disabled,
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(key),
        buttons: disabled ? 1 : kSecondaryButton,
      );
      await tester.pump();
      final scales = find.descendant(
        of: key,
        matching: find.byType(ScaleTransition),
      );
      expect(
        tester.widgetList<ScaleTransition>(scales).map((s) => s.scale.value),
        everyElement(1),
      );
      await gesture.up();
      await tester.pumpAndSettle();
    }
    expect(digits, isEmpty);
  });

  testWidgets('compact, standard and landscape numerals allow larger labels', (
    tester,
  ) async {
    for (final (size, numberSize, labelSize) in [
      (const Size(320, 720), 33, 12),
      (const Size(360, 780), 35, 12),
      (const Size(640, 360), 30, 8),
      (const Size(720, 412), 30, 10),
    ]) {
      await tester.pumpWidget(
        _host(press: (_) {}, size: size, hangul: true, textScale: 2),
      );
      expect(tester.widget<Text>(find.text('7')).style!.fontSize, numberSize);
      expect(tester.widget<Text>(find.text('PQRS')).style!.fontSize, labelSize);
      expect(tester.getSize(_key('7')).height, greaterThan(75));
      expect(tester.takeException(), isNull);
    }
  });
}
