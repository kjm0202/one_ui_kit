import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/catalog/components_home.dart';
import 'package:one_ui_kit_example/catalog/registry.dart';
import 'package:one_ui_kit_example/main.dart' as gallery;
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_demo_navigation.dart';
import 'package:one_ui_kit_example/pages/galaxy_hub_page.dart';

Finder _key(String key) => find.byKey(ValueKey(key));
Finder _action(String label) => find.byWidgetPredicate(
  (w) => w is OneUiTappable && w.semanticsLabel == label,
);

Future<void> _settle(WidgetTester tester) async {
  await tester.pumpAndSettle(
    const Duration(milliseconds: 32),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 12),
  );
  expect(tester.takeException(), isNull);
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  expect(target, findsOneWidget);
  if (target.hitTestable().evaluate().isEmpty) {
    await Scrollable.ensureVisible(tester.element(target), alignment: .35);
    await _settle(tester);
  }
  expect(target.hitTestable(), findsOneWidget);
  await tester.tap(target);
  await _settle(tester);
}

// Optional time for simctl/adb to capture the real display, including insets.
// No device brightness, locale, view size or pixel ratio is faked in this test.
Future<void> _checkpoint(WidgetTester tester, String name) async {
  const pause = int.fromEnvironment('CAPTURE_PAUSE_MS');
  if (pause > 0) {
    // Let the platform present the last rasterized frame before capture.
    await tester.pump(const Duration(milliseconds: 350));
    await _settle(tester);
  }
  debugPrintSynchronously('GALLERY_SCREEN $name');
  if (pause > 0) {
    final captureMs = name.endsWith('-resized') ? pause * 3 : pause;
    await tester.pump(Duration(milliseconds: captureMs));
  }
}

// An opt-in round trip across two real displays. The driver changes the pose.
// Waiting for a change in area excludes a simple portrait/landscape rotation.
Future<void> _waitForDisplay(WidgetTester tester, String stage) async {
  final view = tester.view;
  Size size() => view.physicalSize / view.devicePixelRatio;
  double area() => size().width * size().height;
  final before = area();
  final limit = Stopwatch()..start();
  debugPrintSynchronously('GALLERY_WAIT $stage');
  while (area() == 0 || (area() - before).abs() < before * .15) {
    if (limit.elapsed > const Duration(seconds: 90)) {
      fail('No display change at $stage, still at ${size()}');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pump(const Duration(milliseconds: 650));
  await _settle(tester);
  expect((area() - before).abs(), greaterThanOrEqualTo(before * .15));
  debugPrintSynchronously(
    'GALLERY_RESIZED $stage ${size().width}x${size().height}',
  );
  await _checkpoint(tester, '$stage-resized');
}

Future<void> _galleryJourney(WidgetTester tester) async {
  const fold = bool.fromEnvironment('FOLD_DURING_GALLERY');
  await _tap(tester, _action('메뉴'));
  final menu = find.byType(OneUiPopoutMenu<String>);
  expect(menu, findsOneWidget);
  await _checkpoint(tester, 'menu');
  await _tap(tester, find.descendant(of: menu, matching: find.text('설정')));
  expect(menu, findsNothing);
  final title = find.text('앨범 한 줄에 표시할 개수');
  expect(title, findsOneWidget);
  await _checkpoint(tester, 'dialog');
  await _tap(tester, find.text('3개'));
  if (fold) await _waitForDisplay(tester, 'dialog');
  final selected = find.ancestor(
    of: find.text('3개'),
    matching: find.byType(OneUiTappable),
  );
  expect(tester.widget<OneUiTappable>(selected).semanticsChecked, isTrue);
  await _tap(tester, find.text('확인'));
  expect(title, findsNothing);

  await _tap(tester, find.text('여행'));
  await _tap(tester, _action('제주 해안'));
  final viewer = find.byType(InteractiveViewer);
  expect(viewer, findsOneWidget);
  await tester.tapAt(tester.getCenter(viewer));
  await tester.pump(const Duration(milliseconds: 400));
  await _settle(tester);
  expect(find.text('제주 해안').hitTestable(), findsNothing);
  await _checkpoint(tester, 'photo');
  if (fold) {
    await _waitForDisplay(tester, 'photo');
    expect(viewer, findsOneWidget);
    expect(find.text('제주 해안').hitTestable(), findsNothing);
  }
  for (var i = 0; i < 2; i++) {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await _tap(tester, _key('galaxy-demo-back'));
    } else {
      await tester.binding.handlePopRoute();
      await _settle(tester);
    }
    expect(viewer, findsNothing);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Open all app examples and return without restarting the host', (
    tester,
  ) async {
    await gallery.main();
    await _settle(tester);
    final view = tester.view;
    final scale = view.devicePixelRatio;
    final size = view.physicalSize / scale;
    final system = tester.platformDispatcher.platformBrightness;
    final home = tester.element(find.byType(ComponentsHome));
    expect(OneUiTheme.of(home).brightness, system);
    const expected = String.fromEnvironment('EXPECTED_BRIGHTNESS');
    if (expected.isNotEmpty) expect(system.name, expected);
    debugPrintSynchronously(
      'GALLERY_DEVICE ${defaultTargetPlatform.name} ${system.name} '
      '${size.width}x${size.height} @$scale top=${view.padding.top / scale} '
      'left=${view.padding.left / scale} right=${view.padding.right / scale} '
      'bottom=${view.padding.bottom / scale}',
    );
    await _checkpoint(tester, 'home');
    await _tap(
      tester,
      find.byWidgetPredicate(
        (w) =>
            w is OneUiTappable &&
            const {'Open Apps', '앱 예제 열기'}.contains(w.semanticsLabel),
      ),
    );
    final hub = find.byType(GalaxyHubPage);
    expect(hub, findsOneWidget);
    await _checkpoint(tester, 'apps');

    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    final exit = _key('galaxy-demo-exit');
    for (final app in GalaxyApp.values) {
      await _tap(tester, _key('galaxy-demo-${app.slug}'));
      final launch = _key('launch-${app.slug}');
      await _tap(tester, launch);
      final demo = find.byType(GalaxyDemoNavigation);
      final context = tester.element(demo);
      expect(ModalRoute.settingsOf(context)?.name, app.launchRoute);
      expect(OneUiTheme.of(context).brightness, system);
      await _checkpoint(tester, app.slug);
      if (app == GalaxyApp.gallery) await _galleryJourney(tester);
      if (ios) {
        expect(exit.hitTestable(), findsOneWidget);
        final rect = tester.getRect(exit);
        final ratio = view.devicePixelRatio;
        expect(rect.top, greaterThanOrEqualTo(view.padding.top / ratio));
        expect(rect.left, greaterThanOrEqualTo(view.padding.left / ratio));
        expect(rect.height, greaterThanOrEqualTo(44));
        expect(
          rect.right,
          lessThanOrEqualTo(
            (view.physicalSize.width - view.padding.right) / ratio,
          ),
        );
        await _tap(tester, exit);
      } else {
        expect(exit, findsNothing);
        await tester.binding.handlePopRoute();
        await _settle(tester);
      }
      expect(launch.hitTestable(), findsOneWidget);
      expect(demo, findsNothing);
      await _tap(
        tester,
        find.byWidgetPredicate(
          (w) =>
              w is OneUiIconButton && const {'Back', '뒤로'}.contains(w.tooltip),
        ),
      );
      expect(hub, findsOneWidget);
      expect(Navigator.canPop(tester.element(hub)), isFalse);
      debugPrintSynchronously('GALLERY_RETURN ${app.slug}');
    }
  });
}
