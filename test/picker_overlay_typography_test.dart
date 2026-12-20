import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void main() {
  Future<void> open(WidgetTester t, Widget child, {double width = 360}) async {
    t.view.devicePixelRatio = 3;
    t.view.physicalSize = Size(width * 3, 2340);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(OneUiApp(home: Center(child: child)));
    await t.pumpAndSettle();
  }

  void check(
    WidgetTester t,
    String label,
    double size,
    FontWeight weight, {
    bool? wheel,
  }) {
    // Both the calendar and spinner stay mounted during mode changes.
    final text = wheel == null
        ? find.text(label)
        : find.byElementPredicate((e) {
            final widget = e.widget;
            return widget is Text &&
                widget.data == label &&
                (e.findAncestorWidgetOfExactType<ListWheelScrollView>() !=
                        null) ==
                    wheel;
          });
    expect(text, findsOneWidget);
    final style = t.renderObject<RenderParagraph>(text).text.style!;
    expect(style.fontSize, size, reason: label);
    expect(style.fontWeight, weight, reason: label);
  }

  testWidgets(
    'SESL dialog wheels keep digit, separator and period roles distinct',
    (t) async {
      OneUiTimeOfDay? result;
      await open(
        t,
        Builder(
          builder: (context) => GestureDetector(
            onTap: () async => result = await showOneUiTimePicker(
              context: context,
              style: OneUiTimePickerStyle.sesl,
              title: 'Time',
              initialTime: const OneUiTimeOfDay(hour: 9, minute: 30),
            ),
            child: const Text('Open'),
          ),
        ),
      );
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      check(t, 'Time', 17, FontWeight.w600);
      check(t, '9', 28, FontWeight.w600);
      check(t, '8', 28, FontWeight.w400);
      check(t, ':', 32, FontWeight.w400);
      check(t, '30', 28, FontWeight.w600);
      check(t, 'am', 22, FontWeight.w600);
      check(t, 'pm', 22, FontWeight.w400);
      check(t, 'Done', 17, FontWeight.w600);
      expect(
        t.getSize(find.byType(OneUiWheelPicker).first).height,
        closeTo(164, .01),
      );
      final wheel = t.getRect(find.byType(OneUiWheelPicker).first);
      expect(
        wheel.top - t.getBottomLeft(find.text('Time')).dy,
        closeTo(18, .01),
      );
      expect(wheel.center.dy - t.getCenter(find.text(':')).dy, closeTo(3, .01));
      final done = find.ancestor(
        of: find.text('Done'),
        matching: find.byType(OneUiTappable),
      );
      expect(t.getTopLeft(done).dy - wheel.bottom, closeTo(16, .01));
      await t.tap(find.text('pm'));
      await t.pumpAndSettle();
      check(t, 'pm', 22, FontWeight.w600);
      await t.tap(find.text('Done'));
      await t.pumpAndSettle();
      expect(result, const OneUiTimeOfDay(hour: 21, minute: 30));
    },
  );

  testWidgets('Narrow SESL 24-hour wheels fit at twice the text scale', (
    t,
  ) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await open(
      t,
      const OneUiTimePicker(
        initialTime: OneUiTimeOfDay(hour: 21, minute: 30),
        use24HourFormat: true,
        style: OneUiTimePickerStyle.sesl,
      ),
      width: 280,
    );
    expect(find.byType(OneUiWheelPicker), findsNWidgets(2));
    expect(t.getSize(find.byType(OneUiWheelPicker).first).height, 144);
    expect(t.getSize(find.byType(OneUiTimePicker)).height, 18 + 144 + 16);
    check(t, '21', 28, FontWeight.w600);
    expect(t.takeException(), isNull);
  });

  for (final (width, groupWidth) in [
    (479.0, 412),
    (480.0, 300),
    (672.0, 300),
    (673.0, 340),
  ]) {
    testWidgets('SESL time wheel group width at $width dp', (t) async {
      await open(
        t,
        const OneUiTimePicker(
          initialTime: OneUiTimeOfDay(hour: 9, minute: 30),
          style: OneUiTimePickerStyle.sesl,
        ),
        width: width,
      );
      final wheels = find.byType(OneUiWheelPicker);
      expect(
        t.getTopRight(wheels.last).dx - t.getTopLeft(wheels.first).dx,
        // The two 270-weight outer spacers are outside the wheels.
        closeTo(groupWidth * 3960 / 4500, 1 / 3),
      );
    });
  }

  for (final (locale, width, size) in const [
    ('ko', 360.0, 24.0),
    ('ko', 319.0, 19.0),
    ('en', 360.0, 28.0),
    ('en', 259.0, 22.0),
  ]) {
    testWidgets('Calendar and date wheels for $locale at $width dp', (t) async {
      final ko = locale == 'ko';
      await open(
        t,
        OneUiDatePicker(
          firstDate: DateTime(2025),
          lastDate: DateTime(2027),
          initialDate: DateTime(2026, 12, 13),
          locale: Locale(locale),
        ),
        width: width,
      );
      final heading = ko ? '2026년 12월' : 'December 2026';
      check(t, heading, 17, FontWeight.w400);
      check(t, ko ? '월' : 'Mon', 11, FontWeight.w400);
      check(t, '13', 15, FontWeight.w400, wheel: false);
      await t.tap(find.text(heading));
      await t.pumpAndSettle();
      check(t, ko ? '2026년' : '2026', size, FontWeight.w600);
      check(t, ko ? '12월' : 'Dec', size, FontWeight.w600);
      check(t, ko ? '13일' : '13', size, FontWeight.w600, wheel: true);
      check(t, ko ? '14일' : '14', size, FontWeight.w400, wheel: true);
    });
  }

  testWidgets('Weekday selection respects smallest width', (t) async {
    await open(
      t,
      const OneUiWeekdayPicker(
        selectedDays: {DateTime.monday},
        onChanged: null,
        locale: Locale('ko'),
      ),
    );
    check(t, '월', 13, FontWeight.w400);
    t.view.physicalSize = const Size(1536, 2340);
    await t.pumpAndSettle();
    check(t, '월', 15, FontWeight.w400);
  });

  testWidgets('Hex and RGB captions are heavier than their numeric values', (
    t,
  ) async {
    await open(t, const OneUiColorPicker(initialColor: Color(0xff3396ff)));
    for (final label in ['Hex', 'Red', 'Green', 'Blue']) {
      check(t, label, 12, FontWeight.w600);
    }
    for (final value in ['#3396FF', '51', '150', '255']) {
      check(t, value, 14, FontWeight.w400);
    }
  });

  testWidgets('Spectrum percentage uses the same size as RGB values', (
    t,
  ) async {
    await open(
      t,
      const OneUiColorPicker(
        initialColor: Color(0xff3396ff),
        initialMode: OneUiColorPickerMode.spectrum,
      ),
    );
    check(t, '100 %', 14, FontWeight.w400);
  });

  testWidgets('Menu captions remain distinct from their main labels', (
    t,
  ) async {
    await open(
      t,
      const OneUiDropdownMenu(
        items: [OneUiMenuItem(value: 1, label: 'Move', subtitle: 'Folder')],
        footerActions: [OneUiMenuItem(value: 2, label: 'More')],
      ),
    );
    check(t, 'Move', 16, FontWeight.w400);
    check(t, 'Folder', 12, FontWeight.w400);
    check(t, 'More', 12, FontWeight.w400);
    await open(
      t,
      const OneUiPopoutMenu(
        gridItems: [OneUiMenuItem(value: 1, label: 'Share', subtitle: 'Link')],
        listItems: [OneUiMenuItem(value: 2, label: 'Edit')],
      ),
    );
    check(t, 'Share', 12, FontWeight.w400);
    check(t, 'Link', 12, FontWeight.w400);
    check(t, 'Edit', 16, FontWeight.w400);
  });

  testWidgets(
    'Standard, filter and multi-choice dialogs share description sizes',
    (t) async {
      const rows = [
        OneUiSelectionOption(value: 1, label: 'Item', subtitle: 'Detail'),
      ];
      for (final dialog in const [
        OneUiSelectionDialog(title: 'Title', options: rows),
        OneUiSelectionDialog.menu(title: 'Title', options: rows),
        OneUiSelectionDialog(title: 'Title', options: rows, confirmLabel: 'OK'),
        OneUiMultiChoiceDialog(
          title: 'Title',
          options: rows,
          confirmLabel: 'OK',
        ),
      ]) {
        await open(t, dialog);
        check(t, 'Title', 17, FontWeight.w600);
        check(t, 'Item', 17, FontWeight.w400);
        check(t, 'Detail', 13, FontWeight.w400);
      }
    },
  );

  testWidgets(
    'Default dialogs, drop-downs, toast and chooser keep separate roles',
    (t) async {
      await open(t, const OneUiDialog(title: 'Title', description: 'Body'));
      check(t, 'Title', 17, FontWeight.w600);
      check(t, 'Body', 14, FontWeight.w400);
      await open(
        t,
        const OneUiDropdownMenu(
          items: [OneUiMenuItem(value: 1, label: 'Menu')],
        ),
      );
      check(t, 'Menu', 16, FontWeight.w400);
      await open(
        t,
        OneUiToast(
          message: 'Saved',
          actionLabel: 'Undo',
          onActionPressed: () {},
        ),
      );
      check(t, 'Saved', 14, FontWeight.w400);
      check(t, 'Undo', 13, FontWeight.w700);
      await open(
        t,
        const OneUiToast(message: 'Saved', style: OneUiToastStyle.system),
      );
      check(t, 'Saved', 14, FontWeight.w400);
      await open(
        t,
        const OneUiBottomSheet(
          style: OneUiBottomSheetStyle.chooser,
          title: 'Share',
          child: Text('App'),
        ),
      );
      check(t, 'Share', 19, FontWeight.w600);
      check(t, 'App', 12, FontWeight.w400);
    },
  );
}
