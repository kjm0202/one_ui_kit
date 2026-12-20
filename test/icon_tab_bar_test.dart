import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

final _items = [
  for (var i = 0; i < 6; i++)
    OneUiNavigationDestination(
      label: 'Category $i',
      icon: OneUiIcons.call,
      selectedIcon: OneUiIcons.arrowLeft,
    ),
];

Finder _tab(int index) => find.byWidgetPredicate(
  (widget) =>
      widget is OneUiTappable && widget.semanticsLabel == 'Category $index',
);

Finder _icon(int index) =>
    find.descendant(of: _tab(index), matching: find.byType(OneUiIcon));

Color? _fill(WidgetTester tester, Finder parent) {
  final box = find
      .descendant(of: parent, matching: find.byType(DecoratedBox))
      .first;
  return (tester.widget<DecoratedBox>(box).decoration as ShapeDecoration).color;
}

Widget _host({
  double width = 360,
  int initial = 0,
  bool rtl = false,
  bool highContrast = false,
  bool dark = false,
  bool reduced = false,
  List<OneUiNavigationDestination>? items,
  ValueChanged<int>? onTap,
}) {
  var selected = initial;
  return OneUiApp(
    themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
    theme: OneUiThemeData.light(blurEnabled: true),
    darkTheme: OneUiThemeData.dark(blurEnabled: true),
    home: MediaQuery(
      data: MediaQueryData(
        highContrast: highContrast,
        disableAnimations: reduced,
      ),
      child: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: StatefulBuilder(
                builder: (context, setState) => OneUiIconTabBar(
                  destinations: items ?? _items,
                  selectedIndex: selected,
                  onDestinationSelected: (index) {
                    onTap?.call(index);
                    setState(() => selected = index);
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'Health moves its indicator in 300ms and pulses over 600ms, reduced=$reduced',
      (tester) async {
        await tester.pumpWidget(_host(reduced: reduced));
        await tester.pumpAndSettle();
        final target = _tab(1);
        final before = tester.getRect(target);
        double scale(int slot) {
          final glyph = _icon(slot);
          return (tester.getTopRight(glyph) - tester.getTopLeft(glyph)).dx / 28;
        }

        await tester.tap(target);
        await tester.pump();
        expect(scale(1), closeTo(1, .0001));
        final indicator = find.byKey(
          const ValueKey('one-ui-icon-tab-indicator'),
        );
        final start = tester.getCenter(_tab(0)).dx;
        final end = tester.getCenter(_tab(1)).dx;
        expect(
          tester.getCenter(indicator).dx,
          closeTo(reduced ? end : start, .001),
        );
        await tester.pump(const Duration(milliseconds: 250));
        expect(scale(1), closeTo(reduced ? 1 : .967, .0001));
        expect(
          tester.getCenter(indicator).dx,
          closeTo(reduced ? end : start + (end - start) * .99222, .2),
        );
        expect(scale(0), closeTo(1, .0001));
        expect(tester.getRect(target), before);
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.getCenter(indicator).dx, closeTo(end, .001));
        expect(scale(1), greaterThanOrEqualTo(.967));
        await tester.tapAt(before.topRight - const Offset(1, -1));
        await tester.tap(_tab(2));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(scale(1), closeTo(1, .0001));
        expect(scale(2), closeTo(reduced ? 1 : .967, .0001));
        await tester.pump(const Duration(milliseconds: 350));
        expect(scale(2), closeTo(1, .0001));
      },
    );
  }

  for (final rtl in [false, true]) {
    testWidgets('six equal tabs fill a 360 dp layout, rtl=$rtl', (
      tester,
    ) async {
      final taps = <int>[];
      await tester.pumpWidget(_host(rtl: rtl, onTap: taps.add));
      await tester.pumpAndSettle();
      final bar = find.byType(OneUiIconTabBar);
      expect(tester.getRect(bar), const Rect.fromLTWH(12, 0, 336, 44));
      for (var i = 0; i < 6; i++) {
        final slot = rtl ? 5 - i : i;
        final bounds = Rect.fromLTWH(12 + 56.0 * slot, 0, 56, 44);
        expect(tester.getRect(_tab(i)), bounds);
        final icon = _icon(i);
        expect(tester.getSize(icon), const Size.square(28));
        expect(tester.getCenter(icon), bounds.center);
      }
      await tester.tapAt(tester.getTopLeft(_tab(2)) + const Offset(1, 1));
      await tester.pumpAndSettle();
      expect(taps, [2]);
      expect(tester.widget<OneUiIcon>(_icon(2)).icon, OneUiIcons.arrowLeft);
      expect(tester.widget<OneUiIcon>(_icon(0)).icon, OneUiIcons.call);
      expect(
        tester.getSemantics(_tab(2)),
        isSemantics(
          label: 'Category 2',
          isButton: true,
          isSelected: true,
          hasTapAction: true,
        ),
      );
      expect(tester.getSemantics(_tab(0)), isSemantics(isSelected: false));
    });

    testWidgets(
      'narrow bar reveals the selected edge and keeps 44 dp targets, rtl=$rtl',
      (tester) async {
        Widget narrow(int selected) =>
            _host(width: 156, initial: selected, rtl: rtl);
        await tester.pumpWidget(narrow(5));
        await tester.pumpAndSettle();
        final bar = tester.getRect(find.byType(OneUiIconTabBar));
        final first = Rect.fromLTWH(
          rtl ? bar.right - 44 : bar.left,
          bar.top,
          44,
          44,
        );
        final last = Rect.fromLTWH(
          rtl ? bar.left : bar.right - 44,
          bar.top,
          44,
          44,
        );
        expect(tester.getRect(_tab(5)), last);
        expect(_tab(0).hitTestable(), findsNothing);
        await tester.pumpWidget(narrow(0));
        await tester.pumpAndSettle();
        expect(tester.getRect(_tab(0)), first);
        expect(_tab(5).hitTestable(), findsNothing);
        await tester.pumpWidget(narrow(5));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));
        await tester.pumpWidget(narrow(0));
        await tester.pumpAndSettle();
        expect(tester.getRect(_tab(0)), first);
        expect(_tab(0).hitTestable(), findsOneWidget);
      },
    );
  }

  testWidgets('clearing a scrolling bar cancels its pending reveal', (
    tester,
  ) async {
    await tester.pumpWidget(_host(width: 156));
    await tester.pumpAndSettle();
    await tester.pumpWidget(_host(width: 156, initial: 5));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    await tester.pumpWidget(_host(width: 156, items: const []));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(OneUiIconTabBar)).height, 0);
    await tester.pumpWidget(_host(width: 156, initial: 5));
    await tester.pumpAndSettle();
    expect(_tab(5).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion reveals changed selection without elapsed time', (
    tester,
  ) async {
    await tester.pumpWidget(_host(width: 156, reduced: true));
    await tester.pumpAndSettle();
    expect(_tab(5).hitTestable(), findsNothing);
    await tester.pumpWidget(_host(width: 156, reduced: true, initial: 5));
    await tester.pump();
    expect(_tab(5).hitTestable(), findsOneWidget);
    expect(tester.getTopRight(_tab(5)), const Offset(144, 0));
  });

  testWidgets(
    'Tab traversal, Enter and Space activate the focused destination once',
    (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(_host(initial: 4, onTap: taps.add));
      await tester.pumpAndSettle();
      for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final target = _tab(taps.length);
        expect(tester.getSemantics(target), isSemantics(isFocused: true));
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
        expect(tester.getSemantics(target), isSemantics(isSelected: true));
      }
      expect(taps, [0, 1]);
    },
  );

  testWidgets(
    'dark selection switches the icon, tint and fill on the same frame',
    (tester) async {
      await tester.pumpWidget(_host(dark: true));
      await tester.pumpAndSettle();
      await tester.tap(_tab(3));
      await tester.pump();
      expect(tester.widget<OneUiIcon>(_icon(3)).icon, OneUiIcons.arrowLeft);
      expect(
        _fill(tester, find.byKey(const ValueKey('one-ui-icon-tab-indicator'))),
        const Color(0x26FCFCFF),
      );
      expect(
        IconTheme.of(tester.element(_icon(3))).color,
        const Color(0xFFE7EBF1),
      );
      expect(
        IconTheme.of(tester.element(_icon(0))).color,
        const Color(0xFFBBC5D4),
      );
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'high contrast replaces translucent track and active tab with solid theme colors',
    (tester) async {
      final bar = find.byType(OneUiIconTabBar);
      await tester.pumpWidget(_host());
      await tester.pumpAndSettle();
      expect(_fill(tester, bar), const Color(0x0AFFFFFF));
      expect(
        _fill(tester, find.byKey(const ValueKey('one-ui-icon-tab-indicator'))),
        const Color(0xF2FCFCFF),
      );
      await tester.pumpWidget(_host(highContrast: true));
      await tester.pumpAndSettle();
      final colors = OneUiTheme.of(tester.element(bar)).colorScheme;
      expect(_fill(tester, bar), colors.containerBackground);
      expect(
        _fill(tester, find.byKey(const ValueKey('one-ui-icon-tab-indicator'))),
        colors.primary,
      );
      expect(IconTheme.of(tester.element(_icon(0))).color, colors.onPrimary);
      expect(IconTheme.of(tester.element(_icon(1))).color, colors.onSurface);
    },
  );

  testWidgets(
    'custom icons inherit sizing and expose a single accessible label and tooltip',
    (tester) async {
      const normal = ValueKey('normal');
      const selected = ValueKey('selected');
      final taps = <int>[];
      await tester.pumpWidget(
        _host(
          onTap: taps.add,
          items: [
            _items.first,
            const OneUiNavigationDestination(
              label: 'Inbox',
              semanticsLabel: 'Open inbox',
              tooltip: 'Messages',
              iconWidget: OneUiIcon(
                OneUiIcons.call,
                key: normal,
                semanticLabel: 'hidden glyph',
              ),
              selectedIconWidget: OneUiIcon(
                OneUiIcons.arrowLeft,
                key: selected,
              ),
              badge: OneUiBadge(count: 3),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byKey(normal)), const Size.square(28));
      expect(find.bySemanticsLabel(RegExp('hidden glyph')), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Open inbox')), findsOneWidget);
      expect(find.byType(OneUiBadge), findsOneWidget);
      await tester.longPress(find.byKey(normal));
      await tester.pumpAndSettle();
      expect(find.text('Messages'), findsOneWidget);
      expect(taps, isEmpty);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Messages'), findsNothing);
      await tester.tap(find.byKey(normal));
      await tester.pumpAndSettle();
      expect(taps, [1]);
      expect(find.byKey(normal), findsNothing);
      expect(tester.getSize(find.byKey(selected)), const Size.square(28));
    },
  );
}
