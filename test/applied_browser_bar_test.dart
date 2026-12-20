import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'BottombarColor non-blurred surface and button ink, dark=$dark',
      (tester) async {
        final theme = dark ? OneUiThemeData.dark() : OneUiThemeData.light();
        final scheme = theme.colorScheme;
        Future<void> pump({bool contrast = false, OneUiColorScheme? custom}) =>
            tester.pumpWidget(
              Directionality(
                textDirection: TextDirection.ltr,
                child: MediaQuery(
                  data: MediaQueryData(highContrast: contrast),
                  child: OneUiTheme(
                    data: custom == null
                        ? theme
                        : theme.copyWith(colorScheme: custom),
                    child: Center(
                      child: SizedBox(
                        width: 350,
                        child: OneUiBottomBar.browser(
                          actions: [
                            for (var i = 0; i < 7; i++)
                              OneUiToolbarAction(
                                icon: OneUiIcons.home,
                                onPressed: () {},
                                selected: i == 5,
                                destructive: i == 6,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
        final bar = find.byType(OneUiBottomBar);
        Color surface() => tester
            .widget<ColoredBox>(
              find.descendant(of: bar, matching: find.byType(ColoredBox)).first,
            )
            .color;
        final icons = find.descendant(
          of: bar,
          matching: find.byType(OneUiIcon),
        );
        Color? ink(int i) => tester.widget<OneUiIcon>(icons.at(i)).color;
        await pump();
        // layout/bottombar + bottombar_button_normal, width 0 and weight 1.
        expect(tester.getSize(bar), const Size(350, 48));
        expect(tester.getSize(icons.first), const Size.square(24));
        expect(
          tester.getCenter(icons.last).dx - tester.getCenter(icons.first).dx,
          300,
        );
        expect(surface(), Color(dark ? 0xff17171a : 0xfff6f6f6));
        expect(ink(0), Color(dark ? 0xffccccce : 0xff4d4d52));
        expect(ink(5), scheme.primary);
        expect(ink(6), scheme.error);
        await pump(contrast: true);
        expect(surface(), scheme.containerBackground);
        expect(ink(0), scheme.onSurface);
        final custom = scheme.copyWith(
          containerBackground: const Color(0xff103456),
          onSurface: const Color(0xfffedace),
        );
        await pump(custom: custom);
        expect(surface(), custom.containerBackground);
        expect(ink(0), custom.onSurface);
      },
    );
  }
}
