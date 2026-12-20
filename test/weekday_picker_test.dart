import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _host(
  Widget picker, {
  TextDirection direction = TextDirection.ltr,
  double width = 336,
  Size window = const Size(360, 780),
  double scale = 1,
  bool reduced = false,
  bool highContrast = false,
}) => Directionality(
  textDirection: direction,
  child: MediaQuery(
    data: MediaQueryData(
      size: window,
      textScaler: TextScaler.linear(scale),
      disableAnimations: reduced,
      highContrast: highContrast,
    ),
    child: Center(
      child: SizedBox(width: width, child: picker),
    ),
  ),
);

Finder _day(int weekday) => find.byKey(ValueKey(weekday));

Finder _circle(int weekday) => find.descendant(
  of: _day(weekday),
  matching: find.byWidgetPredicate(
    (w) =>
        w is DecoratedBox &&
        w.decoration is BoxDecoration &&
        (w.decoration as BoxDecoration).shape == BoxShape.circle,
  ),
);

void main() {
  testWidgets('Clock weekday selection follows the sw512dp threshold', (
    tester,
  ) async {
    for (final (window, diameter) in [
      (const Size(511, 820), 30.0),
      (const Size(512, 820), 32.0),
      (const Size(820, 512), 32.0),
      (const Size(820, 511), 30.0),
    ]) {
      await tester.pumpWidget(
        _host(
          OneUiWeekdayPicker(
            selectedDays: const {DateTime.wednesday},
            onChanged: (_) {},
          ),
          window: window,
          reduced: true,
        ),
      );
      expect(
        tester.getSize(_circle(DateTime.wednesday)),
        Size.square(diameter),
      );
      expect(tester.getSize(_day(DateTime.wednesday)).height, 48);
    }
  });

  testWidgets(
    'alarm weekday ink respects the light, dark and custom palettes',
    (tester) async {
      final light = OneUiThemeData.light();
      const custom = Color(0xFF102542);
      final tinted = light.copyWith(
        colorScheme: light.colorScheme.copyWith(onSurface: custom),
      );
      for (final (theme, ink, selectedInk, highContrast) in [
        (light, const Color(0xFF010102), const Color(0xFFFCFCFF), false),
        (
          OneUiThemeData.dark(),
          const Color(0xFFFCFCFF),
          const Color(0xFF010102),
          false,
        ),
        (tinted, custom, const Color(0xFFFCFCFF), false),
        (
          OneUiThemeData.dark(),
          const Color(0xFFFCFCFF),
          OneUiColors.white,
          true,
        ),
      ]) {
        await tester.pumpWidget(
          _host(
            OneUiTheme(
              data: theme,
              child: OneUiWeekdayPicker(
                locale: const Locale('ko'),
                selectedDays: const {DateTime.wednesday},
                onChanged: (_) {},
              ),
            ),
            reduced: true,
            highContrast: highContrast,
          ),
        );
        TextStyle style(String label) =>
            DefaultTextStyle.of(tester.element(find.text(label))).style;
        for (final label in ['월', '화', '목', '금']) {
          expect(style(label).color, ink);
          expect(style(label).fontSize, 13);
          expect(style(label).fontWeight, FontWeight.w400);
        }
        expect(style('수').color, selectedInk);
        final circle = tester.widget<DecoratedBox>(_circle(DateTime.wednesday));
        expect(
          (circle.decoration as BoxDecoration).color,
          Color(theme.isDark && !highContrast ? 0xFF8587FE : 0xFF6060E6),
        );
        if (theme.isDark) {
          expect(style('일').color, const Color(0xFFFC6C65));
          expect(style('토').color, const Color(0xFF3AB0FF));
        } else {
          expect(style('일').color, const Color(0xFFD93E36));
          expect(style('토').color, const Color(0xFF216CC8));
        }
      }
    },
  );

  testWidgets(
    'weekday labels follow locale, first day, and reading direction',
    (tester) async {
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          _host(
            OneUiWeekdayPicker(
              selectedDays: const {DateTime.saturday},
              onChanged: (_) {},
              firstDayOfWeek: DateTime.monday,
              locale: const Locale('ko'),
            ),
            direction: direction,
          ),
        );
        expect(find.text('월'), findsOneWidget);
        expect(find.bySemanticsLabel('토요일'), findsOneWidget);
        expect(
          tester
              .widget<OneUiTappable>(_day(DateTime.saturday))
              .semanticsSelected,
          isTrue,
        );
        final monday = tester.getCenter(_day(DateTime.monday)).dx;
        final saturday = tester.getCenter(_day(DateTime.saturday)).dx;
        expect(
          (saturday - monday) * (direction == TextDirection.ltr ? 1 : -1),
          48 * 5,
        );
      }

      await tester.pumpWidget(
        _host(const OneUiWeekdayPicker(selectedDays: {}, onChanged: null)),
      );
      expect(find.bySemanticsLabel('Sunday'), findsOneWidget);
      expect(find.bySemanticsLabel('Saturday'), findsOneWidget);
      expect(
        tester.getCenter(_day(DateTime.sunday)).dx,
        lessThan(tester.getCenter(_day(DateTime.monday)).dx),
      );
    },
  );

  testWidgets(
    'AlarmRepeatButton uses 300/200ms and supports interrupted selection',
    (tester) async {
      var days = <int>{DateTime.sunday};
      final updates = <Set<int>>[];
      Widget picker({bool reduced = false}) => _host(
        StatefulBuilder(
          builder: (context, setState) => OneUiWeekdayPicker(
            selectedDays: days,
            onChanged: (next) => setState(() {
              updates.add(next);
              days = next;
            }),
          ),
        ),
        reduced: reduced,
      );
      await tester.pumpWidget(picker());
      const day = DateTime.monday;
      final center = tester.getCenter(_day(day));
      expect(tester.getRect(_circle(DateTime.sunday)).width, 30);
      await tester.tap(_day(day));
      await tester.pump();
      expect(updates.single, {DateTime.sunday, day});
      expect(tester.getRect(_circle(day)).width, 0);
      const path = Cubic(.33, 0, .4, 1);
      for (final elapsed in [50, 100, 150, 200, 250, 300]) {
        final scale = path.transform(elapsed / 300);
        await tester.pump(const Duration(milliseconds: 50));
        final mark = tester.getRect(_circle(day));
        expect(mark.width / 30, closeTo(scale, .015), reason: '$elapsed ms');
        expect(mark.center, center);
      }
      await tester.tap(_day(day));
      await tester.pump();
      expect(updates.last, {DateTime.sunday});
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.getRect(_circle(day)).width,
        closeTo(30 * (1 - path.transform(.5)), .01),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getRect(_circle(day)).width, 0);

      await tester.tap(_day(day));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpWidget(picker(reduced: true));
      expect(tester.getRect(_circle(day)).width, 30);
      expect(() => updates.last.add(DateTime.friday), throwsUnsupportedError);
    },
  );

  testWidgets(
    'keyboard moves visually in RTL and disabled days ignore activation',
    (tester) async {
      final updates = <Set<int>>[];
      Widget picker(ValueChanged<Set<int>>? changed) => OneUiApp(
        home: _host(
          OneUiWeekdayPicker(
            firstDayOfWeek: DateTime.monday,
            selectedDays: const {},
            onChanged: changed,
          ),
          direction: TextDirection.rtl,
        ),
      );
      await tester.pumpWidget(picker(updates.add));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(updates, [
        {DateTime.tuesday},
      ]);
      await tester.pumpWidget(picker(null));
      await tester.tap(_day(DateTime.tuesday));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(updates, hasLength(1));
      expect(
        tester.widget<OneUiTappable>(_day(DateTime.tuesday)).enabled,
        isFalse,
      );
    },
  );

  testWidgets('narrow large-text picker scrolls instead of shrinking targets', (
    tester,
  ) async {
    final updates = <Set<int>>[];
    await tester.pumpWidget(
      _host(
        OneUiWeekdayPicker(selectedDays: const {}, onChanged: updates.add),
        width: 220,
        scale: 3,
      ),
    );
    expect(tester.getSize(_day(DateTime.sunday)), const Size.square(55));
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    await tester.ensureVisible(_day(DateTime.saturday));
    await tester.pumpAndSettle();
    await tester.tap(_day(DateTime.saturday));
    expect(updates.single, {DateTime.saturday});
    expect(tester.takeException(), isNull);
  });
}
