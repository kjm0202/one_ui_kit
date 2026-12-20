import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/src/app/one_ui_app.dart';
import 'package:one_ui_kit/src/icons/one_ui_icon.dart';
import 'package:one_ui_kit/src/pickers/one_ui_date_picker.dart';

Future<void> _calendar(
  WidgetTester tester,
  Widget child, {
  TextDirection direction = TextDirection.ltr,
  double width = 310,
  TextScaler textScaler = TextScaler.noScaling,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    OneUiApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: textScaler),
        child: child!,
      ),
      home: Directionality(
        textDirection: direction,
        child: Center(
          child: SizedBox(width: width, child: child),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'calendar reflows across sw360 and rotation without resetting the month',
    (t) async {
      final changes = <DateTime>[];
      await _calendar(
        t,
        OneUiDatePicker(
          firstDate: DateTime(2026, 11),
          lastDate: DateTime(2027, 1, 31),
          initialDate: DateTime(2026, 11, 9),
          currentDate: DateTime(2026, 11, 9),
          onChanged: changes.add,
        ),
        textScaler: const TextScaler.linear(2.5),
      );
      await t.tap(find.bySemanticsLabel('Next month'));
      await t.pumpAndSettle();
      final day = find.bySemanticsLabel('Sunday, December 13, 2026');
      await t.tap(day);
      await t.pumpAndSettle();
      for (final (size, header, week, diameter, total) in [
        (const Size(360, 780), 36, 32, 28, 290),
        (const Size(780, 360), 32, 28, 24, 256),
        (const Size(780, 359), 28, 25, 22, 216),
        (const Size(320, 780), 36, 32, 24, 289),
        (const Size(360, 780), 36, 32, 28, 290),
      ]) {
        t.view.physicalSize = size * 3;
        await t.pumpAndSettle();
        expect(find.text('December 2026'), findsOneWidget);
        expect(t.getSize(find.byType(OneUiDatePicker)).height, total);
        for (final label in ['Previous month', 'Next month']) {
          final button = find.bySemanticsLabel(label);
          expect(t.getSize(button).height, header);
          final arrow = find.descendant(
            of: button,
            matching: find.byType(OneUiIcon),
          );
          expect(t.getSize(arrow), const Size(8, 14));
          expect(t.getCenter(arrow), t.getCenter(button));
        }
        expect(t.getSize(find.byType(PageView)).height, 6 * week);
        expect(t.getSize(day).height, week);
        final circle = find.descendant(
          of: day,
          matching: find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).color ==
                    const Color(0xFF7575FE),
          ),
        );
        expect(t.getSize(circle), Size.square(diameter.toDouble()));
        expect(t.takeException(), isNull);
      }
      expect(changes, [DateTime(2026, 12, 13)]);
    },
  );

  testWidgets('dates use physical-pixel columns and distinct unavailable ink', (
    tester,
  ) async {
    await _calendar(
      tester,
      OneUiDatePicker(
        firstDate: DateTime(2026, 12, 12),
        lastDate: DateTime(2027, 1, 31),
        initialDate: DateTime(2026, 12, 13),
        currentDate: DateTime(2026, 12, 12),
        locale: const Locale('ko'),
      ),
    );
    final days = [for (var day = 13; day <= 19; day++) find.text('$day')];
    for (var column = 1; column < days.length; column++) {
      final previous = tester.getCenter(days[column - 1]).dx;
      final next = tester.getCenter(days[column]).dx;
      expect((next - previous) * 3, closeTo(132, .1));
    }
    final unavailable = tester.widget<Text>(find.text('10')).style!.color!;
    expect(unavailable.a, closeTo(.10, .001));
    final decorated = find.descendant(
      of: find.bySemanticsLabel('2026년 12월 12일 토요일'),
      matching: find.byWidgetPredicate(
        (widget) => widget is Container && widget.decoration is BoxDecoration,
      ),
    );
    final outline =
        tester.widget<Container>(decorated).decoration! as BoxDecoration;
    final stroke = (outline.border! as Border).top;
    expect(stroke.color, const Color(0xFF4D4D52));
    final diameter = tester.getSize(decorated).width;
    expect((diameter + 2 * stroke.strokeOutset) * 3, 87);
    await tester.tap(find.text('12'));
    await tester.pumpAndSettle();
    final selected =
        tester.widget<Container>(decorated).decoration! as BoxDecoration;
    expect(selected.border, isNull);
    expect(selected.color, const Color(0xFF7575FE));
    expect(tester.getSize(decorated).width * 3, 84);
  });

  testWidgets('Korean wheels align year, month and day at the lower bound', (
    tester,
  ) async {
    await _calendar(
      tester,
      OneUiDatePicker(
        firstDate: DateTime(2026, 12, 12),
        lastDate: DateTime(2027, 1, 31),
        initialDate: DateTime(2026, 12, 13),
        locale: const Locale('ko'),
      ),
    );
    await tester.tap(find.bySemanticsLabel('2026년 12월, 날짜 조절 열기'));
    await tester.pumpAndSettle();
    for (final (label, x) in [('2026년', 284), ('12월', 569), ('13일', 839)]) {
      final text = find.text(label);
      expect(tester.getCenter(text).dx * 3, closeTo(x, 1.5));
      expect(tester.widget<Text>(text).style!.fontWeight, FontWeight.w600);
    }
    expect(find.text('2025년'), findsNothing);
    expect(find.text('11월'), findsNothing);
    expect(find.text('11일'), findsNothing);
    for (final label in ['12일', '14일']) {
      final other = find.text(label);
      final gap =
          tester.getCenter(other).dy - tester.getCenter(find.text('13일')).dy;
      expect(gap.abs() * 3, closeTo(164, 1));
      expect(tester.widget<Text>(other).style!.fontWeight, FontWeight.w400);
    }
  });

  testWidgets(
    'date spinner and calendar cross-fade and expose one mode at a time',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final changes = <DateTime>[];
      await _calendar(
        tester,
        OneUiDatePicker(
          firstDate: DateTime(2026, 12, 1),
          lastDate: DateTime(2027, 2, 28),
          initialDate: DateTime(2026, 12, 13),
          onChanged: changes.add,
        ),
      );
      final opening = find.bySemanticsLabel('December 2026, Show date wheels');
      final date = find.semantics.byLabel('Sunday, December 13, 2026');
      final year = find.semantics.byLabel('Year');
      expect(date, findsOneWidget);
      expect(year, findsNothing);
      final size = tester.getSize(find.byType(OneUiDatePicker));
      await tester.tap(opening);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final crossFade = find.byType(AnimatedCrossFade);
      final fades = tester.widgetList<FadeTransition>(
        find.descendant(of: crossFade, matching: find.byType(FadeTransition)),
      );
      expect(
        fades.map((fade) => fade.opacity.value),
        containsAll([closeTo(.16, .01), closeTo(.36, .01)]),
      );
      expect(date, findsNothing);
      expect(year, findsOneWidget);
      expect(tester.getSize(find.byType(OneUiDatePicker)), size);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('December 2026, Show calendar'));
      await tester.pumpAndSettle();
      expect(date, findsOneWidget);
      expect(year, findsNothing);
      expect(changes, isEmpty);
      semantics.dispose();
    },
  );

  testWidgets('month heading commits after a swipe is released', (
    tester,
  ) async {
    await _calendar(
      tester,
      OneUiDatePicker(
        firstDate: DateTime(2026, 11, 1),
        lastDate: DateTime(2027, 2, 28),
        initialDate: DateTime(2026, 12, 13),
      ),
    );
    final view = find.byType(PageView);
    final controller = tester.widget<PageView>(view).controller!;
    final pointer = await tester.startGesture(tester.getCenter(view));
    for (var i = 1; i <= 15; i++) {
      const step = Duration(milliseconds: 32);
      await pointer.moveBy(const Offset(-14, 0), timeStamp: step * i);
      await tester.pump(step);
    }
    expect(controller.page!, greaterThan(1.5));
    expect(find.text('December 2026').hitTestable(), findsOneWidget);
    await pointer.up(timeStamp: const Duration(milliseconds: 480));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    expect(controller.page!, inExclusiveRange(1.5, 2));
    expect(find.text('January 2027').hitTestable(), findsOneWidget);
    await tester.pumpAndSettle();
    expect(controller.page, 2);
  });

  testWidgets('opening date wheels cancels a held calendar swipe', (
    tester,
  ) async {
    final dates = <DateTime>[];
    await _calendar(
      tester,
      OneUiDatePicker(
        firstDate: DateTime(2026, 11, 1),
        lastDate: DateTime(2027, 1, 31),
        initialDate: DateTime(2026, 12, 13),
        onChanged: dates.add,
      ),
    );
    final grid = find.byType(PageView);
    final controller = tester.widget<PageView>(grid).controller!;
    final drag = await tester.startGesture(tester.getCenter(grid));
    await drag.moveBy(const Offset(-20, 0));
    await drag.moveBy(const Offset(-190, 0));
    await tester.pump();
    expect(controller.page!, greaterThan(1.5));
    await tester.tap(find.bySemanticsLabel('December 2026, Show date wheels'));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('December 2026, Show calendar'),
      findsOneWidget,
    );
    expect(find.byType(ListWheelScrollView).hitTestable(), findsNWidgets(3));
    await tester.tap(find.bySemanticsLabel('December 2026, Show calendar'));
    await tester.pumpAndSettle();
    expect(controller.page, 1);
    expect(dates, isEmpty);
  });

  testWidgets('reopening a spinner cannot resume a dismissed wheel animation', (
    tester,
  ) async {
    final dates = <DateTime>[];
    await _calendar(
      tester,
      OneUiDatePicker(
        firstDate: DateTime(2026, 12, 1),
        lastDate: DateTime(2027, 1, 31),
        initialDate: DateTime(2026, 12, 13),
        onChanged: dates.add,
      ),
    );
    final open = find.bySemanticsLabel('December 2026, Show date wheels');
    final close = find.bySemanticsLabel('December 2026, Show calendar');
    await tester.tap(open);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(ListWheelScrollView).at(1),
        matching: find.text('14'),
      ),
    );
    await tester.pump();
    expect(dates, isEmpty);
    await tester.tap(close);
    await tester.pump();
    await tester.tap(open);
    await tester.pumpAndSettle();
    expect(dates, isEmpty);
    final wheel = tester.widget<ListWheelScrollView>(
      find.byType(ListWheelScrollView).at(1),
    );
    expect((wheel.controller! as FixedExtentScrollController).selectedItem, 12);
  });

  testWidgets('a date wheel drag moves keyboard control to that column', (
    tester,
  ) async {
    final dates = <DateTime>[];
    await _calendar(
      tester,
      OneUiDatePicker(
        firstDate: DateTime(2026, 11, 1),
        lastDate: DateTime(2027, 2, 28),
        initialDate: DateTime(2026, 12, 13),
        onChanged: dates.add,
      ),
    );
    await tester.tap(find.bySemanticsLabel('December 2026, Show date wheels'));
    await tester.pumpAndSettle();
    final wheels = find.byType(ListWheelScrollView);
    Focus.of(tester.element(wheels.first)).requestFocus();
    await tester.pump();
    final drag = await tester.startGesture(tester.getCenter(wheels.at(1)));
    await drag.moveBy(const Offset(0, -20));
    await drag.moveBy(const Offset(0, -82));
    await tester.pump();
    final previous = dates.last;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await drag.cancel();
    await tester.pumpAndSettle();
    expect(
      dates.last,
      DateTime(previous.year, previous.month, previous.day + 1),
    );
  });

  testWidgets(
    'compact RTL range survives large text and a spinner page change',
    (tester) async {
      final ranges = <OneUiDateRange>[];
      await _calendar(
        tester,
        OneUiDateRangePicker(
          firstDate: DateTime(2026, 12, 1),
          lastDate: DateTime(2027, 1, 31),
          currentDate: DateTime(2026, 12, 31),
          onChanged: ranges.add,
        ),
        direction: TextDirection.rtl,
        width: 192,
        textScaler: const TextScaler.linear(2.8),
      );
      await tester.tap(find.bySemanticsLabel('Thursday, December 31, 2026'));
      await tester.tap(
        find.bySemanticsLabel('December 2026, Show date wheels'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('2027').hitTestable());
      await tester.pumpAndSettle();
      expect(ranges, isEmpty);
      await tester.tap(find.bySemanticsLabel('January 2027, Show calendar'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Friday, January 1, 2027'));
      expect(ranges, [
        OneUiDateRange(
          start: DateTime(2026, 12, 31),
          end: DateTime(2027, 1, 1),
        ),
      ]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'RTL range month navigation keeps dates and endpoints independent',
    (tester) async {
      final ranges = <OneUiDateRange>[];
      await _calendar(
        tester,
        OneUiDateRangePicker(
          firstDate: DateTime(2026, 12, 1),
          lastDate: DateTime(2027, 2, 28),
          currentDate: DateTime(2027, 1, 1),
          onChanged: ranges.add,
        ),
        direction: TextDirection.rtl,
      );
      final previous = find.bySemanticsLabel('Previous month');
      final next = find.bySemanticsLabel('Next month');
      expect(
        tester.getCenter(next).dx,
        lessThan(tester.getCenter(previous).dx),
      );
      await tester.tap(find.bySemanticsLabel('Friday, January 1, 2027'));
      await tester.tap(previous);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Thursday, December 31, 2026'));
      expect(
        ranges.single,
        OneUiDateRange(
          start: DateTime(2026, 12, 31),
          end: DateTime(2027, 1, 1),
        ),
      );
    },
  );
}
