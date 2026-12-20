import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/src/app/app.dart';
import 'package:one_ui_kit/src/foundation/foundation.dart';
import 'package:one_ui_kit/src/inputs/inputs.dart';
import 'package:one_ui_kit/src/overlays/overlays.dart';
import 'package:one_ui_kit/src/pickers/pickers.dart';

Future<BuildContext> _host(
  WidgetTester tester, {
  Widget? child,
  OneUiThemeMode themeMode = OneUiThemeMode.light,
  TextScaler textScaler = TextScaler.noScaling,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 780);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  late BuildContext pageContext;
  await tester.pumpWidget(
    OneUiApp(
      themeMode: themeMode,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: textScaler),
        child: child!,
      ),
      home: Builder(
        builder: (context) {
          pageContext = context;
          return Center(child: child ?? const Text('Home'));
        },
      ),
    ),
  );
  return pageContext;
}

Finder _date(String label) => find.bySemanticsLabel(label);

void main() {
  testWidgets(
    'inline dates follow inclusive bounds and cross into leap month',
    (tester) async {
      final changes = <DateTime>[];
      await _host(
        tester,
        child: OneUiDatePicker(
          firstDate: DateTime(2024, 1, 30, 22),
          lastDate: DateTime(2024, 2, 29, 1),
          currentDate: DateTime(2024, 1, 29),
          onChanged: changes.add,
        ),
      );
      expect(find.text('January 2024'), findsOneWidget);
      await tester.tap(_date('Previous month'));
      await tester.pumpAndSettle();
      expect(find.text('January 2024'), findsOneWidget);
      await tester.tap(_date('Monday, January 29, 2024'));
      await tester.tap(_date('Tuesday, January 30, 2024'));
      await tester.pumpAndSettle();
      expect(changes, [DateTime(2024, 1, 30)]);

      await tester.tap(_date('Next month'));
      await tester.pumpAndSettle();
      expect(find.text('February 2024'), findsOneWidget);
      await tester.tap(_date('Thursday, February 29, 2024'));
      await tester.tap(_date('Next month'));
      await tester.pumpAndSettle();
      expect(changes.last, DateTime(2024, 2, 29));
      expect(find.text('February 2024'), findsOneWidget);
    },
  );

  testWidgets(
    'six-row calendar stays fixed through the February swipe at large text',
    (tester) async {
      final selection = <DateTime>[];
      await _host(
        tester,
        textScaler: const TextScaler.linear(2.8),
        child: OneUiDatePicker(
          firstDate: DateTime(2021, 1, 1),
          lastDate: DateTime(2021, 2, 28),
          initialDate: DateTime(2021, 1, 31),
          onChanged: selection.add,
        ),
      );
      final calendar = find.byType(OneUiDatePicker);
      final size = tester.getSize(calendar);
      final lastJanuaryDay = _date('Sunday, January 31, 2021');
      expect(lastJanuaryDay, findsOneWidget);
      await tester.drag(lastJanuaryDay, const Offset(-160, 0));
      await tester.pumpAndSettle();
      expect(_date('February 2021, Show date wheels'), findsOneWidget);
      expect(tester.getSize(calendar), size);
      expect(selection, isEmpty);

      final lastFebruaryDay = _date('Sunday, February 28, 2021');
      await tester.drag(lastFebruaryDay, const Offset(-160, 0));
      await tester.pumpAndSettle();
      expect(find.text('February 2021'), findsOneWidget);
      await tester.tap(lastFebruaryDay);
      await tester.drag(lastFebruaryDay, const Offset(160, 0));
      await tester.pumpAndSettle();
      expect(find.text('January 2021'), findsOneWidget);
      expect(selection, [DateTime(2021, 2, 28)]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Korean picker switches to bounded date wheels in dark mode', (
    tester,
  ) async {
    final context = await _host(tester, themeMode: OneUiThemeMode.dark);
    final result = showOneUiDatePicker(
      context: context,
      firstDate: DateTime(2024, 2, 27),
      lastDate: DateTime(2024, 3, 2),
      initialDate: DateTime.utc(2024, 2, 29, 23),
      locale: const Locale('ko'),
    );
    await tester.pumpAndSettle();
    final surface = tester.widget<OneUiBlurSurface>(
      find.byType(OneUiBlurSurface),
    );
    expect(surface.color, const Color(0xFF252528));
    // sw360dp adds an 8 dp gap below the weekdays. Both modes reserve
    // the same 290 dp calendar plus 80 dp of dialog chrome.
    expect(tester.getSize(find.byType(OneUiBlurSurface)), const Size(340, 370));
    expect(find.text('2024년 2월'), findsOneWidget);
    expect(find.text('취소'), findsOneWidget);
    await tester.tap(_date('2024년 2월, 날짜 조절 열기'));
    await tester.pumpAndSettle();
    expect(find.byType(ListWheelScrollView), findsNWidgets(3));
    expect(find.text('29일'), findsOneWidget);
    await tester.tap(find.text('03월'));
    await tester.pumpAndSettle();
    expect(find.text('2024년 3월'), findsOneWidget);
    expect(tester.getSize(find.byType(OneUiBlurSurface)), const Size(340, 370));
    expect(find.text('02일'), findsOneWidget);
    final dayWheel = tester.element(find.byType(ListWheelScrollView).last);
    Focus.of(dayWheel).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();
    expect(await result, DateTime(2024, 3, 1));
  });

  testWidgets('month pages follow the drag and rapid arrow taps retarget', (
    tester,
  ) async {
    await _host(
      tester,
      child: OneUiDatePicker(
        firstDate: DateTime(2026, 1),
        lastDate: DateTime(2026, 12, 31),
        initialDate: DateTime(2026, 3, 3),
      ),
    );
    final march = _date('Tuesday, March 3, 2026');
    final origin = tester.getCenter(march);
    final drag = await tester.startGesture(origin);
    await drag.moveBy(const Offset(-22, 0));
    await drag.moveBy(const Offset(-55, 0));
    await tester.pump();
    expect(tester.getCenter(march).dx, lessThan(origin.dx - 40));
    await drag.up();
    await tester.pumpAndSettle();
    expect(find.text('April 2026'), findsOneWidget);
    final next = _date('Next month');
    await tester.tap(next);
    await tester.pump(const Duration(milliseconds: 25));
    await tester.tap(next);
    await tester.pump(const Duration(milliseconds: 25));
    await tester.tap(_date('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('May 2026'), findsOneWidget);
    expect(_date('Friday, May 15, 2026').hitTestable(), findsOneWidget);
  });

  testWidgets('month and day wheels compose changes within a frame', (
    tester,
  ) async {
    final changes = <DateTime>[];
    await _host(
      tester,
      child: OneUiDatePicker(
        firstDate: DateTime(2024, 1),
        lastDate: DateTime(2024, 12, 31),
        initialDate: DateTime(2024, 1, 31),
        locale: const Locale('ko'),
        onChanged: changes.add,
      ),
    );
    await tester.tap(_date('2024년 1월, 날짜 조절 열기'));
    await tester.pumpAndSettle();
    final wheels = tester
        .widgetList<ListWheelScrollView>(find.byType(ListWheelScrollView))
        .toList();
    final month = wheels[1].controller! as FixedExtentScrollController;
    final day = wheels[2].controller! as FixedExtentScrollController;
    month.jumpToItem(1);
    day.jumpToItem(27);
    await tester.pumpAndSettle();
    expect(changes, [DateTime(2024, 2, 29), DateTime(2024, 2, 28)]);
    expect(day.selectedItem, 27);
    await tester.tap(_date('2024년 2월, 달력 열기'));
    await tester.pumpAndSettle();
    expect(_date('2024년 2월 28일 수요일').hitTestable(), findsOneWidget);
  });

  testWidgets(
    'range confirmation requires two endpoints and resets on restart',
    (tester) async {
      final context = await _host(tester);
      final result = showOneUiDateRangePicker(
        context: context,
        firstDate: DateTime(2024, 1, 1),
        lastDate: DateTime(2024, 2, 15),
        currentDate: DateTime(2024, 1, 1),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.tap(_date('Monday, January 8, 2024'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.byType(OneUiDateRangePicker), findsOneWidget);
      await tester.tap(_date('Friday, January 5, 2024'));
      await tester.pumpAndSettle();
      await tester.tap(_date('Wednesday, January 31, 2024'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.byType(OneUiDateRangePicker), findsOneWidget);
      await tester.tap(_date('Next month'));
      await tester.pumpAndSettle();
      await tester.tap(_date('Thursday, February 1, 2024'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(
        await result,
        OneUiDateRange(start: DateTime(2024, 1, 31), end: DateTime(2024, 2, 1)),
      );
    },
  );

  testWidgets('dismissing either picker discards staged input', (tester) async {
    final context = await _host(tester);
    final first = DateTime(2024, 1, 1);
    final last = DateTime(2024, 1, 31);
    final single = showOneUiDatePicker(
      context: context,
      firstDate: first,
      lastDate: last,
      initialDate: first,
    );
    await tester.pumpAndSettle();
    await tester.tap(_date('Tuesday, January 2, 2024'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await single, isNull);

    final range = showOneUiDateRangePicker(
      context: context,
      firstDate: first,
      lastDate: last,
      currentDate: first,
    );
    await tester.pumpAndSettle();
    await tester.tap(_date('Tuesday, January 2, 2024'));
    await tester.tapAt(const Offset(30, 30));
    await tester.pumpAndSettle();
    expect(await range, isNull);
  });

  testWidgets(
    'multi-choice stages checks, retains disabled values and can clear',
    (tester) async {
      final context = await _host(tester);
      final initial = {'a', 'b'};
      const options = [
        OneUiSelectionOption(value: 'a', label: 'Alpha'),
        OneUiSelectionOption(value: 'b', label: 'Beta', enabled: false),
        OneUiSelectionOption(value: 'c', label: 'Gamma'),
      ];
      final result = showOneUiMultiChoiceDialog(
        context: context,
        options: options,
        initialValues: initial,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alpha'));
      await tester.tap(find.text('Beta'));
      await tester.tap(find.text('Gamma'));
      await tester.pumpAndSettle();
      expect(initial, {'a', 'b'});
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(await result, {'b', 'c'});

      final empty = showOneUiMultiChoiceDialog(
        context: context,
        options: options,
        initialValues: {'a'},
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alpha'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(await empty, isEmpty);
    },
  );

  testWidgets(
    'text input validates, clears errors while editing and submits via IME',
    (tester) async {
      final context = await _host(tester);
      final result = showOneUiTextInputDialog(
        context: context,
        title: 'Rename',
        initialValue: '  ',
        validator: (value) => value.trim().isEmpty ? 'Enter a name' : null,
      );
      await tester.pumpAndSettle();
      expect(find.text('Enter a name'), findsNothing);
      expect(tester.getSize(find.byType(OneUiBlurSurface)).width, 340);
      expect(tester.getSize(find.byType(OneUiTextField)).width, 302);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a name'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), ' My name ');
      await tester.pumpAndSettle();
      expect(find.text('Enter a name'), findsNothing);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(await result, ' My name ');
    },
  );
}
