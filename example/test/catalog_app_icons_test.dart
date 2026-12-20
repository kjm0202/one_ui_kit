import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/catalog/registry.dart';
import 'package:one_ui_kit_example/pages/galaxy_hub_page.dart';

import 'catalog_test_support.dart';

String _asset(String slug) => 'assets/app_icons/$slug.png';

void _expectIcon(WidgetTester tester, Finder parent, String slug) {
  final image = tester.widget<Image>(
    find.descendant(of: parent, matching: find.byType(Image)),
  );
  expect(image.image, AssetImage(_asset(slug)), reason: slug);
  expect(image.color, isNull, reason: slug);
}

void _expectSource(WidgetTester tester, Iterable<String> slugs) {
  final assets = RegExp(r'''AssetImage\(["']([^"']+)["']\)''')
      .allMatches(code(tester))
      .map((match) => match[1]);
  expect(assets, orderedEquals(slugs.map(_asset)));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Flutter's Chrome unit-test server does not serve the app asset manifest.
  // Verify the bundle in the VM and the widget-to-asset mappings on both.
  test('Bundled S25 icons retain their size and alpha mask', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final paths = [
      for (final app in GalaxyApp.values) _asset(app.slug),
      for (final slug in ['camera', 'music', 'quick-share']) _asset(slug),
    ];
    expect(paths.toSet(), hasLength(12));
    expect(manifest.listAssets(), containsAll(paths));
    for (final path in paths) {
      final data = await rootBundle.load(path);
      final image = await decodeImageFromList(Uint8List.sublistView(data));
      try {
        expect((image.width, image.height), (288, 288), reason: path);
        final pixels = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        int alpha(int x, int y) =>
            pixels.getUint8(4 * (y * image.width + x) + 3);
        for (final x in [0, 287]) {
          for (final y in [0, 287]) {
            expect(alpha(x, y), 0, reason: '$path at ($x, $y)');
          }
        }
        expect(alpha(144, 144), 255, reason: path);
      } finally {
        image.dispose();
      }
    }
  }, testOn: 'vm');

  testWidgets('Apps keep their artwork across themes and overview navigation', (
    tester,
  ) async {
    await launch(tester, size: const Size(1024, 768));
    await openTab(tester, 'Apps');
    bool dark() =>
        OneUiTheme.of(tester.element(find.byType(GalaxyHubPage))).isDark;
    final initial = dark();
    for (final app in GalaxyApp.values) {
      _expectIcon(tester, keyed('galaxy-demo-${app.slug}'), app.slug);
    }
    await tap(tester, find.bySemanticsLabel('Toggle gallery theme'));
    expect(dark(), !initial);
    for (final app in GalaxyApp.values) {
      final tile = keyed('galaxy-demo-${app.slug}');
      _expectIcon(tester, tile, app.slug);
      await tap(tester, tile);
      expect(keyed('launch-${app.slug}'), findsOneWidget);
      _expectIcon(tester, find.byType(AppOverviewPage), app.slug);
      await back(tester);
    }
  });

  testWidgets('Dock previews and code follow the selected layout', (
    tester,
  ) async {
    await launch(tester, route: Sample.bottomBar.route);
    await tap(tester, find.text('App dock'));
    const apps = [
      GalaxyApp.phone,
      GalaxyApp.messages,
      GalaxyApp.gallery,
      GalaxyApp.clock,
    ];
    for (final app in apps) {
      final icon = keyed('galaxy-dock-${app.slug}');
      _expectIcon(tester, icon, app.slug);
      expect(
        find.descendant(of: icon, matching: find.bySemanticsLabel(app.en)),
        findsOneWidget,
      );
    }
    _expectSource(tester, apps.map((app) => app.slug));
    await tap(tester, find.text('Basic'));
    expect(find.byType(OneUiAppIcon), findsNothing);
    _expectSource(tester, []);
  });

  testWidgets('Share destinations and related apps use their own icons', (
    tester,
  ) async {
    await launch(tester, route: Sample.sheet.route);
    await revealRelatedApp(tester, Sample.sheet.apps.first.slug);
    for (final app in Sample.sheet.apps) {
      _expectIcon(tester, keyed('related-${app.slug}'), app.slug);
    }
    _expectSource(tester, ['quick-share', 'messages']);
    await tap(tester, find.text('Open sheet'));
    _expectIcon(
      tester,
      find.widgetWithText(OneUiTappable, 'Nearby share'),
      'quick-share',
    );
    _expectIcon(
      tester,
      find.widgetWithText(OneUiTappable, 'Messages'),
      'messages',
    );
    await tester.tap(find.image(AssetImage(_asset('quick-share'))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.widgetWithText(OneUiToast, 'Nearby share'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('Pop-out grid and list keep matching artwork and code', (
    tester,
  ) async {
    const tools = {
      'Camera': 'camera',
      'Gallery': 'gallery',
      'Notes': 'notes',
      'Music': 'music',
    };
    await launch(tester, route: Sample.popout.route);
    for (final grid in [true, false]) {
      if (!grid) await tap(tester, find.text('Icon grid'));
      expect(code(tester).contains('gridItems:'), grid);
      _expectSource(tester, tools.values);
      await tap(tester, find.text('Open menu'));
      final menu = find.byType(OneUiPopoutMenu<String>);
      for (final tool in tools.entries) {
        final action = find.descendant(
          of: menu,
          matching: find.widgetWithText(OneUiTappable, tool.key),
        );
        _expectIcon(tester, action, tool.value);
      }
      await back(tester);
    }
  });
}
