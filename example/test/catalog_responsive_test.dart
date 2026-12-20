import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/catalog/registry.dart';
import 'package:one_ui_kit_example/catalog/styles_page.dart';
import 'package:one_ui_kit_example/gallery_l10n.dart';

import 'catalog_test_support.dart';

void main() {
  for (final (size, inset) in [
    (const Size(320, 568), 265.0),
    (const Size(780, 360), 184.0),
    (const Size(360, 780), 350.0),
  ]) {
    testWidgets('Search remains usable with keyboard at $size', (tester) async {
      await launch(tester, size: size, language: GalleryLanguage.ko);
      addTearDown(tester.view.resetViewInsets);
      final input = find.byType(EditableText);
      await tester.tap(input.hitTestable());
      await tester.pumpAndSettle();
      tester.view.viewInsets = FakeViewPadding(bottom: inset);
      await tester.pumpAndSettle();
      final field = tester.widget<EditableText>(input);
      expect(field.focusNode.hasFocus, isTrue);
      expect(input.hitTestable(), findsOneWidget);
      expect(
        tester.getBottomLeft(input).dy,
        lessThanOrEqualTo(size.height - inset),
      );
      tester.testTextInput.enterText('다이얼로그');
      await tester.pumpAndSettle();
      final row = keyed('sample-dialog');
      expect(tester.getCenter(row).dy, lessThan(size.height - inset));
      expect(row.hitTestable(), findsOneWidget);
      await tester.tap(row);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(keyed('open-dialog'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('뒤로').hitTestable());
      await tester.pumpAndSettle();
      expect(row.hitTestable(), findsOneWidget);
      expect(field.controller.text, '다이얼로그');
      expect(field.focusNode.hasFocus, isFalse);
    });
  }

  testWidgets(
    'Small phones can reach every preview and app with one swipe per tab',
    (tester) async {
      const padding = FakeViewPadding(top: 34, bottom: 16);
      tester.view.padding = padding;
      tester.view.viewPadding = padding;
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await launch(tester, size: const Size(320, 568));

      Future<void> checkGrid(Iterable<Finder> tiles) async {
        expect(tiles.first.hitTestable(), findsOneWidget);
        final belowFold = tiles
            .where((tile) => tile.hitTestable().evaluate().isEmpty)
            .toList();
        await tester.dragFrom(const Offset(160, 410), const Offset(0, -340));
        await tester.pumpAndSettle();
        for (final tile in belowFold) {
          expect(tile.hitTestable(), findsOneWidget);
        }
        await tester.tap(tiles.last.hitTestable());
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Back').hitTestable(), findsOneWidget);
        await back(tester);
        expect(tiles.last.hitTestable(), findsOneWidget);
      }

      await checkGrid(Category.values.map((g) => keyed('group-${g.name}')));
      await openTab(tester, 'Apps');
      await checkGrid(
        GalaxyApp.values.map((app) => keyed('galaxy-demo-${app.slug}')),
      );
    },
  );

  testWidgets(
    'Landscape leaves room for every category and app above the system bar',
    (tester) async {
      const size = Size(740, 320);
      const padding = FakeViewPadding(top: 34, bottom: 12);
      tester.view.padding = padding;
      tester.view.viewPadding = padding;
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await launch(tester, size: size, language: GalleryLanguage.ko);
      void visible(Finder tile) {
        expect(tile.hitTestable(), findsOneWidget);
        expect(
          tester.getBottomLeft(tile).dy,
          lessThanOrEqualTo(size.height - padding.bottom),
        );
      }

      for (final group in Category.values) {
        visible(keyed('group-${group.name}'));
      }
      await openTab(tester, '앱 예제', korean: true);
      for (final app in GalaxyApp.values) {
        visible(keyed('galaxy-demo-${app.slug}'));
      }
    },
  );

  testWidgets('Duo app labels clear the floating tabs and side status area', (
    tester,
  ) async {
    const size = Size(466, 678);
    const padding = FakeViewPadding(right: 75, bottom: 34);
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await launch(tester, size: size, language: GalleryLanguage.ko);
    await openTab(tester, '앱 예제', korean: true);
    final top = tester.getTopLeft(find.byType(OneUiNavigationBar)).dy;
    for (final app in GalaxyApp.values) {
      final cell = keyed('galaxy-demo-${app.slug}');
      final label = find.descendant(of: cell, matching: find.byType(Text));
      final rect = tester.getRect(label);
      expect(rect.bottom, lessThanOrEqualTo(top), reason: app.slug);
      expect(rect.right, lessThanOrEqualTo(size.width - padding.right));
      expect(cell.hitTestable(), findsOneWidget);
    }
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('Rotating through the short toolbar keeps the search and caret', (
    tester,
  ) async {
    await launch(tester);
    final input = find.byType(EditableText);
    await tester.enterText(input, 'OneUiDialog');
    await tester.pumpAndSettle();
    final field = tester.widget<EditableText>(input);
    final selection = field.controller.selection;
    for (final size in [const Size(780, 360), const Size(360, 780)]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      final after = tester.widget<EditableText>(input);
      expect(after.controller.text, 'OneUiDialog');
      expect(after.controller.selection, selection);
      expect(after.focusNode, same(field.focusNode));
      expect(after.focusNode.hasFocus, isTrue);
      expect(keyed('sample-dialog').hitTestable(), findsOneWidget);
    }
  });

  testWidgets('Code scroll resets after an option change and a collapse', (
    tester,
  ) async {
    await launch(
      tester,
      size: const Size(320, 600),
      route: Sample.dialog.route,
    );
    final source = keyed('sample-code');
    final scroll = find
        .ancestor(of: source, matching: find.byType(SingleChildScrollView))
        .first;
    final controller = tester.widget<SingleChildScrollView>(scroll).controller!;
    await Scrollable.ensureVisible(tester.element(source), alignment: .4);
    await tester.pumpAndSettle();
    controller.jumpTo(40);
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(0));
    await tap(tester, find.text('Legacy'));
    expect(controller.offset, 0);
    await tap(tester, keyed('expand-code'));
    controller.jumpTo(50);
    await tester.pumpAndSettle();
    await tap(tester, keyed('expand-code'));
    expect(controller.offset, 0);
  });

  testWidgets(
    'Motion samples use the selected duration and honor reduced motion',
    (tester) async {
      await launch(tester, route: StyleSection.motion.route);
      double position() =>
          (tester.widget<Align>(keyed('motion-sample')).alignment as Alignment)
              .x;
      final end = position();
      final slow = find.text('slow · ${OneUiMotion.slow.inMilliseconds} ms');
      await tester.tap(slow);
      await tester.pump();
      expect(position(), lessThan(0));
      await tester.pump(const Duration(milliseconds: 180));
      expect(position(), lessThan(end));
      await tester.pumpAndSettle();
      expect(position(), end);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Play'));
      await tester.pump();
      expect(position(), end);
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
    },
  );

  testWidgets(
    'The three blur previews keep the photo visible behind their labels',
    (tester) async {
      await launch(tester, route: StyleSection.effects.route);
      for (final (name, sigma) in const [
        ('subtleSigma', OneUiBlur.subtleSigma),
        ('navigationSigma', OneUiBlur.navigationSigma),
        ('sigma', OneUiBlur.sigma),
      ]) {
        final tile = find.widgetWithText(OneUiListTile, name);
        expect(tester.widget<OneUiListTile>(tile).standalone, isFalse);
        final surface = find.ancestor(
          of: tile,
          matching: find.byType(OneUiBlurSurface),
        );
        expect(tester.widget<OneUiBlurSurface>(surface).sigma, sigma);
      }
    },
  );

  testWidgets('Palette and token values match public values and clipboard', (
    tester,
  ) async {
    final copied = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add(call.arguments['text'] as String);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    Future<void> copy(Finder target, String expected) async {
      await tap(tester, target);
      expect(copied.last, expected);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    }

    await launch(tester, route: StyleSection.colors.route);
    await copy(
      keyed('light-background'),
      hexValue(OneUiColorScheme.light().background),
    );
    await copy(keyed('dark-scrim'), hexValue(OneUiColorScheme.dark().scrim));
    await launch(tester, route: StyleSection.corners.route);
    expect(find.text('${OneUiRadius.card.round()} dp'), findsWidgets);
    await copy(find.text('card'), 'OneUiRadius.card');
    await launch(tester, route: StyleSection.typography.route);
    await copy(
      find.textContaining('bodyEmphasised ·'),
      'OneUiTheme.of(context).textTheme.bodyEmphasised',
    );
    await launch(tester, route: StyleSection.spacing.route);
    await copy(find.text('listDividerInset'), 'OneUiSpacing.listDividerInset');
  });
}
