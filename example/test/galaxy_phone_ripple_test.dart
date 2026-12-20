import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_communication.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'Dial keys keep a circular background and rebound each label, dark=$dark',
      (tester) async {
        tester.view.devicePixelRatio = 3;
        tester.view.physicalSize = const Size(1080, 2340);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          OneUiApp(
            themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
            home: const GalaxyPhoneDemo(),
          ),
        );
        await tester.pumpAndSettle();
        for (final digit in '123456789*0#'.split('')) {
          final key = find.byKey(ValueKey('galaxy-dial-$digit'));
          final button = tester.widget<OneUiTappable>(key);
          expect(button.semanticsLabel, digit);
          expect(button.pressScale, 1);
          expect(button.pressRippleRadius, 40);
          expect(button.pressedOverlay, Color(dark ? 0x29FFFFFF : 0x1A000000));
        }
        final key = find.byKey(const ValueKey('galaxy-dial-4'));
        final rect = tester.getRect(key);
        final clip = find.descendant(of: key, matching: find.byType(ClipOval));
        Rect ripple() =>
            tester.widget<ClipOval>(clip).clipper!.getClip(rect.size);
        final paint = find.descendant(
          of: clip,
          matching: find.byType(DecoratedBox),
        );
        double alpha() =>
            (tester.widget<DecoratedBox>(paint).decoration as ShapeDecoration)
                .color
                ?.a ??
            0;
        final peak = (dark ? 41 : 26) / 255;
        final transitions = find.descendant(
          of: key,
          matching: find.byType(ScaleTransition),
        );
        Iterable<double> scales() => tester
            .widgetList<ScaleTransition>(transitions)
            .map((t) => t.scale.value);
        await tester.tapAt(rect.topLeft + const Offset(3, 3));
        await tester.pump();
        expect(
          tester
              .widget<Text>(find.byKey(const ValueKey('galaxy-dial-number')))
              .data,
          '4',
        );
        expect(scales(), [1, .75, .75, .75]);
        expect(ripple().width, closeTo(48, .01));
        expect(ripple().center.dx, lessThan(rect.width / 2));
        await tester.pump(const Duration(milliseconds: 15));
        expect(alpha(), closeTo(peak * .5, .005));
        await tester.pump(const Duration(milliseconds: 50));
        expect(alpha(), closeTo(peak, .001));
        expect(ripple().width * 3, closeTo(216, 3));
        await tester.pump(const Duration(milliseconds: 25));
        expect(scales().skip(1), everyElement(closeTo(68 / 76, .015)));
        await tester.pump(const Duration(milliseconds: 120));
        expect(
          ripple(),
          Rect.fromCircle(center: rect.size.center(Offset.zero), radius: 40),
        );
        await tester.pump(const Duration(milliseconds: 75));
        expect(alpha(), closeTo(peak / 2, .001));
        await tester.pump(const Duration(milliseconds: 25));
        expect(scales(), everyElement(1));
        await tester.pumpAndSettle();
        expect(alpha(), 0);
      },
    );
  }
}
