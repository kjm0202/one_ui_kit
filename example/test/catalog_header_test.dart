import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/catalog/registry.dart';
import 'package:one_ui_kit_example/catalog/styles_page.dart';

import 'catalog_test_support.dart';

final _bar = find.byType(OneUiSliverAppBar);

// The enlarged title is painted first. At full collapse only the compact
// title remains in the header. Exclude matching navigation and body labels.
Finder _titles(String title) =>
    find.descendant(of: _bar, matching: find.text(title));

ScrollPosition _position(WidgetTester tester) =>
    Scrollable.of(tester.element(_bar)).position;

double _opacity(WidgetTester tester, Finder title) => tester
    .widget<Opacity>(
      find.ancestor(of: title, matching: find.byType(Opacity)).first,
    )
    .opacity;

void _expectExpanded(WidgetTester tester, String title) {
  expect(find.text('One UI Kit'), findsNothing);
  expect(
    find.byWidgetPredicate(
      (w) =>
          w is OneUiIconButton &&
          (w.icon == OneUiIcons.settingsOutline ||
              w.icon == OneUiIcons.settings),
    ),
    findsNothing,
  );
  final titles = _titles(title);
  expect(titles, findsNWidgets(2));
  expect(find.semantics.byLabel(title), findsOneWidget);
  expect(_position(tester).pixels, 0);
  expect(_opacity(tester, titles.first), 1);
  expect(_opacity(tester, titles.last), 0);
  final large = tester.element(titles.first);
  expect(DefaultTextStyle.of(large).textAlign, TextAlign.center);
  expect(DefaultTextStyle.of(large).style.fontSize, greaterThanOrEqualTo(30));
  final viewport = find
      .ancestor(of: _bar, matching: find.byType(CustomScrollView))
      .first;
  expect(
    tester.getCenter(titles.first).dx,
    closeTo(tester.getCenter(viewport).dx, 1),
  );
}

