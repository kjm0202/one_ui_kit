import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _host(
  OneUiNavigationBarStyle style, {
  Color? tint,
  bool blur = true,
  BackdropKey? group,
}) => OneUiApp(
  themeMode: OneUiThemeMode.dark,
  darkTheme: OneUiThemeData.dark(blurEnabled: blur),
  home: Center(
    child: SizedBox(
      width: 360,
      child: OneUiNavigationBar(
        destinations: const [
          OneUiNavigationDestination(icon: OneUiIcons.home, label: 'Home'),
          OneUiNavigationDestination(icon: OneUiIcons.search, label: 'Search'),
        ],
        style: style,
        backgroundTint: tint,
        backdropGroupKey: group,
        fabIcon: OneUiIcons.add,
        onFabPressed: () {},
        selectedIndex: 0,
        onDestinationSelected: (_) {},
      ),
    ),
  ),
);

void main() {
  const tint = Color(0x8816100E);
  final bar = find.byType(OneUiNavigationBar);
  final glass = find.descendant(
    of: bar,
    matching: find.byType(OneUiBlurSurface),
  );
  testWidgets('floating navigation can opt into a page backdrop', (
    tester,
  ) async {
    final group = BackdropKey();
    await tester.pumpWidget(
      _host(OneUiNavigationBarStyle.appTabs, group: group),
    );
    expect(glass, findsNWidgets(2));
    for (final surface in tester.widgetList<OneUiBlurSurface>(glass)) {
      expect(surface.backdropGroupKey, same(group));
      expect(surface.sigma, OneUiBlur.navigationSigma);
    }
    await tester.pumpWidget(_host(OneUiNavigationBarStyle.appTabs));
    expect(
      tester.widget<OneUiBlurSurface>(glass.first).backdropGroupKey,
      isNot(same(group)),
    );
    await tester.pumpAndSettle();
  });
  for (final style in [
    OneUiNavigationBarStyle.floating,
    OneUiNavigationBarStyle.appTabs,
  ]) {
    testWidgets('$style shares its custom tint between a bar and its dock', (
      t,
    ) async {
      await t.pumpWidget(_host(style));
      await t.pumpAndSettle();
      final original = t.widget<OneUiBlurSurface>(glass.first).color;
      final position = t.getRect(glass.first);
      expect(original, isNot(tint));
      await t.pumpWidget(_host(style, tint: tint));
      await t.pumpAndSettle();
      expect(glass, findsNWidgets(2));
      final layers = t.widgetList<OneUiBlurSurface>(glass);
      expect(layers.first.color, tint);
      expect(layers.last.color, tint);
      expect(layers.first.backdropGroupKey, isNotNull);
      expect(layers.last.backdropGroupKey, same(layers.first.backdropGroupKey));
      expect(t.getRect(glass.first), position);
      expect(t.getRect(glass.first).overlaps(t.getRect(glass.last)), isFalse);
      await t.pumpWidget(_host(style, tint: tint, blur: false));
      await t.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsNothing);
      final expected = Color.alphaBlend(
        tint,
        OneUiTheme.of(t.element(bar)).colorScheme.containerBackground,
      );
      final fill = find.descendant(
        of: glass.first,
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is ShapeDecoration &&
              (w.decoration as ShapeDecoration).color == expected,
        ),
      );
      expect(fill, findsOneWidget);
      await t.pumpWidget(_host(style));
      await t.pumpAndSettle();
      expect(t.widget<OneUiBlurSurface>(glass.first).color, original);
    });
  }
  testWidgets('legacy navigation remains opaque when a tint is provided', (
    t,
  ) async {
    await t.pumpWidget(_host(OneUiNavigationBarStyle.legacy, tint: tint));
    await t.pumpAndSettle();
    expect(glass, findsNothing);
    final background = t.widget<ColoredBox>(
      find.descendant(of: bar, matching: find.byType(ColoredBox)).first,
    );
    expect(
      background.color,
      OneUiTheme.of(t.element(bar)).colorScheme.background,
    );
  });

  testWidgets('unselectedColor overrides the default unselected label ink', (
    tester,
  ) async {
    const custom = Color(0xFFFCFCFF);
    await tester.pumpWidget(
      OneUiApp(
        themeMode: OneUiThemeMode.dark,
        home: Center(
          child: SizedBox(
            width: 360,
            child: OneUiNavigationBar(
              destinations: const [
                OneUiNavigationDestination(
                  icon: OneUiIcons.home,
                  label: 'Home',
                ),
                OneUiNavigationDestination(
                  icon: OneUiIcons.search,
                  label: 'Search',
                ),
              ],
              style: OneUiNavigationBarStyle.appTabs,
              unselectedColor: custom,
              selectedIndex: 0,
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    expect(tester.widget<Text>(find.text('Search')).style!.color, custom);
  });
}
