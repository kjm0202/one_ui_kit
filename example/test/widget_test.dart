import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/catalog/components_home.dart';
import 'package:one_ui_kit_example/catalog/registry.dart';
import 'package:one_ui_kit_example/catalog/styles_page.dart';
import 'package:one_ui_kit_example/gallery_l10n.dart';
import 'package:one_ui_kit_example/gallery_page.dart';
import 'package:one_ui_kit_example/pages/galaxy_connections_page.dart';
import 'package:one_ui_kit_example/pages/galaxy_hub_page.dart';
import 'package:one_ui_kit_example/pages/icons_browser_page.dart';
import 'package:one_ui_kit_example/pages/settings_demo_page.dart';

import 'catalog_test_support.dart';

Future<void> openIcons(WidgetTester tester) async {
  await openTab(tester, 'Styles');
  await tap(tester, keyed('style-icons'));
}

void main() {
  for (final size in [const Size(360, 780), const Size(1024, 768)]) {
    testWidgets('Three gallery destinations and preview settings at $size', (
      tester,
    ) async {
      await launch(tester, size: size);
      expect(find.byType(ComponentsHome), findsOneWidget);
      expect(find.byType(GalaxyHubPage), findsNothing);
      for (final group in Category.values) {
        expect(keyed('group-${group.name}').hitTestable(), findsOneWidget);
      }
      await openTab(tester, 'Apps');
      expect(find.byType(GalaxyHubPage), findsOneWidget);
      for (final app in GalaxyApp.values) {
        expect(keyed('galaxy-demo-${app.slug}').hitTestable(), findsOneWidget);
      }
      await openTab(tester, 'Styles');
      expect(find.byType(StylesPage), findsOneWidget);
      final settings = keyed('preview-settings');
      expect(settings.hitTestable(), findsOneWidget);
      expect(tester.widget<OneUiListTile>(settings).title, 'Preview settings');
      expect(
        tester.getBottomLeft(settings).dy,
        lessThanOrEqualTo(tester.getTopLeft(keyed('style-colors')).dy),
      );
      await tap(tester, settings);
      expect(find.byType(SettingsDemoPage), findsOneWidget);
      expect(find.byType(OneUiSearchBar), findsNothing);
      await back(tester);
      expect(find.byType(StylesPage), findsOneWidget);
      await openTab(tester, 'Components');
      expect(keyed('component-search'), findsOneWidget);
    });
  }

  testWidgets('Live mode, accent and blur reach pushed and retained pages', (
    tester,
  ) async {
    await launch(tester);
    await tap(tester, keyed('group-overlays'));
    await tap(tester, keyed('sample-dialog'));
    await tap(tester, find.text('Select'));
    await pushPreviewSettings(tester);
    await tap(tester, find.text('Dark'));
    await tap(tester, keyed('accent-Galaxy Mint'));
    await tap(tester, find.text('Backdrop blur'));
    OneUiThemeData theme() =>
        OneUiTheme.of(tester.element(find.byType(GalleryPage)));
    expect(theme().isDark, isTrue);
    expect(theme().colorScheme.primary, const Color(0xFF22C9A6));
    expect(theme().blurEnabled, isFalse);
    await tap(tester, find.text('Preview dialog'));
    expect(find.byType(OneUiDialog), findsOneWidget);
    await tap(tester, find.text('Close'));
    await back(tester);
    expect(code(tester), contains('showOneUiSelectionDialog'));
    expect(theme().isDark, isTrue);
    await openTab(tester, 'Styles');
    await tap(tester, keyed('style-colors'));
    expect(find.text('#22C9A6'), findsWidgets);
    await openTab(tester, 'Components');
    expect(theme().blurEnabled, isFalse);
    expect(find.byType(ComponentsHome), findsOneWidget);
  });

  testWidgets('Icon search survives scrolling offscreen at large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester, size: const Size(320, 600));
    await openIcons(tester);
    final editor = find.byType(EditableText);
    await tester.enterText(editor, 'a');
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    final scroll = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byType(IconsBrowserPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    scroll.position.jumpTo(scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(editor, findsNothing);
    scroll.position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(editor).controller.text, 'a');
    expect(tester.takeException(), isNull);
  });

  testWidgets('App summary launches settings and connections can pop', (
    tester,
  ) async {
    await launch(tester);
    await openTab(tester, 'Apps');
    await tap(tester, keyed('galaxy-demo-settings'));
    expect(find.byType(AppOverviewPage), findsOneWidget);
    await tap(tester, keyed('launch-settings'));
    await tap(tester, find.text('연결').first);
    expect(find.byType(GalaxyConnectionsPage), findsOneWidget);
    await back(tester);
    expect(find.byType(GalaxyConnectionsPage), findsNothing);
    await back(tester);
    expect(find.byType(AppOverviewPage), findsOneWidget);
  });

  testWidgets(
    'Connections opens compact and pulls the toolbar below the title',
    (tester) async {
      await launch(tester, route: GalaxyApp.settings.launchRoute);
      await tap(tester, find.text('연결').first);
      final page = find.byType(GalaxyConnectionsPage);
      final card = find
          .descendant(of: page, matching: find.byType(OneUiCardGroup))
          .first;
      final collapsedTop = tester.getTopLeft(card).dy;
      expect(collapsedTop, closeTo(64, 1));
      final scroll = find.descendant(
        of: page,
        matching: find.byType(CustomScrollView),
      );
      await tester.timedDrag(
        scroll,
        const Offset(0, 130),
        const Duration(milliseconds: 650),
      );
      await tester.pumpAndSettle();
      // SeslAppBarHelper uses the 34% height tier at 780 dp. This host
      // has zero top inset and one physical pixel per logical pixel.
      expect(tester.getTopLeft(card).dy, (780 * .34).floorToDouble());
      final title = find.descendant(
        of: find.byType(OneUiEnlargedHeader),
        matching: find.text('연결'),
      );
      final back = find.byWidgetPredicate(
        (w) => w is OneUiTappable && w.semanticsLabel == 'Back',
      );
      expect(tester.getCenter(title).dy, lessThan(tester.getCenter(back).dy));
      final wifi = find
          .descendant(of: page, matching: find.byType(OneUiSwitch))
          .first;
      // sesl_switch_preference_screen_widget_divider includes the 13 dp
      // start inset and spans the full 196 px S25 Wi-Fi row.
      final target = tester.getRect(wifi);
      expect(target.width, 13 + 32);
      expect(target.height, closeTo(196 / 3, .001));
      expect(target.right, 360 - 10 - 22);
      await tester.tap(wifi);
      await tester.pumpAndSettle();
      expect(tester.widget<OneUiSwitch>(wifi).value, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Icon browser filters the full catalog and copies Dart names', (
    tester,
  ) async {
    await launch(tester, size: const Size(390, 844));
    await openIcons(tester);
    expect(
      find.text('${OneUiIcons.all.length} of ${OneUiIcons.all.length} icons'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(EditableText), 'bluetooth');
    await tester.pumpAndSettle();
    expect(find.text('1 of ${OneUiIcons.all.length} icons'), findsOneWidget);
    expect(keyed('icon-back'), findsNothing);
    String? value;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        value = call.arguments['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.tap(keyed('icon-bluetooth'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(value, 'OneUiIcons.bluetooth');
    expect(
      find.widgetWithText(OneUiToast, 'Copied to clipboard'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'non-existent');
    await tester.pumpAndSettle();
    expect(find.text('No matching icons'), findsOneWidget);
  });

  void expectBottomLabels(WidgetTester tester, List<String> labels) {
    final bar = find.byType(OneUiNavigationBar);
    final navigation = tester.widget<OneUiNavigationBar>(bar);
    expect(navigation.showLabels, isTrue);
    expect(navigation.destinations.map((d) => d.label), labels);
    expect(navigation.fabIcon, isNull);
    expect(navigation.floatingActionButton, isNull);
    for (final label in labels) {
      final text = find.descendant(of: bar, matching: find.text(label));
      expect(text.hitTestable(), findsOneWidget);
      final rect = tester.getRect(text);
      expect(rect.width, greaterThan(0));
      expect(rect.height, greaterThan(0));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(360));
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.bottom, lessThanOrEqualTo(780));
    }
  }

  const englishTabs = ['Components', 'Apps', 'Styles'];
  const koreanTabs = ['컴포넌트', '앱 예제', '스타일'];
  testWidgets('Korean device locale localizes all destinations at 360dp', (
    tester,
  ) async {
    await launch(tester, locale: const Locale('ko', 'KR'));
    expectBottomLabels(tester, koreanTabs);
    expect(find.text('대화상자와 메뉴'), findsOneWidget);
    await openTab(tester, '앱 예제', korean: true);
    expect(find.text('갤러리'), findsOneWidget);
    await openTab(tester, '스타일', korean: true);
    expect(find.text('타이포그래피'), findsOneWidget);
    await tap(tester, keyed('preview-settings'));
    expect(find.text('언어'), findsOneWidget);
  });

  testWidgets(
    'Language changes apply to the current stack without losing a query',
    (tester) async {
      await launch(tester);
      expectBottomLabels(tester, englishTabs);
      await tester.enterText(find.byType(EditableText), 'OneUiButton');
      await tester.pumpAndSettle();
      await tap(tester, keyed('sample-button'));
      await pushPreviewSettings(tester);
      await tap(tester, find.text('한국어'));
      expectBottomLabels(tester, koreanTabs);
      expect(find.text('배경 블러'), findsOneWidget);
      await back(tester);
      expect(find.text('저장'), findsOneWidget);
      await back(tester);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'OneUiButton',
      );
      expect(find.text('버튼'), findsOneWidget);
      await openTab(tester, '스타일', korean: true);
      await tap(tester, keyed('preview-settings'));
      await tap(tester, find.text('English'));
      expectBottomLabels(tester, englishTabs);
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Theme mode'), findsOneWidget);
      await openTab(tester, 'Apps');
      expect(find.text('Gallery'), findsOneWidget);
      await openTab(tester, 'Styles');
      expect(find.text('Typography'), findsOneWidget);
    },
  );

  testWidgets('Initial language override wins over device locale', (
    tester,
  ) async {
    await launch(
      tester,
      locale: const Locale('ko', 'KR'),
      language: GalleryLanguage.en,
    );
    expectBottomLabels(tester, englishTabs);
    expect(find.text('Buttons & actions'), findsOneWidget);
  });

  testWidgets(
    'Adaptive rail expands, toggles theme, and preserves search on resize',
    (tester) async {
      await launch(tester, size: const Size(390, 844));
      await openIcons(tester);
      final search = find.descendant(
        of: find.byKey(const ValueKey('icon-search')),
        matching: find.byType(EditableText),
      );
      await tester.enterText(search, 'bluetooth');
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(1024, 768);
      await tester.pumpAndSettle();
      expect(find.byType(OneUiNavigationBar), findsNothing);
      expect(find.byType(OneUiNavigationRailLayout), findsOneWidget);
      expect(find.text('1 of ${OneUiIcons.all.length} icons'), findsOneWidget);
      await tester.tap(
        find.byWidgetPredicate(
          (w) =>
              w is OneUiTappable &&
              w.semanticsLabel == 'Toggle navigation menu',
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<OneUiNavigationRail>(find.byType(OneUiNavigationRail))
            .expanded,
        isTrue,
      );
      final theme = find.byWidgetPredicate(
        (w) =>
            w is OneUiIconButton && w.semanticsLabel == 'Toggle gallery theme',
      );
      bool dark() =>
          OneUiTheme.of(tester.element(find.byType(IconsBrowserPage))).isDark;
      final initial = dark();
      await tap(tester, theme);
      expect(dark(), !initial);
      await tap(tester, theme);
      expect(dark(), initial);
      expect(tester.takeException(), isNull);
    },
  );
}
