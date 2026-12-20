import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _indicator = ValueKey('one-ui-top-nav-indicator');

void main() {
  for (final direction in TextDirection.values) {
    testWidgets('rail reverses after a window rotation in ${direction.name}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(560, 800);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      const bodyKey = ValueKey('body');
      final semantics = tester.ensureSemantics();
      Widget host(bool expanded) => OneUiApp(
        home: Directionality(
          textDirection: direction,
          child: OneUiNavigationRailLayout(
            rail: OneUiNavigationRail(
              items: const [
                OneUiNavigationRailItem(icon: OneUiIcons.home, label: 'Home'),
              ],
              selectedIndex: 0,
              onItemSelected: (_) {},
              onExpandedChanged: (_) {},
              design: OneUiNavigationRailDesign.transparent,
              expanded: expanded,
            ),
            body: Semantics(
              key: bodyKey,
              label: 'Page content',
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
      final rail = find.byType(OneUiNavigationRail);
      bool canReadBody() => tester.semantics
          .simulatedAccessibilityTraversal()
          .any((node) => node.label == 'Page content');
      await tester.pumpWidget(host(false));
      expect(tester.getSize(rail).width, 88);
      expect(find.bySemanticsLabel('Expand navigation'), findsOneWidget);
      expect(find.bySemanticsLabel('Home'), findsOneWidget);
      await tester.pumpWidget(host(true));
      await tester.pump(const Duration(milliseconds: 16));
      final width = tester.getSize(rail).width;
      expect(width, inExclusiveRange(88, 130));
      expect(canReadBody(), isFalse);

      tester.view.physicalSize = const Size(800, 560);
      await tester.pump();
      expect(tester.getSize(rail).width, closeTo(width, .01));
      final body = tester.getRect(find.byKey(bodyKey));
      expect(
        direction == TextDirection.ltr ? body.left : 800 - body.right,
        closeTo(width, .01),
      );
      expect(canReadBody(), isTrue);

      await tester.pumpWidget(host(false));
      expect(tester.getSize(rail).width, closeTo(width, .01));
      await tester.pump(const Duration(milliseconds: 32));
      expect(tester.getSize(rail).width, 88);
      expect(find.bySemanticsLabel('Expand navigation'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets(
      'linked tab reveal tracks fractional pages in ${direction.name}',
      (tester) async {
        final pages = PageController();
        addTearDown(pages.dispose);
        const labels = [
          'One',
          'Second destination',
          'Three',
          'Fourth destination',
          'Five',
        ];
        await tester.pumpWidget(
          OneUiApp(
            home: Directionality(
              textDirection: direction,
              child: Center(
                child: SizedBox(
                  width: 180,
                  child: Column(
                    children: [
                      OneUiTopNavBar(
                        tabs: labels,
                        pageController: pages,
                        selectedIndex: 0,
                        onSelected: (_) {},
                      ),
                      Expanded(
                        child: PageView(
                          controller: pages,
                          children: [
                            for (final label in labels) Text('Page $label'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final viewport = tester.getRect(find.byType(OneUiTopNavBar));
        for (final page in [0.5, 1.3, 2.5, 3.25, 2.75, 1.15]) {
          pages.position.jumpTo(page * pages.position.viewportDimension);
          await tester.pump();
          await tester.pump();
          final selected = tester.getRect(find.byKey(_indicator));
          expect(selected.left, greaterThanOrEqualTo(viewport.left - .01));
          expect(selected.right, lessThanOrEqualTo(viewport.right + .01));
          expect(pages.page, closeTo(page, .01));
        }
      },
    );
  }

  testWidgets('connected tabs retain focused selection and outline', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    const name = 'A much longer tab name';
    Widget host(int index, TextDirection direction) => OneUiApp(
      home: Directionality(
        textDirection: direction,
        child: Center(
          child: SizedBox(
            width: 260,
            child: OneUiConnectedTab(
              tabs: const ['Short', name, 'Other'],
              selectedIndex: index,
              onSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    final nav = find.byType(OneUiConnectedTab);
    final label = find.text(name);
    final indicator = find.byKey(_indicator);
    await tester.pumpWidget(host(1, TextDirection.ltr));
    final focus = Focus.of(tester.element(label));
    focus.requestFocus();
    await tester.pump();
    expect(focus.hasPrimaryFocus, isTrue);
    final group = find.descendant(
      of: nav,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).border is Border,
      ),
    );
    final border =
        (tester.widget<DecoratedBox>(group).decoration as BoxDecoration).border!
            as Border;
    expect(border.top.width, 2);
    expect(border.isUniform, isTrue);
    expect(find.bySemanticsLabel(name), findsOneWidget);
    expect(tester.getSize(nav).height, 35);
    expect(tester.getSize(indicator).height, 31);
    await tester.pumpWidget(host(2, TextDirection.ltr));
    await tester.pump(const Duration(milliseconds: 48));
    final before = tester.getCenter(indicator).dx;
    await tester.pumpWidget(host(1, TextDirection.rtl));
    final axis = tester.getCenter(nav).dx;
    expect(tester.getCenter(indicator).dx, closeTo(2 * axis - before, .01));
    await tester.pumpAndSettle();
    expect(tester.getCenter(indicator).dx, closeTo(axis, .01));
    expect(focus.hasPrimaryFocus, isTrue);
    semantics.dispose();
  });
}
