import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void main() {
  test('SESL ripple, divider and disabled selector tokens', () {
    final light = OneUiColorScheme.light();
    final dark = OneUiColorScheme.dark();
    expect(light.pressedOverlay, const Color(0x1A000000));
    expect(dark.pressedOverlay, const Color(0x33FFFFFF));
    expect(light.listRipple, const Color(0x1A000000));
    expect(dark.listRipple, const Color(0x29FFFFFF));
    expect(light.divider, const Color(0xFFE4E4E7));
    expect(dark.divider, const Color(0xFF3A3A3D));
    expect(OneUiColors.snackbarActionRipple, const Color(0x29FFFFFF));
    expect(
      dark.disabledColor(const Color(0x80FFFFFF)).a,
      closeTo(128 / 255 * .4, .001),
    );
    final override = dark.copyWith(listRipple: const Color(0x12345678));
    expect(override.listRipple, const Color(0x12345678));
    expect(override, isNot(dark));
    expect(
      OneUiColorScheme.lerp(light, dark, .5).listRipple,
      Color.lerp(light.listRipple, dark.listRipple, .5),
    );
  });

  test('SESL fading edge dimensions', () {
    expect(
      [
        OneUiSpacing.fadingEdgeBottomHeight,
        OneUiSpacing.fadingEdgeBottomPadding,
        OneUiSpacing.fadingEdgeExtraBottomHeight,
        OneUiSpacing.fadingEdgeExtraTopHeight,
        OneUiSpacing.fadingEdgeOnNaviBarBottomHeight,
        OneUiSpacing.fadingEdgeOnNaviBarExtraBottomHeight,
        OneUiSpacing.fadingEdgeOnStatusBarExtraTopHeight,
        OneUiSpacing.topBarHeight,
        OneUiSpacing.appBarExtendedTitlePadding,
        OneUiSpacing.floatingPaneRadius,
      ],
      [40, 18, 120, 116, 92, 154, 148, 56, 24, 26],
    );
  });

  testWidgets('divider default is one physical pixel', (tester) async {
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const OneUiApp(
        home: Center(
          child: SizedBox(
            width: 100,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                OneUiDivider(key: ValueKey('default')),
                OneUiDivider(key: ValueKey('explicit'), thickness: 2),
              ],
            ),
          ),
        ),
      ),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('default'))).height,
      closeTo(1 / 3, .001),
    );
    expect(tester.getSize(find.byKey(const ValueKey('explicit'))).height, 2);
  });

  for (final dark in [false, true]) {
    testWidgets('floating navigation SESL tint dark=$dark', (tester) async {
      Widget host(bool blur) => OneUiApp(
        themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
        theme: OneUiThemeData.light(blurEnabled: blur),
        darkTheme: OneUiThemeData.dark(blurEnabled: blur),
        home: Center(
          child: OneUiNavigationBar(
            destinations: const [
              OneUiNavigationDestination(icon: OneUiIcons.home, label: 'Home'),
              OneUiNavigationDestination(
                icon: OneUiIcons.search,
                label: 'Search',
              ),
            ],
            selectedIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      );
      await tester.pumpWidget(host(true));
      await tester.pumpAndSettle();
      final surface = find.byType(OneUiBlurSurface);
      expect(
        tester.widget<OneUiBlurSurface>(surface).color,
        dark ? const Color(0x1AFFFFFF) : const Color(0x00000000),
      );
      expect(find.byType(BackdropFilter), findsOneWidget);
      await tester.pumpWidget(host(false));
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsNothing);
      expect(
        tester.widget<OneUiBlurSurface>(surface).fallbackColor,
        (dark ? const Color(0xFF252528) : const Color(0xFFFCFCFF)).withValues(
          alpha: .9,
        ),
      );
    });
  }
}
