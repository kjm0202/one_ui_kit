import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/catalog/registry.dart';
import 'package:one_ui_kit_example/catalog/styles_page.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_demo_index.dart';

import 'catalog_test_support.dart';

Finder _icon(String name) =>
    find.byWidgetPredicate((w) => w is OneUiIcon && w.icon.name == name);

void main() {
  testWidgets(
    '45 live samples and 85 entry points include the actual route table',
    (tester) async {
      await launch(tester);
      expect(Sample.values, hasLength(45));
      expect(SampleVariant.values, hasLength(19));
      final table = tester.widget<OneUiApp>(find.byType(OneUiApp)).routes;
      final named = [
        '/preview-settings',
        for (final group in Category.values) group.route,
        for (final sample in Sample.values) sample.route,
        for (final app in GalaxyApp.values) app.route,
        for (final style in StyleSection.values) style.route,
        '/navigation',
        '/overlays',
        '/galaxy-apps',
        '/galaxy-controls',
        '/galaxy-clones',
        ...buildGalaxyDemoRoutes().keys,
      ];
      expect(named.toSet(), hasLength(named.length));
      expect(table.keys, unorderedEquals(['/', ...named]));
      // The viewport matrix opens the three home tabs instead of visiting /.
      expect(named.length + 3, 85);
    },
  );

  for (final dark in [false, true]) {
    testWidgets(
      'Samsung Internet regular page location_bar and menu, dark=$dark',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = dark
            ? Brightness.dark
            : Brightness.light;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await launch(tester, route: Sample.bottomBar.route);
        await tap(tester, find.text('Browser'));
        final bar = find.byType(OneUiBottomBar);
        final lock = _icon('internet_ic_lock_non_touchable');
        final refresh = _icon('internet_ic_refresh');
        final tapTarget = find
            .ancestor(of: refresh, matching: find.byType(OneUiTappable))
            .first;
        final input = find
            .ancestor(of: lock, matching: find.byType(DecoratedBox))
            .first;
        final decoration =
            tester.widget<DecoratedBox>(input).decoration as BoxDecoration;
        expect(decoration.borderRadius, BorderRadius.circular(8));
        expect(decoration.color, Color(dark ? 0x1affffff : 0xe6ffffff));
        expect(
          tester.widget<OneUiIcon>(lock).color,
          Color(dark ? 0x9effffff : 0xffa6a6a9),
        );
        expect(
          tester.widget<OneUiIcon>(refresh).color,
          Color(dark ? 0xccffffff : 0xff636368),
        );
        expect(tester.getSize(refresh), const Size.square(24));
        expect(tester.getSize(tapTarget), const Size(40, 38));
        final rect = tester.getRect(input);
        final strip = tester.getRect(bar);
        expect(rect.left - strip.left, 14);
        expect(strip.right - rect.right, 14);
        expect(strip.top - rect.bottom, 5);
        expect(rect.height, 38);
        expect(tester.getCenter(lock).dx - rect.left, 16);
        expect(rect.right - tester.getCenter(refresh).dx, 24);
        expect(tester.getRect(tapTarget).right, rect.right);
        // menu/main_menu.xml and ButtonsManager's RTL swap.
        final glyphs = tester
            .widgetList<OneUiIcon>(
              find.descendant(of: bar, matching: find.byType(OneUiIcon)),
            )
            .map((w) => w.icon)
            .toList();
        expect(glyphs.map((g) => g.name), [
          'internet_ic_back',
          'internet_ic_forward',
          'internet_ic_home',
          'internet_ic_ai_bottom_bar',
          'internet_ic_bookmarks',
          'ic_tabs_1_square_on_square',
          'ic_menu_more_ellipsis',
        ]);
        expect(glyphs.where((g) => g.matchTextDirection), glyphs.take(2));
        expect(glyphs[3].paths, hasLength(4));
        expect(code(tester), contains('internet_ic_ai_bottom_bar'));
        expect(code(tester), isNot(contains('OneUiIcons.internet_ic')));
        tester.view.physicalSize = const Size(780, 360);
        await tester.pumpAndSettle();
        expect(tester.getRect(input).left - tester.getRect(bar).left, 24);
      },
    );
  }

  testWidgets(
    'SESL progress and Messages physical divider stay at source scale',
    (tester) async {
      await launch(tester, route: Sample.progress.route);
      final line = find.byType(OneUiLinearProgressIndicator);
      expect(tester.getSize(line).height, 32);
      await launch(tester, route: Sample.conversation.route);
      for (final ratio in [1.0, 3.0]) {
        tester.view.devicePixelRatio = ratio;
        tester.view.physicalSize = Size(360 * ratio, 780 * ratio);
        await tester.pumpAndSettle();
        final group = tester.widget<OneUiCardGroup>(
          find
              .ancestor(
                of: find.byType(OneUiConversationTile).first,
                matching: find.byType(OneUiCardGroup),
              )
              .first,
        );
        expect(group.dividerIndent, 66);
        expect(group.dividerEndIndent, 18);
        expect(group.dividerThickness * ratio, 3);
      }
    },
  );
}
