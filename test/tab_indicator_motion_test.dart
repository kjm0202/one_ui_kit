import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

enum _Bar { bottom, top, slide }

const _labels = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H'];

Widget _host(
  _Bar bar,
  int index, {
  double width = 420,
  bool reduced = false,
  bool overflow = false,
  TextDirection direction = TextDirection.ltr,
}) {
  final labels = _labels.take(overflow ? 8 : 3).toList();
  final nav = switch (bar) {
    _Bar.bottom => OneUiNavigationBar(
      destinations: [
        for (final label in labels)
          OneUiNavigationDestination(icon: OneUiIcons.home, label: label),
      ],
      selectedIndex: index,
      onDestinationSelected: (_) {},
    ),
    _Bar.top => OneUiTopNavBar(
      tabs: labels,
      scrollable: overflow,
      design: OneUiTopNavDesign.underline,
      selectedIndex: index,
      onSelected: (_) {},
    ),
    _Bar.slide => OneUiSlideNav(
      items: [for (final label in labels) OneUiSlideNavItem(label: label)],
      selectedIndex: index,
      onSelected: (_) {},
    ),
  };
  return OneUiApp(
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: Directionality(
          textDirection: direction,
          child: Center(
            child: SizedBox(width: width, child: nav),
          ),
        ),
      ),
    ),
  );
}

Finder _indicator(_Bar bar) => find.byKey(
  ValueKey(switch (bar) {
    _Bar.bottom => 'one-ui-navigation-indicator',
    _Bar.top => 'one-ui-top-nav-indicator',
    _Bar.slide => 'one-ui-slide-nav-indicator',
  }),
);

double _progress(WidgetTester tester, _Bar bar) {
  final tabs = find.byType(OneUiTappable);
  final origin = tester.getCenter(tabs.first).dx;
  final end = tester.getCenter(tabs.last).dx;
  return (tester.getCenter(_indicator(bar)).dx - origin) / (end - origin);
}

