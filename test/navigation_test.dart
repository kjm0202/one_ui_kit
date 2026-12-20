import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _destinations = [
  OneUiNavigationDestination(
    icon: OneUiIcons.homeOutline,
    selectedIcon: OneUiIcons.home,
    label: 'Home',
  ),
  OneUiNavigationDestination(icon: OneUiIcons.search, label: 'Search'),
  OneUiNavigationDestination(icon: OneUiIcons.menu, label: 'Menu'),
  OneUiNavigationDestination(icon: OneUiIcons.add, label: 'Add'),
  OneUiNavigationDestination(icon: OneUiIcons.back, label: 'Back'),
];

Widget _host(
  Widget child, {
  TextDirection direction = TextDirection.ltr,
  bool reduceMotion = false,
  OneUiThemeMode mode = OneUiThemeMode.light,
}) => OneUiApp(
  themeMode: mode,
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: Directionality(
        textDirection: direction,
        child: OneUiScaffold(body: child),
      ),
    ),
  ),
);

Widget _center(Widget child) =>
    Center(child: SizedBox(width: 380, child: child));

Finder _icon(OneUiIconData data) =>
    find.byWidgetPredicate((w) => w is OneUiIcon && w.icon == data);

void main() {
  group('OneUiNavigationRail', () {
    const items = [
      OneUiNavigationRailItem(
        icon: OneUiIcons.homeOutline,
        selectedIcon: OneUiIcons.home,
        label: 'Home',
      ),
      OneUiNavigationRailItem(
        icon: OneUiIcons.search,
        label: 'Search',
        dividerBefore: true,
      ),
    ];

    for (final direction in TextDirection.values) {
      testWidgets(
        'a medium rail expands with a stationary icon column in ${direction.name}',
        (tester) async {
          const bodyKey = ValueKey('medium rail body');
          const destinations = [
            OneUiNavigationRailItem(icon: OneUiIcons.home, label: 'Home'),
            OneUiNavigationRailItem(icon: OneUiIcons.search, label: 'Search'),
          ];
          Widget rail(bool expanded) => _host(
            Center(
              child: SizedBox(
                width: 600,
                height: 420,
                child: OneUiNavigationRailLayout(
                  rail: OneUiNavigationRail(
                    items: destinations,
                    selectedIndex: 0,
                    onItemSelected: (_) {},
                    expanded: expanded,
                  ),
                  body: const SizedBox.expand(key: bodyKey),
                ),
              ),
            ),
            direction: direction,
          );
          final railFinder = find.byType(OneUiNavigationRail);
          final home = _icon(OneUiIcons.home);
          final search = _icon(OneUiIcons.search);
          await tester.pumpWidget(rail(false));
          final center = tester.getCenter(home);
          expect(tester.getSize(railFinder).width, 88);
          expect(tester.getSize(home), const Size(30, 30));
          expect(tester.getCenter(search).dy - center.dy, 66);
          await tester.pumpWidget(rail(true));
          await tester.pump(const Duration(milliseconds: 48));
          expect(tester.getSize(railFinder).width, closeTo(206, 1));
          expect(tester.getCenter(home), center);
          await tester.pumpAndSettle();
          expect(tester.getCenter(home), center);
          expect(tester.getSize(railFinder).width, 300);
          expect(tester.getSize(find.byKey(bodyKey)).width, 300);
          expect(find.text('Home').hitTestable(), findsOneWidget);
        },
      );
    }

    testWidgets('dividerBefore adds a separator between groups', (
      tester,
    ) async {
      Widget app(bool divider) => _host(
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OneUiNavigationRail(
            items: [
              items.first,
              OneUiNavigationRailItem(
                icon: OneUiIcons.search,
                label: 'Search',
                dividerBefore: divider,
              ),
            ],
            selectedIndex: 0,
            onItemSelected: (_) {},
            expanded: true,
          ),
        ),
      );
      await tester.pumpWidget(app(false));
      final plainGap =
          tester.getCenter(find.text('Search')).dy -
          tester.getCenter(find.text('Home')).dy;
      await tester.pumpWidget(app(true));
      await tester.pumpAndSettle();
      final groupedGap =
          tester.getCenter(find.text('Search')).dy -
          tester.getCenter(find.text('Home')).dy;
      expect(groupedGap, greaterThan(plainGap));
    });

    testWidgets('expansion, selection and style variants', (tester) async {
      for (final style in OneUiNavigationRailStyle.values) {
        for (final design in OneUiNavigationRailDesign.values) {
          var expanded = false;
          var selected = 0;
          await tester.pumpWidget(
            _host(
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: StatefulBuilder(
                  builder: (context, setState) => OneUiNavigationRail(
                    items: items,
                    selectedIndex: selected,
                    onItemSelected: (i) => setState(() => selected = i),
                    expanded: expanded,
                    onExpandedChanged: (v) => setState(() => expanded = v),
                    style: style,
                    design: design,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final rail = find.byType(OneUiNavigationRail);
          expect(tester.getSize(rail).width, 88);
          await tester.tap(_icon(OneUiIcons.menu));
          await tester.pumpAndSettle();
          expect(expanded, isTrue);
          expect(tester.getSize(rail).width, 361);
          expect(find.text('Search'), findsOneWidget);
          await tester.tap(find.text('Search'));
          await tester.pumpAndSettle();
          expect(selected, 1);
          expect(_icon(OneUiIcons.homeOutline), findsOneWidget);
          if (design == OneUiNavigationRailDesign.transparent) {
            expect(find.byType(OneUiBlurSurface), findsWidgets);
          }
          await tester.tap(_icon(OneUiIcons.menu));
          await tester.pumpAndSettle();
          expect(tester.getSize(rail).width, 88);
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets('transparent rail fades in its surface only during expansion', (
      tester,
    ) async {
      for (final mode in [OneUiThemeMode.light, OneUiThemeMode.dark]) {
        for (final blurEnabled in [true, false]) {
          final theme = mode == OneUiThemeMode.light
              ? OneUiThemeData.light(blurEnabled: blurEnabled)
              : OneUiThemeData.dark(blurEnabled: blurEnabled);
          var expanded = false;
          await tester.pumpWidget(
            _host(
              OneUiTheme(
                data: theme,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: StatefulBuilder(
                    builder: (context, setState) => OneUiNavigationRail(
                      items: items,
                      selectedIndex: 0,
                      onItemSelected: (_) {},
                      expanded: expanded,
                      onExpandedChanged: (value) =>
                          setState(() => expanded = value),
                      design: OneUiNavigationRailDesign.transparent,
                    ),
                  ),
                ),
              ),
              mode: mode,
            ),
          );
          await tester.pumpAndSettle();
          final rail = find.byType(OneUiNavigationRail);
          final backdrop = find.descendant(
            of: rail,
            matching: find.byType(OneUiBlurSurface),
          );
          final solid = find.descendant(
            of: rail,
            matching: find.byType(ColoredBox),
          );
          expect(backdrop, findsNothing);
          expect(tester.widget<ColoredBox>(solid).color.a, 0);
          await tester.tap(_icon(OneUiIcons.menu));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          if (blurEnabled) {
            final surface = tester.widget<OneUiBlurSurface>(backdrop);
            expect(surface.sigma, inExclusiveRange(0, OneUiBlur.sigma));
            expect(
              surface.color!.a,
              inExclusiveRange(0, theme.colorScheme.blurTint.a),
            );
          } else {
            expect(backdrop, findsNothing);
            expect(
              tester.widget<ColoredBox>(solid).color.a,
              inExclusiveRange(0, 1),
            );
          }
          await tester.pumpAndSettle();
          if (blurEnabled) {
            final surface = tester.widget<OneUiBlurSurface>(backdrop);
            expect(surface.sigma, OneUiBlur.sigma);
            expect(surface.color, theme.colorScheme.blurTint);
          } else {
            expect(tester.widget<ColoredBox>(solid).color.a, 1);
          }
          await tester.tap(_icon(OneUiIcons.menu));
          await tester.pumpAndSettle();
          expect(backdrop, findsNothing);
          expect(tester.widget<ColoredBox>(solid).color.a, 0);
        }
      }
    });

    testWidgets('portrait transparent overlays; solid and landscape push', (
      tester,
    ) async {
      const bodyKey = ValueKey('rail body');
      for (final direction in TextDirection.values) {
        for (final design in OneUiNavigationRailDesign.values) {
          for (final portrait in [true, false]) {
            var expanded = false;
            var dismissed = 0;
            await tester.pumpWidget(
              _host(
                StatefulBuilder(
                  builder: (context, setState) => OneUiNavigationRailLayout(
                    rail: OneUiNavigationRail(
                      items: items,
                      selectedIndex: 0,
                      onItemSelected: (_) {},
                      expanded: expanded,
                      onExpandedChanged: (v) => setState(() => expanded = v),
                      design: design,
                    ),
                    body: const ColoredBox(
                      key: bodyKey,
                      color: Color(0xFF667788),
                    ),
                    isPortrait: portrait,
                    onDismissOverlay: () => setState(() {
                      dismissed++;
                      expanded = false;
                    }),
                  ),
                ),
                direction: direction,
              ),
            );
            await tester.pumpAndSettle();
            final body = find.byKey(bodyKey);
            final initial = tester.getRect(body);
            await tester.tap(_icon(OneUiIcons.menu));
            await tester.pumpAndSettle();
            final overlay =
                portrait && design == OneUiNavigationRailDesign.transparent;
            final after = tester.getRect(body);
            if (overlay) {
              expect(after, initial);
              await tester.tapAt(
                Offset(
                  direction == TextDirection.ltr
                      ? after.right - 10
                      : after.left + 10,
                  after.center.dy,
                ),
              );
              await tester.pumpAndSettle();
              expect(dismissed, 1);
              expect(expanded, isFalse);
            } else {
              expect(initial.width - after.width, closeTo(273, 1));
              expect(dismissed, 0);
            }
            expect(tester.takeException(), isNull);
          }
        }
      }
    });
  });

  group('Tabs and slide navigation', () {
    const tabs = ['First', 'Second', 'Third'];

    for (final style in OneUiSlideNavStyle.values) {
      testWidgets('slide nav ${style.name} dimensions and corners', (
        tester,
      ) async {
        for (final mode in [OneUiThemeMode.light, OneUiThemeMode.dark]) {
          await tester.pumpWidget(
            _host(
              Center(
                child: SizedBox(
                  width: 353,
                  child: OneUiSlideNav(
                    style: style,
                    items: const [
                      OneUiSlideNavItem(label: 'Send', icon: OneUiIcons.home),
                      OneUiSlideNavItem(label: 'View', icon: OneUiIcons.search),
                    ],
                    selectedIndex: 0,
                    onSelected: (_) {},
                  ),
                ),
              ),
              mode: mode,
            ),
          );
          await tester.pumpAndSettle();
          final modern = style == OneUiSlideNavStyle.modern;
          final dark = mode == OneUiThemeMode.dark;
          final nav = find.byType(OneUiSlideNav);
          final slide = find.byKey(
            const ValueKey('one-ui-slide-nav-indicator'),
          );
          final track = find.descendant(
            of: nav,
            matching: find.byWidgetPredicate(
              (widget) => widget is Container && widget.child is Padding,
            ),
          );
          expect(track, findsOneWidget);
          final container = tester.widget<Container>(track);
          final trackStyle = container.decoration! as BoxDecoration;
          final fillStyle =
              tester.widget<AnimatedContainer>(slide).decoration!
                  as BoxDecoration;
          expect(tester.getSize(nav), Size(353, modern ? 52 : 60));
          expect(
            tester.getSize(slide),
            Size(modern ? 172.5 : 176.5, modern ? 44 : 60),
          );
          expect(
            tester.getTopLeft(slide) - tester.getTopLeft(nav),
            modern ? const Offset(4, 4) : Offset.zero,
          );
          expect(trackStyle.border, isNull);
          expect(container.foregroundDecoration, isNull);
          expect(
            trackStyle.borderRadius,
            BorderRadius.circular(modern ? 12 : 30),
          );
          expect(
            fillStyle.borderRadius,
            BorderRadius.circular(modern ? 8 : 30),
          );
          expect(
            trackStyle.color,
            dark
                ? (modern ? const Color(0xFF3A3A3D) : const Color(0xFF17171A))
                : const Color(0xFFFCFCFF),
          );
          expect(
            fillStyle.color,
            modern
                ? (dark ? const Color(0xFF252528) : const Color(0xFFE4E4E7))
                : const Color(0xFF387AFF),
          );
        }
      });
    }
    for (final segmented in [false, true]) {
      testWidgets(
        'retargeting an in-flight tab reveal (segmented=$segmented)',
        (tester) async {
          const labels = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H'];
          final selected = ValueNotifier(0);
          addTearDown(selected.dispose);
          await tester.pumpWidget(
            _host(
              Center(
                child: SizedBox(
                  width: 220,
                  child: ValueListenableBuilder<int>(
                    valueListenable: selected,
                    builder: (_, index, _) => segmented
                        ? OneUiSlideNav(
                            items: [
                              for (final label in labels)
                                OneUiSlideNavItem(label: label),
                            ],
                            selectedIndex: index,
                            onSelected: (i) => selected.value = i,
                          )
                        : OneUiTopNavBar(
                            tabs: labels,
                            selectedIndex: index,
                            onSelected: (i) => selected.value = i,
                          ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          selected.value = labels.length - 1;
          await tester.pump();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 16));
          final viewport = tester.getRect(find.byType(SingleChildScrollView));
          expect(viewport.contains(tester.getCenter(find.text('B'))), isTrue);
          selected.value = 1;
          await tester.pump();
          await tester.pumpAndSettle();
          expect(selected.value, 1);
          expect(find.text('B').hitTestable(), findsOneWidget);
        },
      );
    }
    testWidgets(
      'category tabs size the highlight to its label in both directions',
      (tester) async {
        for (final direction in TextDirection.values) {
          var selected = 0;
          final dark = direction == TextDirection.rtl;
          await tester.pumpWidget(
            _host(
              _center(
                StatefulBuilder(
                  builder: (context, setState) => OneUiTopNavBar(
                    design: OneUiTopNavDesign.category,
                    tabs: const ['All', 'Unread messages'],
                    selectedIndex: selected,
                    onSelected: (i) => setState(() => selected = i),
                  ),
                ),
              ),
              direction: direction,
              mode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
            ),
          );
          await tester.pumpAndSettle();
          final marker = find.byKey(const ValueKey('one-ui-top-nav-indicator'));
          final decoration =
              tester.widget<DecoratedBox>(marker).decoration as BoxDecoration;
          expect(decoration.borderRadius, BorderRadius.circular(20));
          expect(decoration.color, Color(dark ? 0xFF2D2D30 : 0xFFE4E4E7));
          final first = tester.getRect(marker);
          expect(first.height, 40);
          expect(first.width, greaterThanOrEqualTo(56));
          expect(first.center, tester.getCenter(find.text('All')));
          final style = DefaultTextStyle.of(tester.element(find.text('All')))
              .style;
          expect(style.fontSize, 15);
          expect(style.fontWeight, FontWeight.w600);
          await tester.tap(find.text('Unread messages'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          final middle = tester.getRect(marker);
          await tester.pumpAndSettle();
          final last = tester.getRect(marker);
          expect(middle.width, greaterThan(first.width));
          expect(middle.width, lessThan(last.width));
          expect(last.center, tester.getCenter(find.text('Unread messages')));
        }
      },
    );

    testWidgets('top navigation designs select in both modes', (tester) async {
      for (final design in OneUiTopNavDesign.values) {
        for (final scrollable in [true, false]) {
          var selected = 0;
          await tester.pumpWidget(
            _host(
              _center(
                StatefulBuilder(
                  builder: (context, setState) => OneUiTopNavBar(
                    tabs: tabs,
                    selectedIndex: selected,
                    onSelected: (i) => setState(() => selected = i),
                    design: design,
                    scrollable: scrollable,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Second'));
          await tester.pumpAndSettle();
          expect(selected, 1);
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets('top navigation pill matches the themed track', (tester) async {
      for (final mode in [OneUiThemeMode.light, OneUiThemeMode.dark]) {
        await tester.pumpWidget(
          _host(
            Center(
              child: OneUiTopNavBar(
                tabs: const ['A', 'B', 'C', 'D', 'E', 'F'],
                selectedIndex: 0,
                onSelected: (_) {},
              ),
            ),
            mode: mode,
          ),
        );
        await tester.pumpAndSettle();
        final nav = find.byType(OneUiTopNavBar);
        final track = find.descendant(
          of: nav,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).boxShadow != null,
          ),
        );
        final style =
            tester.widget<DecoratedBox>(track).decoration as BoxDecoration;
        final dark = mode == OneUiThemeMode.dark;
        expect(
          style.color,
          dark ? const Color(0xFF17171A) : const Color(0xFFFCFCFF),
        );
        expect(style.border, isNull);
        expect(tester.getSize(track), const Size(384, 46));
        final indicator = find.byKey(
          const ValueKey('one-ui-top-nav-indicator'),
        );
        expect(tester.getSize(indicator), const Size(64, 46));
      }
    });

    testWidgets('connected tab selection and optional icons', (tester) async {
      var selected = 0;
      for (final expanded in [true, false]) {
        await tester.pumpWidget(
          _host(
            _center(
              StatefulBuilder(
                builder: (context, setState) => OneUiConnectedTab(
                  tabs: tabs,
                  selectedIndex: selected,
                  onSelected: (i) => setState(() => selected = i),
                  icons: const [OneUiIcons.home, null, OneUiIcons.search],
                  expanded: expanded,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(_icon(OneUiIcons.home), findsOneWidget);
        expect(_icon(OneUiIcons.search), findsOneWidget);
        await tester.tap(find.text(expanded ? 'Third' : 'Second'));
        await tester.pumpAndSettle();
        expect(selected, expanded ? 2 : 1);
      }
    });

    testWidgets('top navigation supports centered icon-only and mixed tabs', (
      tester,
    ) async {
      for (final design in OneUiTopNavDesign.values) {
        for (final scrollable in [true, false]) {
          var selected = 0;
          await tester.pumpWidget(
            _host(
              _center(
                StatefulBuilder(
                  builder: (context, setState) => OneUiTopNavBar(
                    tabs: const ['', 'Search', 'Third'],
                    icons: const [OneUiIcons.home, OneUiIcons.search, null],
                    selectedIndex: selected,
                    onSelected: (i) => setState(() => selected = i),
                    design: design,
                    scrollable: scrollable,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final strip = find.byType(OneUiTopNavBar);
          final tabs = find.descendant(
            of: strip,
            matching: find.byType(OneUiTappable),
          );
          final home = _icon(OneUiIcons.home);
          expect(home, findsOneWidget);
          expect(_icon(OneUiIcons.search), findsOneWidget);
          expect(find.text(''), findsNothing);
          expect(
            tester.getCenter(home).dx,
            closeTo(tester.getCenter(tabs.first).dx, .1),
          );
          expect(
            tester.widget<OneUiTappable>(tabs.first).semanticsLabel,
            OneUiIcons.home.name,
          );
          await tester.tap(_icon(OneUiIcons.search));
          await tester.pumpAndSettle();
          expect(selected, 1);
          await tester.tap(home);
          await tester.pumpAndSettle();
          expect(selected, 0);
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets('slide nav modern and legacy select with icons', (
      tester,
    ) async {
      for (final style in OneUiSlideNavStyle.values) {
        var selected = 0;
        await tester.pumpWidget(
          _host(
            _center(
              StatefulBuilder(
                builder: (context, setState) => OneUiSlideNav(
                  items: const [
                    OneUiSlideNavItem(label: 'First', icon: OneUiIcons.home),
                    OneUiSlideNavItem(label: 'Second'),
                  ],
                  selectedIndex: selected,
                  onSelected: (i) => setState(() => selected = i),
                  style: style,
                ),
              ),
            ),
            mode: OneUiThemeMode.dark,
          ),
        );
        await tester.pumpAndSettle();
        expect(_icon(OneUiIcons.home), findsOneWidget);
        await tester.tap(find.text('Second'));
        await tester.pumpAndSettle();
        expect(selected, 1);
      }
    });

    testWidgets('carousel selection by tap and horizontal swipe', (
      tester,
    ) async {
      var selected = 1;
      await tester.pumpWidget(
        _host(
          _center(
            StatefulBuilder(
              builder: (context, setState) => OneUiCarouselNav(
                items: tabs,
                selectedIndex: selected,
                onSelected: (i) => setState(() => selected = i),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('First'));
      await tester.pumpAndSettle();
      expect(selected, 0);
      await tester.drag(find.byType(OneUiCarouselNav), const Offset(-220, 0));
      await tester.pumpAndSettle();
      expect(selected, greaterThan(0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('modern slide nav uses solid contrasting theme colors', (
      tester,
    ) async {
      for (final mode in [OneUiThemeMode.light, OneUiThemeMode.dark]) {
        await tester.pumpWidget(
          _host(
            _center(
              OneUiSlideNav(
                items: const [
                  OneUiSlideNavItem(label: 'A', icon: OneUiIcons.home),
                  OneUiSlideNavItem(label: 'B'),
                ],
                selectedIndex: 0,
                onSelected: (_) {},
              ),
            ),
            mode: mode,
          ),
        );
        await tester.pumpAndSettle();
        final nav = find.byType(OneUiSlideNav);
        final colors = OneUiTheme.of(tester.element(nav)).colorScheme;
        final dark = mode == OneUiThemeMode.dark;
        final trackColor = dark
            ? const Color(0xFF3A3A3D)
            : const Color(0xFFFCFCFF);
        final track = find.descendant(
          of: nav,
          matching: find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.decoration is BoxDecoration &&
                (w.decoration! as BoxDecoration).color == trackColor,
          ),
        );
        expect(track, findsOneWidget, reason: 'mode=$mode');
        expect(
          find.descendant(of: nav, matching: find.byType(BackdropFilter)),
          findsNothing,
        );
        final indicator = find.byKey(
          const ValueKey('one-ui-slide-nav-indicator'),
        );
        expect(
          (tester.widget<AnimatedContainer>(indicator).decoration!
                  as BoxDecoration)
              .color,
          dark ? const Color(0xFF252528) : colors.component,
        );
        expect(
          tester.widget<OneUiIcon>(_icon(OneUiIcons.home)).color,
          colors.primary,
        );
        expect(
          DefaultTextStyle.of(tester.element(find.text('A'))).style.color,
          colors.primary,
        );
      }
    });

    testWidgets('carousel has text-only emphasis and readable neighbors', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          _center(
            OneUiCarouselNav(
              items: const ['Portrait', 'Home', 'Video'],
              selectedIndex: 1,
              onSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final nav = find.byType(OneUiCarouselNav);
      final selected = tester.widget<Text>(find.text('Home')).style!;
      final neighbor = tester.widget<Text>(find.text('Portrait')).style!;
      expect(selected.fontSize, closeTo(23.4, .01));
      expect(selected.fontWeight, FontWeight.w700);
      expect(neighbor.fontSize, closeTo(13.7, .01));
      expect(neighbor.fontWeight, FontWeight.w400);
      expect(
        tester
            .renderObject<RenderParagraph>(find.text('Portrait'))
            .didExceedMaxLines,
        isFalse,
      );
      expect(
        find.descendant(
          of: nav,
          matching: find.byWidgetPredicate(
            (w) => w is Container && w.decoration is BoxDecoration,
          ),
        ),
        findsNothing,
      );
    });

    testWidgets('page indicator changes active dot and handles tap', (
      tester,
    ) async {
      var selected = 0;
      await tester.pumpWidget(
        _host(
          Center(
            child: StatefulBuilder(
              builder: (context, setState) => OneUiPageIndicator(
                count: 3,
                currentIndex: selected,
                onDotTapped: (i) => setState(() => selected = i),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final dots = find.descendant(
        of: find.byType(OneUiPageIndicator),
        matching: find.byWidgetPredicate(
          (w) => w is AnimatedContainer && w.constraints?.maxHeight == 6,
        ),
      );
      expect(dots, findsNWidgets(3));
      final colors = OneUiTheme.of(tester.element(dots.first)).colorScheme;
      Color? dotColor(int index) =>
          (tester.widget<AnimatedContainer>(dots.at(index)).decoration!
                  as BoxDecoration)
              .color;
      expect(tester.getSize(dots.at(0)), const Size(6, 6));
      expect(tester.getSize(dots.at(2)), const Size(6, 6));
      expect(dotColor(0), colors.onSurface);
      expect(dotColor(2), colors.onSurface.withValues(alpha: .6));
      await tester.tap(dots.at(2));
      await tester.pumpAndSettle();
      expect(selected, 2);
      expect(tester.getSize(dots.at(2)), const Size(6, 6));
      expect(dotColor(2), colors.onSurface);
      expect(dotColor(0), colors.onSurface.withValues(alpha: .6));
    });

    testWidgets('page indicator preserves custom dots and dark neutral color', (
      tester,
    ) async {
      for (final custom in [false, true]) {
        await tester.pumpWidget(
          _host(
            Center(
              child: OneUiPageIndicator(
                count: 2,
                currentIndex: 1,
                activeDotWidth: custom ? 18 : 6,
                activeColor: custom ? OneUiColors.primary : null,
              ),
            ),
            mode: OneUiThemeMode.dark,
          ),
        );
        await tester.pumpAndSettle();
        final dots = find.descendant(
          of: find.byType(OneUiPageIndicator),
          matching: find.byType(AnimatedContainer),
        );
        expect(tester.getSize(dots.first), const Size(6, 6));
        expect(tester.getSize(dots.last), Size(custom ? 18 : 6, 6));
        final decoration =
            tester.widget<AnimatedContainer>(dots.last).decoration!
                as BoxDecoration;
        expect(
          decoration.color,
          custom ? OneUiColors.primary : OneUiColors.darkSettingsTitle,
        );
      }
    });
  });

  group('OneUiNavigationBar', () {
    testWidgets('floating bar and dock use the 430dp cap and 4dp shadows', (
      tester,
    ) async {
      for (final mode in [OneUiThemeMode.light, OneUiThemeMode.dark]) {
        await tester.pumpWidget(
          _host(
            Center(
              child: SizedBox(
                width: 600,
                child: OneUiNavigationBar(
                  destinations: _destinations,
                  selectedIndex: 0,
                  onDestinationSelected: (_) {},
                  style: OneUiNavigationBarStyle.appTabs,
                  fabIcon: OneUiIcons.add,
                  onFabPressed: () {},
                ),
              ),
            ),
            mode: mode,
          ),
        );
        await tester.pumpAndSettle();
        final glass = find.byType(OneUiBlurSurface);
        expect(
          tester.getRect(glass.last).right - tester.getRect(glass.first).left,
          430,
        );
        expect(OneUiSpacing.floatingNavHeight, 56);
        for (final surface in tester.widgetList<OneUiBlurSurface>(glass)) {
          expect(
            surface.shadows,
            mode == OneUiThemeMode.dark
                ? const [
                    BoxShadow(color: Color(0x1A000000), blurRadius: 1),
                    BoxShadow(
                      color: Color(0x59000000),
                      blurRadius: 5,
                      offset: Offset(0, 1),
                    ),
                  ]
                : const [
                    BoxShadow(color: Color(0x0A000000), blurRadius: 1),
                    BoxShadow(
                      color: Color(0x1A000000),
                      blurRadius: 5,
                      offset: Offset(0, 1),
                    ),
                  ],
          );
        }
      }
    });

    testWidgets('modern bar uses 56dp height and separate dock hit targets', (
      tester,
    ) async {
      var fabCalls = 0;
      final selections = <int>[];
      Widget bar(int count, double width, {bool docked = false}) => _host(
        Center(
          child: SizedBox(
            width: width,
            child: OneUiNavigationBar(
              destinations: _destinations.take(count).toList(),
              selectedIndex: 1,
              onDestinationSelected: selections.add,
              fabIcon: docked ? OneUiIcons.add : null,
              onFabPressed: docked ? () => fabCalls++ : null,
            ),
          ),
        ),
      );
      final glass = find.byType(OneUiBlurSurface);
      final selection = find.byKey(
        const ValueKey('one-ui-navigation-indicator'),
      );
      final hitTargets = find.byType(OneUiTappable);
      await tester.pumpWidget(bar(5, 412));
      expect(tester.getSize(glass), const Size(360, 56));
      expect(tester.getSize(selection), const Size(84, 48));
      expect(tester.getSize(hitTargets.at(1)), const Size(68, 48));
      expect(tester.getCenter(selection), tester.getCenter(hitTargets.at(1)));
      expect(
        tester
            .widget<BackdropFilter>(find.byType(BackdropFilter))
            .backdropGroupKey,
        isNull,
      );
      await tester.pumpWidget(bar(4, 412, docked: true));
      final filters = tester
          .widgetList<BackdropFilter>(find.byType(BackdropFilter))
          .toList();
      expect(filters, hasLength(2));
      expect(filters.first.backdropGroupKey, isNotNull);
      expect(
        filters.last.backdropGroupKey,
        same(filters.first.backdropGroupKey),
      );
      expect(tester.getSize(glass.first), const Size(304, 56));
      expect(tester.getSize(glass.last), const Size(54, 54));
      await tester.pumpWidget(bar(4, 208, docked: true));
      final lastDestination = hitTargets.at(3);
      expect(
        tester.getRect(glass.first).right,
        lessThan(tester.getRect(glass.last).left),
      );
      expect(tester.getCenter(selection), tester.getCenter(hitTargets.at(1)));
      await tester.tap(hitTargets.last);
      await tester.tap(lastDestination);
      expect(fabCalls, 1);
      expect(selections, [3]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('separate bars and custom actions keep independent backdrops', (
      tester,
    ) async {
      Widget bar({Widget? custom}) => OneUiNavigationBar(
        destinations: _destinations.take(3).toList(),
        selectedIndex: 0,
        onDestinationSelected: (_) {},
        fabIcon: custom == null ? OneUiIcons.add : null,
        onFabPressed: custom == null ? () {} : null,
        floatingActionButton: custom,
      );
      await tester.pumpWidget(
        _host(
          Column(
            children: [
              bar(),
              bar(),
              bar(
                custom: const OneUiBlurSurface(
                  width: 44,
                  height: 44,
                  child: SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
      );
      final keys = tester
          .widgetList<BackdropFilter>(find.byType(BackdropFilter))
          .map((filter) => filter.backdropGroupKey)
          .toList();
      expect(keys, hasLength(6));
      expect(keys[0], isNotNull);
      expect(keys[1], same(keys[0]));
      expect(keys[2], isNot(same(keys[0])));
      expect(keys[2], isNotNull);
      expect(keys[3], same(keys[2]));
      expect(keys.sublist(4), [null, null]);
    });

    testWidgets('custom icon, badge and destination semantics', (tester) async {
      final semantics = tester.ensureSemantics();
      const custom = ValueKey('custom destination icon');
      const selectedCustom = ValueKey('selected custom icon');
      await tester.pumpWidget(
        _host(
          _center(
            OneUiNavigationBar(
              destinations: const [
                OneUiNavigationDestination(
                  iconWidget: SizedBox(key: custom, width: 24, height: 24),
                  selectedIconWidget: SizedBox(
                    key: selectedCustom,
                    width: 24,
                    height: 24,
                  ),
                  label: 'Inbox',
                  semanticsLabel: 'Open inbox',
                  badge: OneUiBadge(count: 3),
                  tooltip: 'Messages',
                ),
                OneUiNavigationDestination(
                  icon: OneUiIcons.search,
                  label: 'Search',
                ),
              ],
              selectedIndex: 0,
              onDestinationSelected: (_) {},
              showLabels: false,
            ),
          ),
        ),
      );
      expect(find.byKey(selectedCustom), findsOneWidget);
      expect(find.byKey(custom), findsNothing);
      expect(find.byType(OneUiBadge), findsOneWidget);
      expect(find.byType(RawTooltip), findsOneWidget);
      final destination = tester.widget<OneUiTappable>(
        find.byType(OneUiTappable).first,
      );
      expect(destination.semanticsLabel, 'Open inbox');
      expect(destination.semanticsSelected, isTrue);
      semantics.dispose();
    });
    testWidgets('2 to 5 destinations and floating heights', (tester) async {
      for (var count = 2; count <= 5; count++) {
        for (final compact in [false, true]) {
          await tester.pumpWidget(
            _host(
              _center(
                OneUiNavigationBar(
                  destinations: _destinations.take(count).toList(),
                  selectedIndex: count - 1,
                  onDestinationSelected: (_) {},
                  compact: compact,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(OneUiBlurSurface), findsOneWidget);
          expect(tester.getSize(find.byType(OneUiBlurSurface)).height, 56);
          expect(find.byType(OneUiTappable), findsNWidgets(count));
          final selected = find.byKey(
            const ValueKey('one-ui-navigation-indicator'),
          );
          if (compact) {
            expect(tester.getSize(selected), const Size(50, 48));
            expect(
              tester
                  .widget<OneUiBlurSurface>(find.byType(OneUiBlurSurface))
                  .padding,
              const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            );
          }
          for (final destination in _destinations.take(count)) {
            expect(
              find.text(destination.label),
              compact ? findsNothing : findsOneWidget,
            );
          }
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets('selected label is neutral and mini permits explicit labels', (
      tester,
    ) async {
      for (final mode in [OneUiThemeMode.light, OneUiThemeMode.dark]) {
        await tester.pumpWidget(
          _host(
            _center(
              OneUiNavigationBar(
                destinations: _destinations.take(2).toList(),
                selectedIndex: 0,
                onDestinationSelected: (_) {},
                compact: true,
                showLabels: true,
              ),
            ),
            mode: mode,
          ),
        );
        await tester.pumpAndSettle();
        final label = tester.widget<Text>(find.text('Home'));
        final colors = OneUiTheme.of(tester.element(find.text('Home')))
            .colorScheme;
        expect(label.style!.color, colors.onSurface);
        expect(label.style!.fontWeight, FontWeight.w700);
        expect(
          tester.widget<Text>(find.text('Search')).style!.color,
          colors.navSelected,
        );
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('controlled selection slides in both directions', (
      tester,
    ) async {
      for (final direction in TextDirection.values) {
        var selected = 0;
        await tester.pumpWidget(
          _host(
            _center(
              StatefulBuilder(
                builder: (context, setState) => OneUiNavigationBar(
                  destinations: _destinations.take(3).toList(),
                  selectedIndex: selected,
                  onDestinationSelected: (i) => setState(() => selected = i),
                ),
              ),
            ),
            direction: direction,
          ),
        );
        await tester.pumpAndSettle();
        final indicator = find.byKey(
          const ValueKey('one-ui-navigation-indicator'),
        );
        final start = tester.getCenter(indicator).dx;
        await tester.tap(find.text('Menu'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final middle = tester.getCenter(indicator).dx;
        await tester.pumpAndSettle();
        final end = tester.getCenter(indicator).dx;
        expect(selected, 2);
        expect(
          middle,
          inExclusiveRange(
            start < end ? start : end,
            start < end ? end : start,
          ),
        );
        expect(end > start, direction == TextDirection.ltr);
        expect(_icon(OneUiIcons.homeOutline), findsOneWidget);
      }
    });

    testWidgets('legacy, labels hidden, docked FAB, dark theme', (
      tester,
    ) async {
      var calls = 0;
      await tester.pumpWidget(
        _host(
          _center(
            OneUiNavigationBar(
              destinations: _destinations.take(2).toList(),
              selectedIndex: 0,
              onDestinationSelected: (_) {},
              style: OneUiNavigationBarStyle.legacy,
              showLabels: false,
            ),
          ),
        ),
      );
      expect(find.byType(OneUiBlurSurface), findsNothing);
      expect(find.text('Home'), findsNothing);
      expect(_icon(OneUiIcons.home), findsOneWidget);
      await tester.pumpWidget(
        _host(
          _center(
            OneUiNavigationBar(
              destinations: _destinations.take(2).toList(),
              selectedIndex: 1,
              onDestinationSelected: (_) {},
              fabIcon: OneUiIcons.add,
              onFabPressed: () => calls++,
              fabSemanticLabel: 'Create',
            ),
          ),
          mode: OneUiThemeMode.dark,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(OneUiBlurSurface), findsNWidgets(2));
      await tester.tap(_icon(OneUiIcons.add));
      expect(calls, 1);
      expect(
        OneUiTheme.of(tester.element(find.byType(OneUiNavigationBar)))
            .colorScheme
            .brightness,
        Brightness.dark,
      );
    });

    testWidgets('reduced motion immediately moves selection', (tester) async {
      Widget app(int index) => _host(
        _center(
          OneUiNavigationBar(
            destinations: _destinations.take(2).toList(),
            selectedIndex: index,
            onDestinationSelected: (_) {},
          ),
        ),
        reduceMotion: true,
      );
      await tester.pumpWidget(app(0));
      final indicator = find.byKey(
        const ValueKey('one-ui-navigation-indicator'),
      );
      final before = tester.getCenter(indicator).dx;
      await tester.pumpWidget(app(1));
      expect(tester.getCenter(indicator).dx, greaterThan(before));
      expect(
        tester.getCenter(indicator).dx,
        tester.getCenter(find.byType(OneUiTappable).last).dx,
      );
    });
  });

  group('OneUiTopAppBar', () {
    const leading = OneUiIcon(OneUiIcons.back);
    const actions = [OneUiIcon(OneUiIcons.search), OneUiIcon(OneUiIcons.menu)];

    testWidgets('reducing motion settles the toolbar and keeps action focus', (
      tester,
    ) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      Widget bar({bool scrolled = false, bool reduced = false}) => _host(
        Align(
          alignment: Alignment.topCenter,
          child: OneUiTopAppBar(
            title: 'Settings',
            isScrolled: scrolled,
            actions: [
              Focus(
                focusNode: focus,
                child: const OneUiIcon(OneUiIcons.search),
              ),
            ],
          ),
        ),
        reduceMotion: reduced,
      );

      await tester.pumpWidget(bar());
      focus.requestFocus();
      await tester.pump();
      expect(focus.hasPrimaryFocus, isTrue);
      await tester.pumpWidget(bar(scrolled: true));
      await tester.pump(const Duration(milliseconds: 32));
      final glass = find.byType(OneUiBlurSurface);
      expect(
        tester.widget<OneUiBlurSurface>(glass).sigma,
        inExclusiveRange(0, 12),
      );
      await tester.pumpWidget(bar(scrolled: true, reduced: true));
      expect(
        tester.widget<OneUiBlurSurface>(glass).sigma,
        OneUiBlur.subtleSigma,
      );
      expect(focus.hasPrimaryFocus, isTrue);
    });

    testWidgets('scrolled leading glass and visible title have a 10px gap', (
      tester,
    ) async {
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          _host(
            const Align(
              alignment: Alignment.topCenter,
              child: OneUiTopAppBar(
                title: 'Title',
                leading: leading,
                scrollProgress: 1,
                hideTitleWhenScrolled: false,
              ),
            ),
            direction: direction,
          ),
        );
        await tester.pumpAndSettle();
        final glass = tester.getRect(find.byType(OneUiBlurSurface));
        final title = tester.getRect(find.text('Title'));
        expect(
          direction == TextDirection.ltr
              ? title.left - glass.right
              : glass.left - title.right,
          closeTo(10, .1),
        );
      }
    });
    testWidgets(
      'modern encapsulation, shared action pill, title fade and legacy',
      (tester) async {
        Widget app({
          double? progress,
          bool scrolled = false,
          OneUiTopAppBarStyle style = OneUiTopAppBarStyle.modern,
        }) => _host(
          Align(
            alignment: Alignment.topCenter,
            child: OneUiTopAppBar(
              title: 'Connections',
              subtitle: 'Network',
              leading: leading,
              actions: actions,
              scrollProgress: progress,
              isScrolled: scrolled,
              style: style,
            ),
          ),
        );
        await tester.pumpWidget(app(progress: 0, scrolled: true));
        expect(find.byType(OneUiBlurSurface), findsNothing);
        expect(find.text('Connections'), findsOneWidget);
        await tester.pumpWidget(app(scrolled: true));
        await tester.pumpAndSettle();
        expect(find.byType(OneUiBlurSurface), findsNWidgets(2));
        final filters = tester
            .widgetList<BackdropFilter>(find.byType(BackdropFilter))
            .toList();
        expect(filters, hasLength(2));
        expect(filters.first.backdropGroupKey, isNotNull);
        expect(
          filters.last.backdropGroupKey,
          same(filters.first.backdropGroupKey),
        );
        final search = tester.getCenter(_icon(OneUiIcons.search));
        final menu = tester.getCenter(_icon(OneUiIcons.menu));
        final back = tester.getCenter(_icon(OneUiIcons.back));
        final pills = List.generate(
          2,
          (i) => tester.getRect(find.byType(OneUiBlurSurface).at(i)),
        );
        expect(
          pills.where((r) => r.contains(search) && r.contains(menu)),
          hasLength(1),
        );
        expect(
          pills.where((r) => r.contains(back) && !r.contains(search)),
          hasLength(1),
        );
        // A hidden title may be removed or retained at zero opacity.
        final title = find.text('Connections');
        if (title.evaluate().isNotEmpty) {
          final opacity = find.ancestor(
            of: title,
            matching: find.byType(Opacity),
          );
          expect(
            opacity.evaluate().map((e) => (e.widget as Opacity).opacity),
            contains(0.0),
          );
        }
        await tester.pumpWidget(
          app(scrolled: true, style: OneUiTopAppBarStyle.legacy),
        );
        await tester.pumpAndSettle();
        expect(find.byType(OneUiBlurSurface), findsNothing);
        expect(find.text('Connections'), findsOneWidget);
      },
    );

    testWidgets('scroll controller tracks scrolling and resets at top', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _host(
          Column(
            children: [
              OneUiTopAppBar(
                title: 'Title',
                leading: leading,
                actions: actions,
                scrollController: controller,
              ),
              Expanded(
                child: ListView.builder(
                  controller: controller,
                  itemExtent: 60,
                  itemCount: 50,
                  itemBuilder: (_, i) => Text('Row $i'),
                ),
              ),
            ],
          ),
        ),
      );
      expect(find.byType(OneUiBlurSurface), findsNothing);
      controller.jumpTo(80);
      await tester.pumpAndSettle();
      expect(find.byType(OneUiBlurSurface), findsNWidgets(2));
      controller.jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.byType(OneUiBlurSurface), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('automatic back button pops a pushed route', (tester) async {
      late BuildContext pageContext;
      await tester.pumpWidget(
        OneUiApp(
          home: Builder(
            builder: (context) {
              pageContext = context;
              return const OneUiScaffold(body: OneUiTopAppBar(title: 'Root'));
            },
          ),
        ),
      );
      expect(_icon(OneUiIcons.back), findsNothing);
      Navigator.of(pageContext).push(
        OneUiPageRoute<void>(
          builder: (_) =>
              const OneUiScaffold(body: OneUiTopAppBar(title: 'Next')),
        ),
      );
      await tester.pumpAndSettle();
      expect(_icon(OneUiIcons.back), findsOneWidget);
      await tester.tap(_icon(OneUiIcons.back));
      await tester.pumpAndSettle();
      expect(find.text('Root'), findsOneWidget);
      expect(find.text('Next'), findsNothing);
    });
  });

  testWidgets('sliver enlarged header collapses and remains pinned', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _host(
        CustomScrollView(
          controller: controller,
          slivers: [
            const OneUiSliverAppBar(
              title: 'Settings',
              subtitle: 'Device',
              headerIcon: OneUiIcon(OneUiIcons.home),
              leading: OneUiIcon(OneUiIcons.back),
              actions: [OneUiIcon(OneUiIcons.search)],
            ),
            SliverList.builder(
              itemCount: 50,
              itemBuilder: (_, i) =>
                  SizedBox(height: 60, child: Text('Item $i')),
            ),
          ],
        ),
      ),
    );
    expect(find.byType(OneUiEnlargedHeader), findsOneWidget);
    expect(find.byType(OneUiBlurSurface), findsNothing);
    controller.jumpTo(350);
    await tester.pumpAndSettle();
    expect(find.byType(OneUiBlurSurface), findsNWidgets(2));
    final back = tester.getCenter(_icon(OneUiIcons.back));
    expect(
      back.dy,
      closeTo(tester.getTopLeft(find.byType(CustomScrollView)).dy + 28, 1),
    );
    final sliver = find.byType(SliverPersistentHeader);
    final delegate = tester.widget<SliverPersistentHeader>(sliver).delegate;
    expect(delegate.minExtent, 56);
    expect(tester.widget<SliverPersistentHeader>(sliver).pinned, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('sliver stretches on a leading-edge pull and returns', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: const [
            OneUiSliverAppBar(
              title: 'Stretch',
              leading: OneUiIcon(OneUiIcons.back),
            ),
            SliverToBoxAdapter(
              child: SizedBox(height: 1000, child: Text('Content')),
            ),
          ],
        ),
      ),
    );
    final content = find.text('Content');
    final before = tester.getTopLeft(content).dy;
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(CustomScrollView)),
    );
    await gesture.moveBy(const Offset(0, 180));
    await tester.pump();
    expect(tester.getTopLeft(content).dy, greaterThan(before));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(content).dy, closeTo(before, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('titles hand off without overlap and the toolbar keeps state', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    const actionKey = ValueKey('pinned action');
    Widget app(double expandedHeight) => _host(
      CustomScrollView(
        controller: controller,
        slivers: [
          OneUiSliverAppBar(
            title: 'Settings',
            expandedHeight: expandedHeight,
            collapsedHeight: 60,
            actions: [
              OneUiTappable(
                key: actionKey,
                onTap: () {},
                child: const OneUiIcon(OneUiIcons.search),
              ),
            ],
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 2000)),
        ],
      ),
    );
    await tester.pumpWidget(app(240));
    final action = find.byKey(actionKey);
    final state = tester.state(action);
    final titles = find.text('Settings');
    double opacity(Finder title) => tester
        .widget<Opacity>(
          find.ancestor(of: title, matching: find.byType(Opacity)).first,
        )
        .opacity;
    for (final (offset, large, compact) in [
      (72.0, 0.5, 0.0),
      (90.0, 0.0, 0.0),
      (108.0, 0.0, 0.5),
    ]) {
      controller.jumpTo(offset);
      await tester.pump();
      expect(opacity(titles.first), closeTo(large, 0.001));
      expect(opacity(titles.last), closeTo(compact, 0.001));
    }
    for (final offset in [180.0, 204.0, 179.0, 0.0]) {
      controller.jumpTo(offset);
      await tester.pump();
      expect(tester.state(action), same(state));
    }
    await tester.pumpWidget(app(60));
    expect(tester.state(action), same(state));
    await tester.pumpWidget(app(240));
    expect(tester.state(action), same(state));
  });

  group('OneUiHeaderScrollPhysics', () {
    Widget list(
      ScrollController controller, {
      double extent = 180,
      double contentHeight = 2000,
    }) {
      return _host(
        CustomScrollView(
          controller: controller,
          physics: OneUiHeaderScrollPhysics(collapseExtent: extent),
          slivers: [
            OneUiSliverAppBar(
              title: 'Settings',
              expandedHeight: 60 + extent,
              collapsedHeight: 60,
            ),
            SliverToBoxAdapter(child: SizedBox(height: contentHeight)),
          ],
        ),
      );
    }

    testWidgets(
      'slow S25 drags settle on either side of the midpoint in both directions',
      (tester) async {
        const extent = 568 / 3;
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(list(controller, extent: extent));
        final view = find.byType(CustomScrollView);
        for (final (pixels, milliseconds) in [
          (130, 625),
          (260, 1050),
          (352, 1150),
        ]) {
          for (final startExpanded in [true, false]) {
            controller.jumpTo(startExpanded ? 0 : extent);
            await tester.pump();
            await tester.timedDrag(
              view,
              Offset(0, pixels / 3 * (startExpanded ? -1 : 1)),
              Duration(milliseconds: milliseconds),
            );
            await tester.pumpAndSettle();
            final endsExpanded = pixels == 352 ? !startExpanded : startExpanded;
            expect(
              controller.offset,
              closeTo(endsExpanded ? 0 : extent, .01),
              reason:
                  '$pixels px from ${startExpanded ? 'expanded' : 'collapsed'}',
            );
          }
        }
      },
    );

    testWidgets(
      'a small reversal before release keeps the nearer header endpoint',
      (tester) async {
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(list(controller));
        final center = tester.getCenter(find.byType(CustomScrollView));
        for (final startExpanded in [true, false]) {
          controller.jumpTo(startExpanded ? 0 : 180);
          await tester.pump();
          final drag = await tester.startGesture(center);
          final sign = startExpanded ? -1.0 : 1.0;
          await drag.moveBy(Offset(0, 140 * sign));
          await tester.pump(const Duration(milliseconds: 160));
          await drag.moveBy(Offset(0, -6 * sign));
          await tester.pump(const Duration(milliseconds: 160));
          await drag.up();
          await tester.pumpAndSettle();
          expect(controller.offset, startExpanded ? 180 : 0);
        }
      },
    );

    testWidgets('fling from inside the header carries into the list', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(list(controller));
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -70),
        1600,
      );
      await tester.pumpAndSettle();
      expect(controller.offset, greaterThan(180));
    });

    testWidgets(
      'a fling from the rows stops at the toolbar until dragged past it',
      (tester) async {
        final controller = ScrollController(initialScrollOffset: 300);
        addTearDown(controller.dispose);
        await tester.pumpWidget(list(controller));
        // From 120dp below the collapsed toolbar a 70dp drag leaves the
        // title collapsed on the S25, even if its momentum would open it.
        for (final velocity in [400.0, 700.0, 900.0]) {
          controller.jumpTo(300);
          await tester.pump();
          await tester.fling(
            find.byType(CustomScrollView),
            const Offset(0, 70),
            velocity,
          );
          await tester.pumpAndSettle();
          expect(controller.offset, 180);
        }
        controller.jumpTo(300);
        await tester.fling(
          find.byType(CustomScrollView),
          const Offset(0, 240),
          900,
        );
        await tester.pumpAndSettle();
        expect(controller.offset, 0);
      },
    );

    testWidgets('a flick from the collapsed position respects its direction', (
      tester,
    ) async {
      final controller = OneUiHeaderScrollController(initialScrollOffset: 180);
      addTearDown(controller.dispose);
      await tester.pumpWidget(list(controller));
      final center = tester.getCenter(find.byType(CustomScrollView));
      void flick(double delta, double velocity) {
        final drag = controller.position.drag(
          DragStartDetails(globalPosition: center),
          () {},
        );
        drag.update(
          DragUpdateDetails(
            globalPosition: center + Offset(0, delta),
            delta: Offset(0, delta),
            primaryDelta: delta,
          ),
        );
        drag.end(
          DragEndDetails(
            velocity: Velocity(pixelsPerSecond: Offset(0, velocity)),
            primaryVelocity: velocity,
          ),
        );
      }

      flick(160, 430);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // A free fling would have reached the upper boundary already.
      expect(controller.offset, closeTo(5, 1));
      await tester.pumpAndSettle();
      expect(controller.offset, 0);
      // A fast pull with only a few milliseconds left should keep moving
      // at the finger's speed instead of restarting the header animation.
      controller.jumpTo(180);
      flick(174, 430);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 34));
      expect(controller.offset, 0);
      await tester.pumpAndSettle();
      // An equally short but slower release still settles gradually.
      controller.jumpTo(180);
      flick(174, 240);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 34));
      expect(controller.offset, inExclusiveRange(0, 6));
      await tester.pumpAndSettle();
      expect(controller.offset, 0);
      controller.jumpTo(180);
      flick(-4, -430);
      await tester.pumpAndSettle();
      expect(controller.offset, greaterThan(250));
    });

    testWidgets('wheel ticks and jumps keep their exact offsets', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(list(controller));
      final center = tester.getCenter(find.byType(CustomScrollView));
      for (final delta in [24.0, 20.0, -12.0]) {
        final previous = controller.offset;
        await tester.sendEventToBinding(
          PointerScrollEvent(position: center, scrollDelta: Offset(0, delta)),
        );
        await tester.pumpAndSettle();
        expect(controller.offset, previous + delta);
      }
      controller.jumpTo(70);
      await tester.pumpAndSettle();
      expect(controller.offset, 70);
    });

    testWidgets('a stationary hold pauses and resumes header settling', (
      tester,
    ) async {
      final controller = OneUiHeaderScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(list(controller));
      final center = tester.getCenter(find.byType(CustomScrollView));
      for (final distance in [72.0, 138.0]) {
        controller.jumpTo(0);
        final drag = await tester.startGesture(center);
        await drag.moveBy(Offset(0, -distance));
        await tester.pump(const Duration(milliseconds: 180));
        await drag.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 32));
        final held = controller.offset;
        expect(held, inExclusiveRange(0, 180));
        final hand = await tester.startGesture(center);
        await tester.pump(const Duration(milliseconds: 120));
        expect(controller.offset, held);
        await hand.up();
        await tester.pumpAndSettle();
        expect(controller.offset, distance < 90 ? 0 : 180);
      }
    });

    testWidgets('a parent tap can win without stranding a settling header', (
      tester,
    ) async {
      final controller = OneUiHeaderScrollController();
      addTearDown(controller.dispose);
      var taps = 0;
      await tester.pumpWidget(
        GestureDetector(onTap: () => taps++, child: list(controller)),
      );
      final center = tester.getCenter(find.byType(CustomScrollView));
      final drag = await tester.startGesture(center);
      await drag.moveBy(const Offset(0, -25));
      await tester.pump(const Duration(milliseconds: 16));
      await drag.moveBy(const Offset(0, -138));
      await tester.pump(const Duration(milliseconds: 180));
      await drag.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      final held = controller.offset;
      expect(held, inExclusiveRange(90, 180));

      final tap = await tester.startGesture(center);
      await tester.pump(const Duration(milliseconds: 140));
      expect(controller.offset, held);
      await tap.up();
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(controller.offset, closeTo(180, .001));
    });

    testWidgets(
      'an animated scroll and a passive tap preserve the requested offset',
      (tester) async {
        final controller = OneUiHeaderScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(list(controller));
        final move = controller.animateTo(
          108,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
        await tester.pumpAndSettle();
        await move;
        expect(controller.offset, closeTo(108, .01));
        await tester.tapAt(tester.getCenter(find.byType(CustomScrollView)));
        await tester.pumpAndSettle();
        expect(controller.offset, closeTo(108, .01));
      },
    );

    testWidgets('a slow release settles consistently across frame intervals', (
      tester,
    ) async {
      final controller = OneUiHeaderScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(list(controller));
      final center = tester.getCenter(find.byType(CustomScrollView));
      for (final hz in [60, 90, 120]) {
        final frame = Duration(microseconds: (1000000 / hz).round());
        for (final start in [0.0, 180.0]) {
          controller.jumpTo(start);
          final target = 180 - start;
          final sign = (target - start).sign;
          final hand = await tester.startGesture(center);
          await hand.moveBy(Offset(0, -sign * 136));
          await tester.pump(const Duration(milliseconds: 160));
          await hand.up();
          await tester.pump();
          var last = controller.offset;
          expect(last, inExclusiveRange(0, 180));
          // Include a missed vsync while the spring is still moving.
          for (
            var i = 0;
            i < hz && controller.position.isScrollingNotifier.value;
            i++
          ) {
            await tester.pump(i == 3 ? frame * 3 : frame);
            expect(
              (controller.offset - last) * sign,
              greaterThanOrEqualTo(-.01),
            );
            last = controller.offset;
          }
          expect(last, closeTo(target, .01), reason: '$hz Hz from $start');
          expect(controller.position.isScrollingNotifier.value, isFalse);
        }
      }
    });

    testWidgets('a reverse drag interrupts a settling header', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(list(controller));
      final center = tester.getCenter(find.byType(CustomScrollView));
      final upward = await tester.startGesture(center);
      await upward.moveBy(const Offset(0, -128));
      await tester.pump(const Duration(milliseconds: 160));
      await upward.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      expect(controller.offset, inExclusiveRange(0, 180));
      final downward = await tester.startGesture(center);
      final held = controller.offset;
      await tester.pump(const Duration(milliseconds: 100));
      expect(controller.offset, held);
      await downward.moveBy(const Offset(0, 94));
      await tester.pump(const Duration(milliseconds: 160));
      expect(controller.offset, lessThan(held));
      await downward.up();
      await tester.pumpAndSettle();
      expect(controller.offset, 0);
    });

    testWidgets(
      'settling respects the available scroll extent and a resized header',
      (tester) async {
        final controller = ScrollController();
        addTearDown(controller.dispose);
        // A row slightly taller than the space below the expanded toolbar.
        await tester.pumpWidget(list(controller, contentHeight: 420));
        final end = controller.position.maxScrollExtent;
        expect(end, inExclusiveRange(0, 180));
        // This list has no tappable child. Android still consumes 8 dp of
        // movement before the content follows the finger. Moving 36 dp
        // leaves 28 dp of travel, just short of the 30 dp midpoint.
        await tester.timedDrag(
          find.byType(CustomScrollView),
          const Offset(0, -36),
          const Duration(milliseconds: 450),
        );
        await tester.pumpAndSettle();
        expect(controller.offset, 0);
        await tester.timedDrag(
          find.byType(CustomScrollView),
          const Offset(0, -44),
          const Duration(milliseconds: 550),
        );
        await tester.pumpAndSettle();
        expect(controller.offset, end);
        await tester.pumpWidget(list(controller, extent: 90));
        controller.jumpTo(12);
        await tester.timedDrag(
          find.byType(CustomScrollView),
          const Offset(0, -44),
          const Duration(milliseconds: 550),
        );
        await tester.pumpAndSettle();
        expect(controller.offset, 90);
      },
    );
  });
}
