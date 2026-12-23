import 'dart:ui' show SemanticsAction;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/catalog/registry.dart';
import 'package:one_ui_kit_example/gallery_l10n.dart';
import 'package:one_ui_kit_example/pages/galaxy_hub_page.dart';

import 'catalog_test_support.dart';

const _ios = TargetPlatformVariant({TargetPlatform.iOS});
final _exit = keyed('galaxy-demo-exit');
final _back = keyed('galaxy-demo-back');

void _safeArea(WidgetTester tester, FakeViewPadding padding) {
  tester.view.padding = padding;
  tester.view.viewPadding = padding;
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}

Future<void> _escape(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  testWidgets('Every iPhone demo returns to its actual launcher', (
    tester,
  ) async {
    const insets = FakeViewPadding(top: 59, bottom: 34);
    _safeArea(tester, insets);
    await launch(tester, size: const Size(393, 852));
    await openTab(tester, 'Apps');

    for (final app in GalaxyApp.values) {
      await tap(tester, keyed('galaxy-demo-${app.slug}'));
      final launcher = keyed('launch-${app.slug}');
      await tap(tester, launcher);
      expect(
        ModalRoute.settingsOf(tester.element(_exit))?.name,
        app.launchRoute,
      );
      expect(_exit.hitTestable(), findsOneWidget);
      expect(tester.getTopLeft(_exit).dy, greaterThanOrEqualTo(insets.top));
      expect(tester.getSize(_exit).height, greaterThanOrEqualTo(44));

      final node = tester.getSemantics(
        find.bySemanticsLabel('Back to Gallery'),
      );
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      await tap(tester, _exit);
      expect(launcher.hitTestable(), findsOneWidget);
      expect(_exit, findsNothing);
      await back(tester);
    }
  }, variant: _ios);

  testWidgets('Duo resizing keeps every demo and its return destination', (
    tester,
  ) async {
    // Resize and rotate both displays while the demo is mounted.
    const outer = Size(466, 678);
    // On iOS 27.3 the status area moves to the top in unfolded portrait.
    const side = FakeViewPadding(right: 84, bottom: 34);
    const portrait = FakeViewPadding(top: 82, bottom: 34);
    _safeArea(tester, side);
    await launch(tester, size: outer, route: '/galaxy-apps');
    for (final app in GalaxyApp.values) {
      await tap(tester, keyed('galaxy-demo-${app.slug}'));
      final launcher = keyed('launch-${app.slug}');
      await tap(tester, launcher);
      for (final (size, insets) in [
        (const Size(669, 951), portrait),
        (const Size(951, 669), side),
        (const Size(678, 466), side),
        (outer, side),
      ]) {
        tester.view.physicalSize = size;
        tester.view.viewPadding = insets;
        tester.view.padding = insets;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: app.slug);
        expect(_exit.hitTestable(), findsOneWidget);
        final bounds = tester.getRect(_exit);
        expect(bounds.top, greaterThanOrEqualTo(insets.top));
        expect(bounds.right, lessThanOrEqualTo(size.width - insets.right));
        expect(
          ModalRoute.settingsOf(tester.element(_exit))?.name,
          app.launchRoute,
        );
      }
      await tap(tester, _exit);
      expect(launcher.hitTestable(), findsOneWidget);
      await back(tester);
    }
  }, variant: _ios);

  testWidgets('Direct dark tablet launches land on one Apps index', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    _safeArea(tester, const FakeViewPadding(top: 24, bottom: 20));

    for (final app in GalaxyApp.values) {
      await launch(
        tester,
        route: app.launchRoute,
        size: const Size(1024, 768),
        language: GalleryLanguage.ko,
      );
      final node = tester.getSemantics(find.bySemanticsLabel('갤러리로 돌아가기'));
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      expect(OneUiTheme.of(tester.element(_exit)).isDark, isTrue);
      await tap(tester, _exit);
      final hub = find.byType(GalaxyHubPage);
      expect(hub, findsOneWidget);
      expect(find.byType(GalaxyHubPage, skipOffstage: false), findsOneWidget);
      expect(Navigator.canPop(tester.element(hub)), isFalse);
    }
  }, variant: _ios);

  testWidgets(
    'OS launch routes and rotated safe areas support keyboard access',
    (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue =
          GalaxyApp.clock.launchRoute;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      _safeArea(tester, const FakeViewPadding(left: 59, right: 59, bottom: 21));
      await launch(tester, size: const Size(852, 393));
      const label = 'Back to Gallery';
      expect(tester.getTopLeft(_exit).dx, greaterThanOrEqualTo(59));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        matchesSemantics(
          label: label,
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          isFocused: true,
          hasTapAction: true,
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(GalaxyHubPage), findsOneWidget);
    },
    variant: _ios,
  );

  testWidgets('File search with the keyboard pops one route at a time', (
    tester,
  ) async {
    await launch(
      tester,
      route: GalaxyApp.files.launchRoute,
      size: const Size(393, 852),
    );
    await tap(tester, find.bySemanticsLabel('검색').hitTestable());
    expect(_exit, findsNothing);
    expect(_back.hitTestable(), findsOneWidget);
    await tester.enterText(find.byType(EditableText), '회의');
    tester.view.viewInsets = const FakeViewPadding(bottom: 340);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(_back.hitTestable(), findsOneWidget);

    await _escape(tester);
    expect(_exit.hitTestable(), findsOneWidget);
    await _escape(tester);
    expect(find.byType(GalaxyHubPage), findsOneWidget);
  }, variant: _ios);

  testWidgets('Photo mode keeps a return control when its chrome is hidden', (
    tester,
  ) async {
    await launch(tester, route: GalaxyApp.gallery.launchRoute);
    await tap(tester, find.text('여행'));
    await tap(tester, find.bySemanticsLabel('제주 해안'));
    final viewer = find.byType(InteractiveViewer);
    expect(viewer, findsOneWidget);
    await tester.tapAt(tester.getCenter(viewer));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('제주 해안').hitTestable(), findsNothing);
    await tap(tester, _back);
    expect(viewer, findsNothing);
    await tap(tester, _back);
    await tap(tester, _exit);
    expect(find.byType(GalaxyHubPage), findsOneWidget);
  }, variant: _ios);

  testWidgets('Escape closes a menu before leaving the linked demo', (
    tester,
  ) async {
    await launch(
      tester,
      route: Sample.dialog.route,
      language: GalleryLanguage.ko,
    );
    await revealRelatedApp(tester, GalaxyApp.gallery.slug);
    final launcher = keyed('related-gallery');
    await tap(tester, launcher);
    await tap(tester, find.text('메뉴'));
    expect(find.byType(OneUiPopoutMenu<String>), findsOneWidget);
    await _escape(tester);
    expect(find.byType(OneUiPopoutMenu<String>), findsNothing);
    expect(_exit.hitTestable(), findsOneWidget);
    await tap(tester, _exit);
    expect(launcher.hitTestable(), findsOneWidget);
  }, variant: _ios);

  testWidgets('Legacy Controls returns to its catalog entry point', (
    tester,
  ) async {
    await launch(tester, route: '/galaxy-controls');
    await tap(tester, _exit);
    expect(keyed('group-inputs').hitTestable(), findsOneWidget);
  }, variant: _ios);

  testWidgets(
    'Non-iOS platforms omit the gallery return bar and use system back',
    (tester) async {
      await launch(tester, route: GalaxyApp.settings.launchRoute);
      expect(_exit, findsNothing);
      await back(tester);
      expect(find.byType(GalaxyHubPage), findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.macOS,
    }),
  );

  testWidgets(
    'Launching a demo pushes a distinct URL and browser back returns cleanly',
    (tester) async {
      final navCalls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.navigation,
        (call) async {
          navCalls.add(call);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.navigation,
          null,
        ),
      );

      await launch(tester, size: const Size(1024, 768));
      await openTab(tester, 'Apps');
      await tap(tester, keyed('galaxy-demo-gallery'));
      await tap(tester, keyed('launch-gallery'));
      expect(_exit, findsNothing);
      expect(find.byType(OneUiNavigationRail), findsNothing);

      final updates = navCalls
          .where((c) => c.method == 'routeInformationUpdated')
          .map((c) => c.arguments as Map<Object?, Object?>)
          .toList();
      expect(
        updates.any(
          (args) =>
              args['uri'] == GalaxyApp.gallery.route &&
              args['replace'] == false,
        ),
        isTrue,
      );
      expect(
        updates.any(
          (args) =>
              args['uri'] == GalaxyApp.gallery.launchRoute &&
              args['replace'] == false,
        ),
        isTrue,
      );

      // Open a nested album inside the demo, then simulate browser Back to the app overview URL.
      await tap(tester, find.text('여행'));
      final encoded = const JSONMethodCodec().encodeMethodCall(
        MethodCall('pushRouteInformation', <String, Object?>{
          'location': GalaxyApp.gallery.route,
          'state': null,
        }),
      );
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'flutter/navigation',
        encoded,
        (_) {},
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppOverviewPage), findsOneWidget);
      expect(find.byType(OneUiNavigationRail), findsOneWidget);
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );
}
