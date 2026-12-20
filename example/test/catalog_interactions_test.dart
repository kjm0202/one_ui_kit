import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/catalog/registry.dart';
import 'package:one_ui_kit_example/gallery_l10n.dart';

import 'catalog_test_support.dart';

void main() {
  testWidgets('Messages filter confirms the SIM and updates the list', (
    tester,
  ) async {
    await launch(
      tester,
      route: Sample.conversation.route,
      language: GalleryLanguage.ko,
    );
    expect(find.byType(OneUiConversationTile), findsNWidgets(2));
    final filter = find.byWidgetPredicate(
      (w) => w is OneUiIconButton && w.tooltip == '메시지 필터',
    );
    await tester.tap(filter);
    await tester.pumpAndSettle();
    await tester.tap(find.text('SIM 2'));
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    await tester.tap(filter);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<OneUiSelectionDialog<int>>(
            find.byType(OneUiSelectionDialog<int>),
          )
          .selectedValue,
      2,
    );
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();

    expect(find.byType(OneUiConversationTile), findsOneWidget);
    expect(find.text('프로젝트'), findsOneWidget);
    expect(code(tester), contains('프로젝트'));
    expect(code(tester), isNot(contains('디자인 팀')));
  });

  testWidgets('Calendar swatches can be saved and reverted', (tester) async {
    await launch(tester, route: Sample.color.route);
    await tap(tester, find.text('Calendar palette'));
    final palette = find.byType(OneUiSwatchPalette);
    final colors = OneUiSwatchPalette.calendarColors;
    final options = find.descendant(
      of: palette,
      matching: find.byType(OneUiTappable),
    );
    await tester.tap(options.at(1));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Save'));
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tester.tap(options.last);
    await tester.pumpAndSettle();
    await tap(tester, find.text('Cancel'));
    expect(tester.widget<OneUiSwatchPalette>(palette).value, colors[1]);
  });

  testWidgets('Four-dot preview restores the last known progress', (
    tester,
  ) async {
    await launch(tester, route: Sample.progress.route);
    final row = find.widgetWithText(OneUiListTile, 'Indeterminate animation');
    final circle = find.byType(OneUiCircularProgressIndicator);
    final bar = find.byType(OneUiLinearProgressIndicator);
    final slider = find.byType(OneUiSlider);
    expect(tester.widget<OneUiCircularProgressIndicator>(circle).value, .45);
    await tester.tap(find.text('Indeterminate animation'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.widget<OneUiCircularProgressIndicator>(circle).value, isNull);
    expect(tester.widget<OneUiLinearProgressIndicator>(bar).value, isNull);
    expect(tester.widget<OneUiSlider>(slider).onChanged, isNull);
    expect(find.text('Loading…'), findsOneWidget);
    expect(find.text('45%'), findsNothing);
    expect(find.semantics.byValue('45%'), findsNothing);
    expect(find.semantics.byLabel('Circular progress'), findsOneWidget);
    expect(find.semantics.byLabel('Linear progress'), findsOneWidget);
    await tester.tap(
      find.descendant(of: row, matching: find.byType(OneUiSwitch)),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<OneUiCircularProgressIndicator>(circle).value, .45);
    expect(tester.widget<OneUiLinearProgressIndicator>(bar).value, .45);
    expect(tester.widget<OneUiSlider>(slider).onChanged, isNotNull);
    expect(find.text('45%'), findsOneWidget);
    expect(find.semantics.byValue('45%'), findsWidgets);
  });

  testWidgets('Dialog actions, color picker and toast open', (tester) async {
    await launch(tester, route: Sample.dialog.route);
    await tap(tester, keyed('open-dialog'));
    expect(find.text('Save changes?'), findsOneWidget);
    final dialog = find.byType(OneUiDialog);
    final neutral = OneUiTheme.of(tester.element(dialog)).colorScheme.onSurface;
    for (final label in ['Cancel', 'Save']) {
      final action = find.descendant(of: dialog, matching: find.text(label));
      expect(tester.widget<Text>(action).style?.color, neutral);
    }
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await launch(tester, route: Sample.color.route);
    await tap(tester, find.text('Choose color'));
    expect(find.byType(OneUiColorPicker), findsOneWidget);
    final swatch = find.byKey(const ValueKey('one-ui-swatch-0'));
    await tester.ensureVisible(swatch);
    await tester.tap(swatch);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Apply'));
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(find.byType(OneUiColorPicker), findsNothing);
    expect(find.text('#FFFFFF'), findsOneWidget);
    await launch(tester, route: Sample.toast.route);
    final toast = find.text('Show toast');
    await tester.tap(toast);
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Hello from One UI!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Gallery choice persists and long dialogs keep actions reachable',
    (tester) async {
      await launch(tester, route: Sample.dialog.route);
      await tap(tester, find.text('Select'));
      await tap(tester, keyed('open-dialog'));
      final selection = find.byType(OneUiSelectionDialog<int>);
      expect(selection, findsOneWidget);
      await tap(tester, find.text('3 albums'));
      await tap(tester, find.text('OK'));
      expect(code(tester), contains('selectedValue: 3'));
      await tap(tester, keyed('open-dialog'));
      expect(
        tester.widget<OneUiSelectionDialog<int>>(selection).selectedValue,
        3,
      );
      await tap(tester, find.text('Cancel'));
      await tap(tester, find.text('Confirm'));
      await tap(tester, find.text('Scrollable content'));
      await tap(tester, keyed('open-dialog'));
      final close = find.text('Cancel').hitTestable();
      final before = tester.getRect(close);
      await tester.drag(find.text('Save changes?'), const Offset(0, -380));
      await tester.pumpAndSettle();
      expect(find.text('Save changes?').hitTestable(), findsNothing);
      expect(tester.getRect(close), before);
      await tap(tester, close);
    },
  );

  testWidgets('Input and multi-choice commit only confirmed results', (
    tester,
  ) async {
    await launch(tester, route: Sample.dialog.route);
    await tap(tester, find.text('Input'));
    await tap(tester, keyed('open-dialog'));
    const name = r'여행 "앨범" $5';
    await tester.enterText(find.byType(EditableText), name);
    await tester.pumpAndSettle();
    await tap(tester, find.text('OK'));
    expect(find.text(name), findsOneWidget);
    expect(code(tester), contains(r'여행 \"앨범\" \$5'));
    await tap(tester, find.text('Multiple'));
    await tap(tester, keyed('open-dialog'));
    await tap(tester, find.text('Screenshots'));
    await tap(tester, find.text('Cancel'));
    expect(code(tester), contains('<int>{0, 1}'));
    await tap(tester, keyed('open-dialog'));
    await tap(tester, find.text('Screenshots'));
    await tap(tester, find.text('OK'));
    expect(code(tester), contains('<int>{0, 1, 2}'));
  });

  testWidgets('Dropdown, pop-out, chooser and time picker return results', (
    tester,
  ) async {
    Future<void> open(Sample sample, String label) async {
      await launch(tester, size: const Size(390, 844), route: sample.route);
      await tap(tester, find.text(label));
    }

    Future<void> finishToast() async {
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    }

    await open(Sample.sheet, 'Open sheet');
    expect(find.byType(OneUiBottomSheet), findsOneWidget);
    final chooser = tester.widget<OneUiBottomSheet>(
      find.byType(OneUiBottomSheet),
    );
    expect(chooser.style, OneUiBottomSheetStyle.chooser);
    expect(chooser.showDragHandle, isFalse);
    expect(
      find.descendant(
        of: find.byType(OneUiBottomSheet),
        matching: find.byType(OneUiAppIcon),
      ),
      findsNWidgets(3),
    );
    expect(find.text('Nearby share'), findsOneWidget);
    expect(find.text('Messages'), findsOneWidget);
    for (final label in ['Nearby share', 'Messages', 'Copy link']) {
      final text = find.text(label);
      final context = tester.element(text);
      final style = DefaultTextStyle.of(context);
      expect(style.style.fontSize, 12);
      expect(style.style.color, OneUiTheme.of(context).colorScheme.onSurface);
      expect(style.textAlign, TextAlign.center);
      expect(tester.getSemantics(text).label, label);
    }
    await tester.tap(find.text('Copy link'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.widgetWithText(OneUiToast, 'Copy link'), findsOneWidget);
    await finishToast();
    await open(Sample.dropdown, 'Open dropdown');
    expect(find.byType(OneUiDropdownMenu<String>), findsOneWidget);
    await tester.tap(find.text('Edit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.widgetWithText(OneUiToast, 'Edit'), findsOneWidget);
    await finishToast();
    await open(Sample.popout, 'Open menu');
    expect(find.byType(OneUiPopoutMenu<String>), findsOneWidget);
    await tester.tap(find.text('Camera'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.widgetWithText(OneUiToast, 'Camera'), findsOneWidget);
    await finishToast();
    await open(Sample.time, 'Choose a time');
    expect(find.byType(OneUiTimePicker), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('one-ui-hour-wheel-false')),
      const Offset(0, -80),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(OneUiTimePicker), findsNothing);
    expect(find.text('9:30 AM'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
