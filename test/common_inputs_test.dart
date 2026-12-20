import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _host(Widget child, {TextDirection direction = TextDirection.ltr}) =>
    OneUiApp(
      home: Directionality(
        textDirection: direction,
        child: OneUiScaffold(
          body: Center(child: SizedBox(width: 320, child: child)),
        ),
      ),
    );

void main() {
  testWidgets('text and dropdown fields validate, save, and reset', (
    tester,
  ) async {
    final form = GlobalKey<FormState>();
    final editor = TextEditingController(text: 'Initial');
    addTearDown(editor.dispose);
    final saved = <String?>[];
    const items = [
      OneUiMenuItem(value: 'work', label: 'Work'),
      OneUiMenuItem(value: 'home', label: 'Home'),
      OneUiMenuItem(value: 'disabled', label: 'Unavailable', enabled: false),
    ];
    await tester.pumpWidget(
      _host(
        Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              OneUiTextFormField(
                controller: editor,
                label: 'Name',
                validator: (value) => value!.isEmpty ? 'Enter a name' : null,
                onSaved: saved.add,
              ),
              OneUiDropdownFormField<String>(
                items: items,
                label: 'Type',
                initialValue: 'work',
                validator: (value) => value == 'work' ? 'Select a home' : null,
                onSaved: saved.add,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(EditableText), '');
    expect(form.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Enter a name'), findsOneWidget);
    expect(find.text('Select a home'), findsOneWidget);

    editor.text = 'Edited outside the form';
    await tester.tap(find.text('Work'));
    await tester.pumpAndSettle();
    expect(find.byType(OneUiDropdownMenu<String>), findsOneWidget);
    await tester.tap(find.text('Unavailable'));
    await tester.pumpAndSettle();
    expect(find.byType(OneUiDropdownMenu<String>), findsOneWidget);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.byType(OneUiDropdownMenu<String>), findsNothing);
    expect(form.currentState!.validate(), isTrue);
    form.currentState!.save();
    expect(saved, ['Edited outside the form', 'home']);

    form.currentState!.reset();
    await tester.pumpAndSettle();
    expect(editor.text, 'Initial');
    expect(find.text('Work'), findsOneWidget);
  });

  testWidgets('autocomplete accepts keyboard and touch selections', (
    tester,
  ) async {
    final selected = <String>[];
    await tester.pumpWidget(
      _host(
        OneUiAutocomplete<String>(
          hintText: 'City',
          optionsBuilder: (value) => ['Seoul', 'Suwon', 'Busan'].where(
            (city) => city.toLowerCase().startsWith(value.text.toLowerCase()),
          ),
          onSelected: selected.add,
        ),
      ),
    );
    final field = find.byType(EditableText);
    await tester.enterText(field, 's');
    await tester.pumpAndSettle();
    expect(find.text('Seoul'), findsOneWidget);
    expect(find.text('Suwon'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(selected, ['Suwon']);
    expect(tester.widget<EditableText>(field).controller.text, 'Suwon');

    await tester.enterText(field, 'b');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Busan'));
    await tester.pumpAndSettle();
    expect(selected, ['Suwon', 'Busan']);
    expect(tester.widget<EditableText>(field).controller.text, 'Busan');

    await tester.enterText(field, 's');
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Seoul'), findsNothing);
  });

  testWidgets('autocomplete discards older asynchronous result sets', (
    tester,
  ) async {
    final older = Completer<Iterable<String>>();
    final newer = Completer<Iterable<String>>();
    await tester.pumpWidget(
      _host(
        OneUiAutocomplete<String>(
          optionsBuilder: (value) => switch (value.text) {
            'a' => older.future,
            'ab' => newer.future,
            _ => const <String>[],
          },
        ),
      ),
    );
    final field = find.byType(EditableText);
    await tester.enterText(field, 'a');
    await tester.pump();
    await tester.enterText(field, 'ab');
    await tester.pump();
    newer.complete(['Latest option']);
    await tester.pumpAndSettle();
    older.complete(['Older option']);
    await tester.pumpAndSettle();
    expect(find.text('Latest option'), findsOneWidget);
    expect(find.text('Older option'), findsNothing);
  });

  testWidgets('range handles support drag, keyboard and semantic labels', (
    tester,
  ) async {
    var values = const OneUiRangeValues(20, 80);
    final started = <OneUiRangeValues>[];
    final ended = <OneUiRangeValues>[];
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, update) => OneUiRangeSlider(
            values: values,
            min: 0,
            max: 100,
            divisions: 10,
            startSemanticLabel: 'Minimum',
            endSemanticLabel: 'Maximum',
            onChangeStart: started.add,
            onChangeEnd: ended.add,
            onChanged: (next) => update(() => values = next),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Minimum'), findsOneWidget);
    expect(find.bySemanticsLabel('Maximum'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(values, const OneUiRangeValues(30, 80));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(values, const OneUiRangeValues(30, 70));
    final slider = find.byType(OneUiRangeSlider);
    final bounds = tester.getRect(slider);
    await tester.dragFrom(
      Offset(bounds.left + 21 + (bounds.width - 42) * .3, bounds.center.dy),
      const Offset(220, 0),
    );
    await tester.pumpAndSettle();
    expect(values, const OneUiRangeValues(70, 70));
    expect(started.last, const OneUiRangeValues(30, 70));
    expect(ended.last, values);

    await tester.dragFrom(
      Offset(bounds.left + 21 + (bounds.width - 42) * .7, bounds.center.dy),
      const Offset(55, 0),
    );
    await tester.pumpAndSettle();
    expect(values, const OneUiRangeValues(70, 90));
  });

  testWidgets('trim track is 36dp high and displays caller content', (
    tester,
  ) async {
    const track = ValueKey('thumbnail-strip');
    await tester.pumpWidget(
      _host(
        const OneUiRangeSlider(
          values: OneUiRangeValues(.2, .8),
          style: OneUiRangeSliderStyle.trim,
          onChanged: null,
          track: SizedBox(key: track),
        ),
        direction: TextDirection.rtl,
      ),
    );
    expect(tester.getSize(find.byKey(track)).height, 36);
    final handles = find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.constraints?.minWidth == 16 &&
          widget.constraints?.minHeight == 36,
    );
    expect(handles, findsNWidgets(2));
    expect(
      tester.getCenter(find.bySemanticsLabel('Lower value')).dx,
      greaterThan(tester.getCenter(find.bySemanticsLabel('Upper value')).dx),
    );
  });
}