void main() {
  for (final direction in TextDirection.values) {
    testWidgets(
      'icon-only app tabs use SESL press and release in ${direction.name}',
      (tester) async {
        Widget appTabs(int selected, {bool reduced = false}) => OneUiApp(
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
              child: Directionality(
                textDirection: direction,
                child: Center(
                  child: OneUiNavigationBar(
                    style: OneUiNavigationBarStyle.appTabs,
                    showLabels: false,
                    selectedIndex: selected,
                    onDestinationSelected: (_) {},
                    destinations: [
                      for (var index = 0; index < 3; index++)
                        OneUiNavigationDestination(
                          label: '${_labels[index]} tab',
                          iconWidget: OneUiIcon(
                            OneUiIcons.home,
                            key: ValueKey('clock-glyph-$index'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        final pill = find.descendant(
          of: _indicator(_Bar.bottom),
          matching: find.byType(DecoratedBox),
        );
        final targets = find.byType(OneUiTappable);
        final first = find.byKey(const ValueKey('clock-glyph-0'));
        final last = find.byKey(const ValueKey('clock-glyph-2'));

        await tester.pumpWidget(appTabs(0));
        final previousElement = tester.element(first);
        final restingPill = tester.getRect(pill).size;
        final restingGlyph = tester.getRect(last).size;
        final stableHitSize = tester.getSize(targets.last);
        await tester.pumpWidget(appTabs(2));
        expect(tester.element(first), same(previousElement));
        expect(tester.getCenter(pill), tester.getCenter(targets.last));
        final glyphCenter = tester.getCenter(last);

        // SESL standard curve sampled during 250ms press and 350ms release.
        const sizes = [
          (0, 1.0, 1.0, .102),
          (30, .99195, .99257, .1314),
          (100, .97807, .97976, .2),
          (250, .974, .976, .2),
          (350, .99294, .99349, .12860),
          (450, .99832, .99845, .10834),
          (600, 1.0, 1.0, .102),
        ];
        var previousTime = 0;
        for (final (time, pillScale, glyphScale, alpha) in sizes) {
          await tester.pump(Duration(milliseconds: time - previousTime));
          final pillRect = tester.getRect(pill);
          final glyphRect = tester.getRect(last);
          final fill =
              tester.widget<DecoratedBox>(pill).decoration as BoxDecoration;
          expect(fill.color!.a, closeTo(alpha, .001), reason: '$time ms alpha');
          expect(pillRect.width / restingPill.width, closeTo(pillScale, .002));
          expect(
            glyphRect.width / restingGlyph.width,
            closeTo(glyphScale, .002),
          );
          expect(
            pillRect.center.dx,
            closeTo(tester.getCenter(targets.last).dx, .001),
          );
          expect(glyphRect.center.dx, closeTo(glyphCenter.dx, .001));
          expect(glyphRect.center.dy, closeTo(glyphCenter.dy, .001));
          expect(tester.getSize(targets.last), stableHitSize);
          expect(tester.getRect(first).size, restingGlyph);
          previousTime = time;
        }

        await tester.pumpWidget(appTabs(0));
        await tester.pump(const Duration(milliseconds: 66));
        expect(tester.getRect(first).width, lessThan(restingGlyph.width));
        await tester.pumpWidget(appTabs(0, reduced: true));
        expect(tester.getRect(first).size, restingGlyph);
        expect(tester.getRect(pill).size, restingPill);
      },
    );
  }

  for (final bar in _Bar.values) {
    testWidgets(
      '${bar.name} samples the Samsung standard curve across uneven frame intervals',
      (tester) async {
        // Fractions independently evaluated from Samsung's path interpolator
        // control points: 300ms for top/bottom; slide nav retains 250ms.
        final samples = bar == _Bar.slide
            ? const <(int, double)>[
                (0, 0),
                (16, .11185),
                (48, .55673),
                (80, .77019),
                (144, .93700),
                (208, .99209),
                (250, 1),
              ]
            : const <(int, double)>[
                (0, 0),
                (16, .08621),
                (48, .46322),
                (80, .70179),
                (144, .89436),
                (208, .97053),
                (250, .99222),
                (300, 1),
              ];
        await tester.pumpWidget(_host(bar, 0));
        await tester.pumpWidget(_host(bar, 2));
        var previous = 0;
        for (final (time, fraction) in samples) {
          await tester.pump(Duration(milliseconds: time - previous));
          expect(
            _progress(tester, bar),
            closeTo(fraction, .008),
            reason: '$time ms',
          );
          previous = time;
        }
      },
    );
  }

  testWidgets(
    'carousel settles on its selected item and keeps keyboard focus when motion is disabled',
    (tester) async {
      Widget carousel(int index, {bool reduced = false}) => OneUiApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: Center(
              child: SizedBox(
                width: 340,
                child: OneUiCarouselNav(
                  items: _labels,
                  selectedIndex: index,
                  onSelected: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpWidget(carousel(0));
      final focus = Focus.of(tester.element(find.text('B')));
      focus.requestFocus();
      await tester.pump();
      expect(focus.hasPrimaryFocus, isTrue);
      await tester.pumpWidget(carousel(2));
      await tester.pump(const Duration(milliseconds: 40));
      await tester.pumpWidget(carousel(2, reduced: true));
      expect(
        tester.getCenter(find.text('C')).dx,
        closeTo(tester.getCenter(find.byType(OneUiCarouselNav)).dx, .01),
      );
      expect(Focus.of(tester.element(find.text('B'))).hasPrimaryFocus, isTrue);
    },
  );

  for (final direction in TextDirection.values) {
    testWidgets(
      'carousel can be grabbed during a long selection in ${direction.name}',
      (tester) async {
        final selections = <int>[];
        Widget carousel(int index) => OneUiApp(
          home: Directionality(
            textDirection: direction,
            child: Center(
              child: SizedBox(
                width: 340,
                child: OneUiCarouselNav(
                  items: _labels,
                  selectedIndex: index,
                  onSelected: selections.add,
                ),
              ),
            ),
          ),
        );
        await tester.pumpWidget(carousel(0));
        await tester.pumpWidget(carousel(3));
        await tester.pump(const Duration(milliseconds: 24));
        final nav = find.byType(OneUiCarouselNav);
        final label = find.descendant(
          of: nav,
          matching: find.byKey(const ValueKey(1)),
        );
        final sign = direction == TextDirection.ltr ? 1.0 : -1.0;
        final before = tester.getCenter(label).dx;
        final gesture = await tester.startGesture(tester.getCenter(nav));
        await gesture.moveBy(Offset(24 * sign, 0));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));
        expect(tester.getCenter(label).dx, closeTo(before, .01));
        await gesture.moveBy(Offset(30 * sign, 0));
        await tester.pump();
        expect(tester.getCenter(label).dx, closeTo(before + 30 * sign, .01));
        await gesture.up();
        expect(selections, [0]);
      },
    );
  }

  testWidgets(
    'a page-linked tab and its page settle together when motion is disabled',
    (tester) async {
      final controller = PageController();
      addTearDown(controller.dispose);
      const labels = ['One', 'Two', 'Three'];
      Widget linked(int index, {bool reduced = false}) => OneUiApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: Column(
              children: [
                OneUiTopNavBar(
                  tabs: labels,
                  scrollable: false,
                  pageController: controller,
                  selectedIndex: index,
                  onSelected: (_) {},
                ),
                Expanded(
                  child: OneUiTabView(
                    controller: controller,
                    selectedIndex: index,
                    onSelected: (_) {},
                    children: [
                      for (final label in labels)
                        Center(child: Text('Page $label')),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpWidget(linked(0));
      await tester.pumpAndSettle();
      await tester.pumpWidget(linked(2));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(controller.page, inExclusiveRange(0, 2));
      await tester.pumpWidget(linked(2, reduced: true));
      await tester.pump();
      expect(controller.page, 2);
      expect(_progress(tester, _Bar.top), closeTo(1, .001));
      expect(find.text('Page Three').hitTestable(), findsOneWidget);
    },
  );

  for (final bar in _Bar.values) {
    testWidgets(
      '${bar.name} finishes a moving selection when motion is disabled',
      (tester) async {
        await tester.pumpWidget(_host(bar, 0));
        await tester.pumpWidget(_host(bar, 2));
        await tester.pump(const Duration(milliseconds: 50));
        expect(_progress(tester, bar), inExclusiveRange(0, 1));
        await tester.pumpWidget(_host(bar, 2, reduced: true));
        expect(_progress(tester, bar), closeTo(1, .001));
      },
    );
  }

  for (final bar in [_Bar.top, _Bar.slide]) {
    testWidgets(
      '${bar.name} keeps an in-flight selection when the resized strip starts scrolling',
      (tester) async {
        await tester.pumpWidget(_host(bar, 0, width: 760, overflow: true));
        await tester.pumpWidget(_host(bar, 2, width: 760, overflow: true));
        await tester.pump(const Duration(milliseconds: 50));
        final progress = _progress(tester, bar);
        expect(progress, inExclusiveRange(0, 2 / 7));
        expect(find.byType(SingleChildScrollView), findsNothing);
        await tester.pumpWidget(_host(bar, 2, width: 340, overflow: true));
        expect(find.byType(SingleChildScrollView), findsOneWidget);
        expect(_progress(tester, bar), closeTo(progress, .001));
        await tester.pumpAndSettle();
        expect(_progress(tester, bar), closeTo(2 / 7, .001));
      },
    );

    testWidgets(
      '${bar.name} keeps fractional progress through resize, RTL and retarget',
      (tester) async {
        await tester.pumpWidget(_host(bar, 0));
        await tester.pumpWidget(_host(bar, 2));
        await tester.pump(const Duration(milliseconds: 50));
        final progress = _progress(tester, bar);
        expect(progress, inExclusiveRange(0, 1));
        await tester.pumpWidget(
          _host(bar, 2, width: 318, direction: TextDirection.rtl),
        );
        expect(_progress(tester, bar), closeTo(progress, .001));
        await tester.pumpWidget(
          _host(bar, 1, width: 318, direction: TextDirection.rtl),
        );
        expect(_progress(tester, bar), closeTo(progress, .001));
        await tester.pumpAndSettle();
        expect(_progress(tester, bar), closeTo(.5, .001));
      },
    );

    testWidgets(
      '${bar.name} finishes an offscreen reveal when motion is disabled',
      (tester) async {
        Widget strip(int index, {bool reduced = false}) =>
            _host(bar, index, width: 220, overflow: true, reduced: reduced);
        await tester.pumpWidget(strip(0));
        await tester.pumpAndSettle();
        await tester.pumpWidget(strip(7));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        final viewport = tester.getRect(find.byType(SingleChildScrollView));
        final selected = find.text('H');
        expect(viewport.contains(tester.getCenter(selected)), isFalse);
        await tester.pumpWidget(strip(7, reduced: true));
        await tester.pump();
        expect(selected.hitTestable(), findsOneWidget);
        expect(
          tester.getCenter(_indicator(bar)).dx,
          closeTo(tester.getCenter(selected).dx, .01),
        );
      },
    );
  }

  testWidgets('a selected top tab is revealed when label widths trade places', (
    tester,
  ) async {
    const long = 'A much longer localized destination';
    Widget bar(List<String> tabs) => OneUiApp(
      home: Center(
        child: SizedBox(
          width: 180,
          child: OneUiTopNavBar(
            tabs: tabs,
            selectedIndex: 1,
            onSelected: (_) {},
          ),
        ),
      ),
    );
    final selection = find.text('B');
    final scrollView = find.byType(SingleChildScrollView);
    await tester.pumpWidget(bar(const ['A', 'B', long]));
    await tester.pumpAndSettle();
    expect(selection.hitTestable(), findsOneWidget);
    final position = tester.state<ScrollableState>(find.byType(Scrollable));
    final extent = position.position.maxScrollExtent;
    await tester.pumpWidget(bar(const [long, 'B', 'A']));
    await tester.pumpAndSettle();
    expect(position.position.maxScrollExtent, extent);
    expect(selection.hitTestable(), findsOneWidget);
    expect(
      tester.getRect(scrollView).contains(tester.getCenter(selection)),
      isTrue,
    );
  });

  for (final direction in TextDirection.values) {
    testWidgets(
      'large text in a narrow slide nav can be scrolled and activated in ${direction.name}',
      (tester) async {
        const label = 'An especially long translated label';
        final selections = <int>[];
        await tester.pumpWidget(
          OneUiApp(
            home: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(2)),
                child: Directionality(
                  textDirection: direction,
                  child: Center(
                    child: SizedBox(
                      width: 144,
                      child: OneUiSlideNav(
                        items: const [
                          OneUiSlideNavItem(label: 'One'),
                          OneUiSlideNavItem(
                            label: label,
                            icon: OneUiIcons.settings,
                          ),
                          OneUiSlideNavItem(label: 'End'),
                        ],
                        selectedIndex: 1,
                        onSelected: selections.add,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final viewport = find.byType(SingleChildScrollView);
        final indicator = _indicator(_Bar.slide);
        final initial = tester.getRect(indicator);
        final visible = tester.getRect(viewport);
        expect(initial.left, greaterThanOrEqualTo(visible.left));
        expect(initial.right, lessThanOrEqualTo(visible.right));
        expect(find.text(label).hitTestable(), findsOneWidget);

        final sign = direction == TextDirection.ltr ? -1.0 : 1.0;
        final drag = await tester.startGesture(visible.center);
        await drag.moveBy(Offset(24 * sign, 0));
        await drag.moveBy(Offset(52 * sign, 0));
        await tester.pump();
        expect(
          tester.getRect(indicator).left,
          closeTo(initial.left + 52 * sign, .01),
        );
        expect(selections, isEmpty);
        await drag.moveBy(Offset(52 * sign, 0));
        await drag.up();
        await tester.pumpAndSettle();
        expect(find.text('End').hitTestable(), findsOneWidget);
        await tester.tap(find.text('End'));
        expect(selections, [2]);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
