import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _destinations = [
  OneUiNavigationDestination(label: '홈', icon: OneUiIcons.home),
  OneUiNavigationDestination(label: '검색', icon: OneUiIcons.search),
];

Future<void> _show(WidgetTester tester, Widget nav) async {
  await tester.pumpWidget(OneUiApp(home: Center(child: nav)));
  await tester.pumpAndSettle();
}

void _check(WidgetTester tester, String label, double size, FontWeight weight) {
  final text = tester.widget<RichText>(
    find.descendant(of: find.text(label), matching: find.byType(RichText)),
  );
  expect(text.text.style!.fontSize, size, reason: label);
  expect(text.text.style!.fontWeight, weight, reason: label);
}

void main() {
  testWidgets(
    'A docked four-tab bar shares its pixel grid with the indicator',
    (tester) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(1080, 2340);
      addTearDown(tester.view.reset);
      for (final direction in TextDirection.values) {
        int? tapped;
        await _show(
          tester,
          Directionality(
            textDirection: direction,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: OneUiNavigationBar(
                style: OneUiNavigationBarStyle.appTabs,
                destinations: const [
                  ..._destinations,
                  OneUiNavigationDestination(label: '발견', icon: OneUiIcons.web),
                  OneUiNavigationDestination(
                    label: '피트니스',
                    icon: OneUiIcons.video,
                  ),
                ],
                selectedIndex: 3,
                onDestinationSelected: (value) => tapped = value,
                fabIcon: OneUiIcons.add,
                onFabPressed: () {},
              ),
            ),
          ),
        );
        final slots = find.descendant(
          of: find.byType(OneUiBlurSurface).first,
          matching: find.byType(OneUiTappable),
        );
        for (var i = 0; i < 4; i++) {
          final rect = tester.getRect(slots.at(i));
          final leadingEdge = direction == TextDirection.ltr
              ? rect.left
              : 360 - rect.right;
          expect(leadingEdge * 3, closeTo(96 + 182 * i, .001));
          expect(rect.width * 3, closeTo(i == 3 ? 159 : 158, .001));
          await tester.tap(slots.at(i));
          await tester.pumpAndSettle();
          expect(tapped, i);
        }
        final indicator = find.byKey(
          const ValueKey('one-ui-navigation-indicator'),
        );
        expect(
          tester.getCenter(indicator).dx,
          closeTo(tester.getCenter(slots.last).dx, .001),
        );
      }
    },
  );

  testWidgets('Galaxy tabs reserve a 5 dp gap for their docked action', (
    tester,
  ) async {
    await _show(
      tester,
      OneUiNavigationBar(
        style: OneUiNavigationBarStyle.appTabs,
        destinations: _destinations,
        selectedIndex: 0,
        onDestinationSelected: (_) {},
        fabIcon: OneUiIcons.add,
        onFabPressed: () {},
      ),
    );
    final bar = find.byType(OneUiBlurSurface);
    expect(bar, findsNWidgets(2));
    expect(
      tester.getTopLeft(bar.last).dx - tester.getTopRight(bar.first).dx,
      5,
    );
    expect(tester.getSize(bar.last), const Size.square(56));
  });

  testWidgets('Destination tooltip uses the SESL text view override', (
    tester,
  ) async {
    await _show(
      tester,
      OneUiNavigationBar(
        destinations: const [
          OneUiNavigationDestination(
            label: '홈',
            icon: OneUiIcons.home,
            tooltip: '홈으로 이동',
          ),
          OneUiNavigationDestination(label: '검색', icon: OneUiIcons.search),
        ],
        selectedIndex: 0,
        onDestinationSelected: (_) {},
      ),
    );
    await tester.longPress(find.byType(RawTooltip));
    await tester.pump(const Duration(milliseconds: 200));
    _check(tester, '홈으로 이동', 16, FontWeight.w400);
    await tester.pumpAndSettle();
  });

  for (final dark in [false, true]) {
    testWidgets('SESL tooltips respect reduced motion (dark=$dark)', (
      tester,
    ) async {
      await tester.pumpWidget(
        OneUiApp(
          themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 780),
              disableAnimations: true,
            ),
            child: Column(
              children: [
                OneUiIconButton(
                  icon: OneUiIcons.search,
                  tooltip: 'Find files',
                  onPressed: () {},
                ),
                OneUiNavigationBar(
                  destinations: const [
                    OneUiNavigationDestination(
                      label: 'Home',
                      icon: OneUiIcons.home,
                      tooltip: 'Go home',
                    ),
                    OneUiNavigationDestination(
                      label: 'Search',
                      icon: OneUiIcons.search,
                    ),
                  ],
                  selectedIndex: 0,
                  onDestinationSelected: (_) {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final tips = find.byType(RawTooltip);
      for (final tip in tester.widgetList<RawTooltip>(tips)) {
        expect(tip.animationStyle.duration, Duration.zero);
        expect(tip.animationStyle.reverseDuration, Duration.zero);
      }
      expect(tester.widget<RawTooltip>(tips.first).semanticsTooltip, isNull);
      expect(tester.widget<RawTooltip>(tips.last).semanticsTooltip, 'Go home');
      tester.state<RawTooltipState>(tips.last).ensureTooltipVisible();
      await tester.pump();
      final label = find.text('Go home');
      final text = tester.widget<Text>(label);
      expect(text.maxLines, 3);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(text.style!.color, Color(dark ? 0xFFFAFAFF : 0xFF252528));
      final popup = find
          .ancestor(of: label, matching: find.byType(DecoratedBox))
          .first;
      final paint =
          tester.widget<DecoratedBox>(popup).decoration as BoxDecoration;
      expect(paint.color, Color(dark ? 0xFF3A3A3D : 0xFFFCFCFF));
      expect(paint.borderRadius, BorderRadius.circular(22));
      expect(
        tester.getSize(popup) - tester.getSize(label),
        const Offset(56, 32),
      );
    });
  }

  testWidgets('Galaxy app tabs switch weight without moving the labels', (
    tester,
  ) async {
    var index = 0;
    await _show(
      tester,
      StatefulBuilder(
        builder: (context, setState) => OneUiNavigationBar(
          style: OneUiNavigationBarStyle.appTabs,
          destinations: _destinations,
          selectedIndex: index,
          onDestinationSelected: (i) => setState(() => index = i),
        ),
      ),
    );
    final label = find.text('검색');
    final y = tester.getCenter(label).dy;
    expect(tester.getSize(label).height, 16);
    expect(tester.getSize(find.byType(OneUiBlurSurface)).height, 56);
    _check(tester, '홈', 10, FontWeight.w600);
    _check(tester, '검색', 10, FontWeight.w400);
    await tester.tap(label);
    await tester.pumpAndSettle();
    _check(tester, '홈', 10, FontWeight.w400);
    _check(tester, '검색', 10, FontWeight.w600);
    expect(tester.getCenter(label).dy, y);
  });

  testWidgets('Floating and legacy icon captions retain separate weights', (
    tester,
  ) async {
    for (final style in [
      OneUiNavigationBarStyle.floating,
      OneUiNavigationBarStyle.legacy,
    ]) {
      await _show(
        tester,
        OneUiNavigationBar(
          style: style,
          destinations: _destinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
        ),
      );
      _check(
        tester,
        '홈',
        style == OneUiNavigationBarStyle.floating ? 10 : 12,
        style == OneUiNavigationBarStyle.floating
            ? FontWeight.w400
            : FontWeight.w700,
      );
      _check(
        tester,
        '검색',
        style == OneUiNavigationBarStyle.floating ? 10 : 12,
        FontWeight.w400,
      );
    }
  });

  testWidgets(
    'Text tabs, connected controls and slide labels use distinct weights',
    (tester) async {
      for (final design in OneUiTopNavDesign.values) {
        await _show(
          tester,
          OneUiTopNavBar(
            tabs: const ['전체', '미확인'],
            design: design,
            selectedIndex: 0,
            onSelected: (_) {},
          ),
        );
        _check(tester, '전체', 15, FontWeight.w600);
        _check(tester, '미확인', 15, FontWeight.w400);
      }
      await _show(
        tester,
        OneUiConnectedTab(
          tabs: const ['전체', '미확인'],
          selectedIndex: 1,
          onSelected: (_) {},
        ),
      );
      for (final text in ['전체', '미확인']) {
        _check(tester, text, 15, FontWeight.w500);
        expect(tester.getSize(find.text(text)).height, 20);
      }
      for (final style in OneUiSlideNavStyle.values) {
        await _show(
          tester,
          OneUiSlideNav(
            items: const [
              OneUiSlideNavItem(label: '전체'),
              OneUiSlideNavItem(label: '미확인'),
            ],
            style: style,
            selectedIndex: 1,
            onSelected: (_) {},
          ),
        );
        _check(tester, '전체', 18, FontWeight.w400);
        _check(tester, '미확인', 18, FontWeight.w400);
      }
    },
  );

  testWidgets('Drawer destinations are distinct from expanded rail labels', (
    tester,
  ) async {
    await _show(
      tester,
      OneUiNavigationDrawer(
        destinations: _destinations,
        selectedIndex: 0,
        onDestinationSelected: (_) {},
      ),
    );
    _check(tester, '홈', 17, FontWeight.w400);
    _check(tester, '검색', 17, FontWeight.w400);
    await _show(
      tester,
      OneUiNavigationRail(
        items: const [
          OneUiNavigationRailItem(icon: OneUiIcons.home, label: '홈'),
          OneUiNavigationRailItem(icon: OneUiIcons.search, label: '검색'),
        ],
        expanded: true,
        selectedIndex: 0,
        onItemSelected: (_) {},
      ),
    );
    _check(tester, '홈', 20, FontWeight.w400);
    _check(tester, '검색', 20, FontWeight.w400);
  });
}
