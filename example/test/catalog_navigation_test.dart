import 'dart:ui' show SemanticsAction;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/catalog/component_page.dart';
import 'package:one_ui_kit_example/catalog/components_home.dart';
import 'package:one_ui_kit_example/catalog/registry.dart';
import 'package:one_ui_kit_example/catalog/styles_page.dart';
import 'package:one_ui_kit_example/gallery_l10n.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_demo_index.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_media.dart';
import 'package:one_ui_kit_example/pages/galaxy_hub_page.dart';

import 'catalog_test_support.dart';

void main() {
  test(
    'Each catalog entry and app has one route and reciprocal references',
    () {
      final routes = [
        ...Sample.values.map((s) => s.route),
        ...GalaxyApp.values.map((app) => app.route),
        ...Category.values.map((group) => group.route),
        ...StyleSection.values.map((style) => style.route),
        ...buildGalaxyDemoRoutes().keys,
      ];
      expect(routes.toSet(), hasLength(routes.length));
      expect(
        Sample.values.map((s) => s.api).toSet(),
        hasLength(Sample.values.length),
      );
      expect(
        Category.values.expand((g) => g.samples),
        unorderedEquals(Sample.values),
      );
      for (final sample in Sample.values) {
        for (final term in [sample.api, sample.en, sample.ko]) {
          expect(Sample.find(term).first, sample, reason: term);
        }
        expect(sample.apps.toSet().length, sample.apps.length);
        for (final app in sample.apps) {
          expect(app.samples, contains(sample));
        }
      }
      for (final app in GalaxyApp.values) {
        expect(app.samples, isNotEmpty);
        expect(
          app.samples,
          unorderedEquals(Sample.values.where((s) => s.apps.contains(app))),
        );
        expect(buildGalaxyDemoRoutes(), contains(app.launchRoute));
      }
      for (final variant in SampleVariant.values) {
        expect(Sample.find(variant.api), contains(variant.sample));
        expect(
          SampleVariant.resolve(variant.sample, query: variant.api),
          variant,
        );
      }
      for (final term in [
        '다이얼로그',
        '대화 상자',
        'Dialog',
        'showOneUiSelectionDialog<int>()',
        'OneUi_Dialog',
      ]) {
        expect(Sample.find(term), [Sample.dialog]);
      }
      for (final query in ['OneUiAppIcon.image', '앱 아이콘', 'app icon']) {
        expect(Sample.find(query).first, Sample.bottomBar);
        expect(
          SampleVariant.resolve(Sample.bottomBar, query: query),
          SampleVariant.dock,
        );
      }
      expect(Sample.find('OneUiMenuItem.iconImage').first, Sample.popout);
      expect(Sample.find('OneUiButton').first, Sample.button);
      expect(Sample.find('   '), isEmpty);
    },
  );

  for (final (size, columns) in [
    (const Size(320, 568), 2),
    (const Size(360, 780), 2),
    (const Size(1024, 768), 3),
  ]) {
    testWidgets(
      'Preview cards make $columns columns at $size with one tap each',
      (tester) async {
        await launch(tester, size: size, language: GalleryLanguage.ko);
        final positions = <Offset>[];
        for (final group in Category.values) {
          final tile = keyed('group-${group.name}');
          expect(tile.hitTestable(), findsOneWidget);
          positions.add(tester.getTopLeft(tile));
          final node = tester.getSemantics(find.bySemanticsLabel(group.ko));
          expect(node.label, group.ko);
          expect(
            node.getSemanticsData().hasAction(SemanticsAction.tap),
            isTrue,
          );
          var children = 0;
          node.visitChildren((_) {
            children++;
            return true;
          });
          expect(children, 0, reason: group.name);
        }
        expect(positions.map((o) => o.dx).toSet(), hasLength(columns));
        expect(positions.map((o) => o.dy).toSet(), hasLength(6 ~/ columns));
        // The miniature switches are illustrations, and the whole tile opens the category.
        await tester.tapAt(tester.getCenter(find.byType(OneUiSwitch)));
        await tester.pumpAndSettle();
        expect(
          tester.widget<CategoryPage>(find.byType(CategoryPage)).group,
          Category.inputs,
        );
        await back(tester);
        expect(find.byType(ComponentsHome), findsOneWidget);
      },
    );
  }

  testWidgets(
    'one glass tab bar stays fixed across a push, pop and interrupted slide',
    (tester) async {
      await launch(tester);
      final bar = find.byType(OneUiNavigationBar);
      final original = tester.getRect(bar);
      void expectStationary() {
        expect(bar, findsOneWidget);
        expect(tester.getRect(bar), original);
        expect(
          find.descendant(of: bar, matching: find.byType(BackdropFilter)),
          findsOneWidget,
        );
      }

      for (final interrupt in [false, true]) {
        await tester.tap(keyed('group-overlays'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 92));
        expectStationary();
        if (!interrupt) await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 54));
        expectStationary();
        await tester.pumpAndSettle();
        expectStationary();
        expect(find.byType(ComponentsHome), findsOneWidget);
      }
      await openTab(tester, 'Apps');
      expect(find.byType(GalaxyHubPage), findsOneWidget);
    },
  );

  testWidgets(
    'wide navigation rail stays fixed, keeps expanded state, and hides in demos',
    (tester) async {
      await launch(tester, size: const Size(1024, 768));
      final rail = find.byType(OneUiNavigationRail);
      final original = tester.getRect(rail);
      void expectStationary(Rect expected) {
        expect(rail, findsOneWidget);
        expect(tester.getRect(rail), expected);
      }

      for (final interrupt in [false, true]) {
        await tester.tap(keyed('group-overlays'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 92));
        expectStationary(original);
        if (!interrupt) await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 54));
        expectStationary(original);
        await tester.pumpAndSettle();
        expectStationary(original);
        expect(find.byType(ComponentsHome), findsOneWidget);
      }

      // Expanding the rail persists across nested navigation and fullscreen demos.
      await tap(tester, find.bySemanticsLabel('Toggle navigation menu'));
      expect(tester.widget<OneUiNavigationRail>(rail).expanded, isTrue);
      final expandedRect = tester.getRect(rail);
      expect(expandedRect.width, greaterThan(original.width));

      await openTab(tester, 'Apps');
      expectStationary(expandedRect);
      await tap(tester, keyed('galaxy-demo-gallery'));
      expectStationary(expandedRect);
      expect(tester.widget<OneUiNavigationRail>(rail).expanded, isTrue);

      await tap(tester, keyed('launch-gallery'));
      expect(find.byType(GalaxyPhotoDemo), findsOneWidget);
      expect(rail, findsNothing);

      await back(tester);
      expect(find.byType(AppOverviewPage), findsOneWidget);
      expectStationary(expandedRect);
      expect(tester.widget<OneUiNavigationRail>(rail).expanded, isTrue);

      await openTab(tester, 'Styles');
      expect(find.byType(StylesPage), findsOneWidget);
      expectStationary(expandedRect);
      expect(find.byType(Navigator, skipOffstage: false), findsOneWidget);
    },
  );

  testWidgets('Each grid category opens its complete canonical list', (
    tester,
  ) async {
    await launch(tester);
    for (final group in Category.values) {
      await tap(tester, keyed('group-${group.name}'));
      for (final sample in Sample.values) {
        expect(
          keyed('sample-${sample.name}'),
          sample.group == group ? findsOneWidget : findsNothing,
        );
      }
      await tap(tester, keyed('sample-${group.samples.first.name}'));
      expect(
        tester.widget<ComponentPage>(find.byType(ComponentPage)).sample,
        group.samples.first,
      );
      await back(tester);
      await back(tester);
    }
  });

  testWidgets(
    'Search preselects the matching API and respects changes on back',
    (tester) async {
      await launch(tester);
      for (final variant in SampleVariant.values) {
        await tester.enterText(find.byType(EditableText), variant.api);
        await tester.pumpAndSettle();
        final row = keyed('sample-${variant.sample.name}');
        expect(tester.widget<OneUiListTile>(row).subtitle, variant.api);
        await tap(tester, row);
        expect(code(tester), contains(variant.api));
        await back(tester);
        expect(
          tester
              .widget<EditableText>(find.byType(EditableText))
              .controller
              .text,
          variant.api,
        );
      }
      await tester.enterText(find.byType(EditableText), 'zzzzzzzz');
      await tester.pumpAndSettle();
      expect(find.textContaining('No matches.'), findsOneWidget);
      await tap(tester, find.bySemanticsLabel('Clear search'));
      expect(keyed('group-actions'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'OneUiButton');
      await tester.pumpAndSettle();
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(code(tester), startsWith('OneUiButton('));
    },
  );

  testWidgets('Initial links preserve tab selection and a single index', (
    tester,
  ) async {
    int tab() => tester
        .widget<OneUiNavigationBar>(find.byType(OneUiNavigationBar))
        .selectedIndex;
    for (final url in ['/galaxy-apps', galaxyDemoIndexRoute]) {
      await launch(tester, route: url);
      expect(tab(), 1);
      expect(find.byType(GalaxyHubPage, skipOffstage: false), findsOneWidget);
      expect(
        Navigator.canPop(tester.element(find.byType(GalaxyHubPage))),
        isFalse,
      );
    }
    await launch(tester, route: StyleSection.colors.route);
    expect(tab(), 2);
    await pushPreviewSettings(tester);
    expect(tab(), 2);
    await back(tester);
    expect(
      tester.widget<StylePage>(find.byType(StylePage)).section,
      StyleSection.colors,
    );
    await back(tester);
    expect(tab(), 2);
    expect(find.byType(StylesPage), findsOneWidget);
  });

  testWidgets('App links select the API used and retain the starting tab', (
    tester,
  ) async {
    for (final (app, variant) in [
      (GalaxyApp.notes, SampleVariant.palette),
      (GalaxyApp.health, SampleVariant.linear),
      (GalaxyApp.gallery, SampleVariant.modernSheet),
      (GalaxyApp.notes, SampleVariant.classicSheet),
      (GalaxyApp.clock, SampleVariant.notched),
      (GalaxyApp.phone, SampleVariant.selection),
    ]) {
      await launch(tester, route: app.route);
      final row = keyed('sample-${variant.sample.name}');
      expect(tester.widget<OneUiListTile>(row).subtitle, variant.api);
      await tap(tester, row);
      expect(code(tester), contains(variant.api));
      expect(
        tester
            .widget<OneUiNavigationBar>(find.byType(OneUiNavigationBar))
            .selectedIndex,
        1,
      );
      await back(tester);
      expect(row.hitTestable(), findsOneWidget);
      await back(tester);
      expect(find.byType(GalaxyHubPage), findsOneWidget);
    }
  });

  testWidgets(
    'App overview, linked selection dialog and live Gallery form one back stack',
    (tester) async {
      await launch(tester, language: GalleryLanguage.ko);
      await openTab(tester, '앱 예제', korean: true);
      await tap(tester, keyed('galaxy-demo-gallery'));
      await tap(tester, keyed('sample-dialog'));
      expect(code(tester), contains('showOneUiSelectionDialog<int>'));
      await revealRelatedApp(tester, 'gallery');
      expect(find.text('메뉴 → 설정 → 앨범 한 줄에 표시할 개수'), findsOneWidget);
      await tap(tester, keyed('related-gallery'));
      expect(find.byType(GalaxyPhotoDemo), findsOneWidget);
      await tap(tester, find.text('메뉴'));
      await tap(
        tester,
        find.descendant(
          of: find.byType(OneUiPopoutMenu<String>),
          matching: find.text('설정'),
        ),
      );
      expect(find.text('앨범 한 줄에 표시할 개수'), findsOneWidget);
      await tap(tester, find.text('3개'));
      await tap(tester, find.text('확인'));
      expect(find.byType(OneUiSelectionDialog<int>), findsNothing);
      await back(tester);
      expect(code(tester), contains('showOneUiSelectionDialog<int>'));
      await back(tester);
      expect(find.byType(AppOverviewPage), findsOneWidget);
      await back(tester);
      expect(find.byType(GalaxyHubPage), findsOneWidget);
      expect(find.byType(Navigator, skipOffstage: false), findsOneWidget);
    },
  );

  testWidgets(
    'A broad search is lazy and tabs preserve its scroll and text, but not focus',
    (tester) async {
      await launch(tester);
      await tester.enterText(find.byType(EditableText), 'OneUi');
      await tester.pumpAndSettle();
      expect(keyed('sample-rings'), findsNothing);
      final state = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      state.position.jumpTo(420);
      await tester.pumpAndSettle();
      await openTab(tester, 'Apps');
      expect(find.byType(EditableText), findsNothing);
      await openTab(tester, 'Components');
      expect(state.position.pixels, closeTo(420, 1));
      state.position.jumpTo(0);
      await tester.pumpAndSettle();
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.controller.text, 'OneUi');
      expect(field.focusNode.hasFocus, isFalse);
    },
  );

  testWidgets('Related apps load on scroll without resetting the preview', (
    tester,
  ) async {
    await launch(tester, route: Sample.dialog.route);
    expect(keyed('related-gallery'), findsNothing);
    await tap(tester, find.text('Legacy'));
    final current = code(tester);
    expect(current, contains('OneUiDialogStyle.legacy'));
    await revealRelatedApp(tester, Sample.dialog.apps.last.slug);
    expect(keyed('related-gallery'), findsOneWidget);
    expect(keyed('live-preview').hitTestable(), findsNothing);
    final page = Scrollable.of(tester.element(find.byType(OneUiSliverAppBar)));
    page.position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(keyed('open-dialog').hitTestable(), findsOneWidget);
    expect(code(tester), current);
  });

  testWidgets('Copy uses the current, full code, including hidden lines', (
    tester,
  ) async {
    await launch(tester, route: Sample.dialog.route);
    final clipboard = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard.add(call.arguments['text'] as String);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final initial = code(tester);
    expect(
      tester.widget<Text>(keyed('sample-code')).maxLines,
      lessThan(initial.split('\n').length),
    );
    await tap(tester, find.text('Legacy'));
    final updated = code(tester);
    expect(updated, isNot(initial));
    expect(updated, contains('OneUiDialogStyle.legacy'));
    await tap(tester, keyed('copy-code'));
    expect(clipboard, [updated]);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tap(tester, keyed('expand-code'));
    expect(tester.widget<Text>(keyed('sample-code')).maxLines, isNull);
    expect(code(tester), updated);
    await tap(tester, keyed('expand-code'));
    expect(tester.widget<Text>(keyed('sample-code')).maxLines, isNotNull);
  });
}
