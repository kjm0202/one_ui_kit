import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

enum _Bar { top, connected, slide, carousel, bottom, rail }

Widget _host(
  _Bar bar,
  List<String> labels,
  ValueChanged<int> select, {
  TextDirection direction = TextDirection.ltr,
  int selected = 1,
  List<OneUiIconData>? icons,
}) {
  const icon = OneUiIcons.home;
  return OneUiApp(
    home: Directionality(
      textDirection: direction,
      child: Center(
        child: switch (bar) {
          _Bar.top => OneUiTopNavBar(
            tabs: labels,
            icons: icons,
            selectedIndex: selected,
            onSelected: select,
          ),
          _Bar.connected => OneUiConnectedTab(
            tabs: labels,
            icons: icons,
            selectedIndex: selected,
            onSelected: select,
          ),
          _Bar.slide => OneUiSlideNav(
            items: [
              for (final (i, label) in labels.indexed)
                OneUiSlideNavItem(label: label, icon: icons?[i]),
            ],
            selectedIndex: selected,
            onSelected: select,
          ),
          _Bar.carousel => OneUiCarouselNav(
            items: labels,
            selectedIndex: selected,
            onSelected: select,
          ),
          _Bar.bottom => OneUiNavigationBar(
            destinations: [
              for (final (i, label) in labels.indexed)
                OneUiNavigationDestination(
                  icon: icons?[i] ?? icon,
                  selectedIcon: OneUiIcons.settings,
                  label: label,
                  badge: i == selected
                      ? const SizedBox.square(dimension: 5)
                      : null,
                ),
            ],
            selectedIndex: selected,
            onDestinationSelected: select,
          ),
          _Bar.rail => OneUiNavigationRail(
            expanded: true,
            items: [
              for (final (i, label) in labels.indexed)
                OneUiNavigationRailItem(
                  icon: icons?[i] ?? icon,
                  selectedIcon: OneUiIcons.settings,
                  label: label,
                ),
            ],
            selectedIndex: selected,
            onItemSelected: select,
          ),
        },
      ),
    ),
  );
}

void main() {
  for (final bar in _Bar.values) {
    testWidgets('${bar.name} keeps held and focused items through reordering', (
      tester,
    ) async {
      for (final direction in TextDirection.values) {
        final calls = <String>[];
        Future<void> show(List<String> labels, {int selected = 1}) async {
          await tester.pumpWidget(
            _host(
              bar,
              labels,
              (i) => calls.add(labels[i]),
              direction: direction,
              selected: selected,
            ),
          );
        }

        await show(['A', 'B', 'C']);
        await tester.pumpAndSettle();
        final b = find.text('B');
        final press = await tester.startGesture(tester.getCenter(b));
        await tester.pump(const Duration(milliseconds: 120));
        await show(['A', 'C', 'B']);
        await press.up();
        await tester.pumpAndSettle();
        expect(calls, ['B']);
        final focus = Focus.of(tester.element(b));
        focus.requestFocus();
        await tester.pump();
        await show(['X', 'A', 'C', 'B'], selected: 3);
        await tester.pumpAndSettle();
        expect(focus.hasPrimaryFocus, isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        expect(calls, ['B', 'B']);

        // Replacing the destination altogether must cancel the pending tap.
        final replacement = await tester.startGesture(tester.getCenter(b));
        await show(['X', 'A', 'C', 'New'], selected: 3);
        await replacement.up();
        await tester.pumpAndSettle();
        expect(calls, ['B', 'B']);
      }
    });

    if (bar == _Bar.carousel) continue;
    testWidgets('${bar.name} distinguishes repeated labels by default icon', (
      tester,
    ) async {
      final calls = <int>[];
      const a = OneUiIcons.home, b = OneUiIcons.search;
      Widget show(List<OneUiIconData> icons, int selected) => _host(
        bar,
        ['Same', 'Same', 'Same'],
        calls.add,
        icons: icons,
        selected: selected,
      );
      await tester.pumpWidget(show([a, b, a], 0));
      await tester.pumpAndSettle();
      final focus = Focus.of(tester.element(find.text('Same').at(1)));
      focus.requestFocus();
      await tester.pump();
      await tester.pumpWidget(show([b, a, a], 0));
      await tester.pumpAndSettle();
      await tester.pumpWidget(show([b, a, a], 2));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(calls, [0]);
    });
  }
}
