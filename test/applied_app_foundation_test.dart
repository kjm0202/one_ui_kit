import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void main() {
  for (final direction in TextDirection.values) {
    testWidgets(
      'Clock sesl_tooltip anchor and layer insets, ${direction.name}',
      (tester) async {
        await tester.pumpWidget(
          OneUiApp(
            home: Directionality(
              textDirection: direction,
              child: Center(
                child: OneUiIconButton(
                  icon: OneUiIcons.search,
                  tooltip: 'Hint',
                  onPressed: () {},
                ),
              ),
            ),
          ),
        );
        final target = find.byType(RawTooltip);
        final anchor = tester.getRect(target);
        final popup = find
            .ancestor(
              of: find.text('Hint'),
              matching: find.byType(DecoratedBox),
            )
            .first;
        expect(
          tester.widget<RawTooltip>(target).touchDelay,
          const Duration(milliseconds: 2500),
        );
        await tester.longPress(target);
        await tester.pumpAndSettle();
        final visible = tester.getRect(popup);
        expect(visible.top, anchor.bottom + 6);
        if (direction == TextDirection.rtl) {
          expect(visible.left, anchor.center.dx + 24);
        } else {
          expect(visible.right, anchor.right - 24);
        }
        await tester.pump(const Duration(milliseconds: 2501));
        await tester.pumpAndSettle();
        expect(find.text('Hint'), findsNothing);
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);
        await mouse.moveTo(anchor.center);
        await tester.pump(const Duration(milliseconds: 501));
        await tester.pumpAndSettle();
        expect(tester.getRect(popup).bottom, anchor.top - 6);
        expect(tester.getRect(popup).center.dx, anchor.center.dx);
      },
    );
  }

  // samsung_activity_open_exit / close_enter, with anim-ldrtl overrides.
  // Exercise a nested viewport at phone and landscape widths.
  for (final direction in TextDirection.values) {
    for (final width in [360.0, 540.0, 780.0]) {
      testWidgets('Samsung activity parallax at $width dp, ${direction.name}', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 3;
        tester.view.physicalSize = const Size(2520, 1080);
        addTearDown(tester.view.reset);
        final navigator = GlobalKey<NavigatorState>();
        const back = ValueKey('back');
        const front = ValueKey('front');
        await tester.pumpWidget(
          OneUiApp(
            themeMode: OneUiThemeMode.dark,
            home: Center(
              child: SizedBox(
                width: width,
                child: Directionality(
                  textDirection: direction,
                  child: Navigator(
                    key: navigator,
                    onGenerateRoute: (_) => OneUiPageRoute<void>(
                      builder: (_) => const SizedBox.expand(key: back),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final origin = tester.getTopLeft(find.byKey(back)).dx;
        final sign = direction == TextDirection.rtl ? -1 : 1;
        final route = OneUiPageRoute<void>(
          builder: (_) => const SizedBox.expand(key: front),
        );
        void check(double progress, double alpha) {
          double dx(Key key) =>
              (tester.getTopLeft(find.byKey(key)).dx - origin) * sign;
          expect(dx(front), closeTo((1 - progress) * width, .2));
          expect(dx(back), closeTo(-120 * progress, .2));
          final tints = tester
              .widgetList<ColoredBox>(find.byType(ColoredBox))
              .where((box) => box.color.a > 0 && box.color.a < 1);
          expect(tints.single.color.a, closeTo(alpha, .000001));
        }

        navigator.currentState!.push(route);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        check(const Cubic(.22, .5, 0, 1).transform(150 / 450), .18);
        await tester.pumpAndSettle();
        navigator.currentState!.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 75));
        check(1 - const Cubic(.22, .25, 0, 1).transform(75 / 400), .09);
        await tester.pumpAndSettle();
      });
    }
  }
}