void main() {
  testWidgets('Each catalog destination opens with its own centered title', (
    tester,
  ) async {
    await launch(tester);
    _expectExpanded(tester, 'Components');
    await tap(tester, keyed('group-actions'));
    _expectExpanded(tester, Category.actions.en);
    await tap(tester, keyed('sample-button'));
    _expectExpanded(tester, Sample.button.en);
    await openTab(tester, 'Apps');
    _expectExpanded(tester, 'Apps');
    await tap(tester, keyed('galaxy-demo-gallery'));
    _expectExpanded(tester, GalaxyApp.gallery.en);
    await openTab(tester, 'Styles');
    _expectExpanded(tester, 'Styles');
    await tap(tester, keyed('preview-settings'));
    _expectExpanded(tester, 'Preview settings');
    await tap(tester, find.bySemanticsLabel('Back'));
    await tap(tester, keyed('style-icons'));
    _expectExpanded(tester, 'Icons');
    expect(keyed('icon-search').hitTestable(), findsOneWidget);
  });

  testWidgets('The form tabs share a collapsing header and keep the drawer', (
    tester,
  ) async {
    await launch(tester, route: '/galaxy-controls');
    final titles = _titles('편집 도구');
    final tabs = find.byType(OneUiTopNavBar);
    final top = tester.getTopLeft(find.byType(OneUiScaffold)).dy;
    final menu = find.byWidgetPredicate(
      (w) => w is OneUiIconButton && w.tooltip == '메뉴 열기',
    );
    expect(_opacity(tester, titles.first), 1);
    expect(tester.getTopLeft(tabs).dy - top, closeTo(265, 1));
    expect(menu.hitTestable(), findsOneWidget);

    await tester.dragFrom(const Offset(30, 415), const Offset(0, -240));
    await tester.pumpAndSettle();
    expect(_opacity(tester, titles.last), 1);
    expect(tester.getTopLeft(tabs).dy - top, closeTo(64, 1));
    await tap(
      tester,
      find.descendant(of: tabs, matching: find.text('알림 및 범위')),
    );
    expect(find.text('알림 항목').hitTestable(), findsOneWidget);
    expect(tester.getTopLeft(tabs).dy - top, closeTo(64, 1));
    expect(menu.hitTestable(), findsOneWidget);
    await tester.dragFrom(const Offset(35, 354), const Offset(0, 245));
    await tester.pumpAndSettle();
    expect(_opacity(tester, titles.first), 1);
  });

  for (final short in [true, false]) {
    final title = short ? 'Components' : 'Colors';
    testWidgets('$title titles fade and snap in both directions', (
      tester,
    ) async {
      const padding = FakeViewPadding(top: 34, bottom: 16);
      tester.view.padding = padding;
      tester.view.viewPadding = padding;
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await launch(tester, route: short ? null : StyleSection.colors.route);
      _expectExpanded(tester, title);
      // 34% of the 730 dp usable height, truncated, minus the 64 dp toolbar.
      const extent = 248.0 - 64;
      final scroll = _position(tester);
      expect(
        scroll.maxScrollExtent,
        short ? closeTo(extent, .01) : greaterThan(extent + 200),
      );
      final titles = _titles(title);
      expect(
        tester.getCenter(titles.first).dy,
        closeTo(34 + 4 + 12 + extent / 2, 1),
      );
      for (final (fraction, large, compact) in [
        (.27, .5, 0.0),
        (.72, 0.0, .5),
      ]) {
        scroll.jumpTo(fraction * extent);
        await tester.pump();
        expect(_opacity(tester, titles.first), closeTo(large, .01));
        expect(_opacity(tester, titles.last), closeTo(compact, .01));
      }
      scroll.jumpTo(0);
      await tester.pump();
      Future<void> drag(double dy) async {
        await tester.dragFrom(const Offset(180, 400), Offset(0, dy));
        await tester.pumpAndSettle();
      }

      await drag(-140);
      expect(scroll.pixels, closeTo(extent, .01));
      expect(titles, findsOneWidget);
      expect(find.semantics.byLabel(title), findsOneWidget);
      expect(_opacity(tester, titles), 1);
      expect(tester.getCenter(titles).dy, closeTo(34 + 4 + 30, 1));
      expect(DefaultTextStyle.of(tester.element(titles)).style.fontSize, 20);
      if (!short) {
        final pinned = tester.getRect(titles);
        await drag(-160);
        expect(scroll.pixels, greaterThan(extent + 100));
        expect(_opacity(tester, titles), 1);
        expect(tester.getRect(titles), pinned);
        expect(find.bySemanticsLabel('Back').hitTestable(), findsOneWidget);
        scroll.jumpTo(extent);
        await tester.pump();
      }
      await drag(140);
      _expectExpanded(tester, title);
    });
  }

  testWidgets(
    'A collapsed tab survives detail navigation and rotation through a fixed toolbar',
    (tester) async {
      await launch(tester);
      final search = keyed('component-search');
      await tester.dragFrom(const Offset(180, 400), const Offset(0, -160));
      await tester.pumpAndSettle();
      final collapsed = tester.getRect(search);
      expect(collapsed.top, closeTo(64, 1));
      await tap(tester, keyed('group-actions'));
      _expectExpanded(tester, Category.actions.en);
      await tap(tester, find.bySemanticsLabel('Back'));
      expect(tester.getRect(search), collapsed);
      tester.view.physicalSize = const Size(780, 360);
      await tester.pumpAndSettle();
      final title = _titles('Components');
      expect(title, findsOneWidget);
      expect(_opacity(tester, title), 1);
      expect(tester.getCenter(title).dy, closeTo(28, 1));
      expect(tester.getTopLeft(search).dy, closeTo(56, 1));
      tester.view.physicalSize = const Size(360, 780);
      await tester.pumpAndSettle();
      expect(tester.getRect(search), collapsed);
      expect(_opacity(tester, title), 1);
    },
  );
}
