import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void main() {
  testWidgets(
    'autocomplete stays at its field and above the keyboard while scrolling',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 800);
      addTearDown(tester.view.reset);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      final focus = FocusNode();
      final controller = TextEditingController();
      addTearDown(focus.dispose);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        OneUiApp(
          home: OneUiScaffold(
            body: SingleChildScrollView(
              controller: scroll,
              child: Column(
                children: [
                  const SizedBox(height: 250),
                  OneUiAutocomplete<String>(
                    focusNode: focus,
                    controller: controller,
                    optionsBuilder: (_) =>
                        List.generate(12, (i) => 'Option $i'),
                  ),
                  const SizedBox(height: 1200),
                ],
              ),
            ),
          ),
        ),
      );
      final field = find.byType(EditableText);
      await tester.enterText(field, 'a');
      await tester.pumpAndSettle();
      final options = find.byType(OneUiBlurSurface);
      final anchor = find.byType(OneUiTextField);
      expect(
        tester.getTopLeft(options).dy,
        closeTo(tester.getBottomLeft(anchor).dy, 1),
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 400);
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(options).dy, lessThanOrEqualTo(400));
      expect(
        tester.getBottomLeft(options).dy,
        closeTo(tester.getTopLeft(anchor).dy, 1),
      );
      scroll.jumpTo(50);
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(options).dy,
        closeTo(tester.getTopLeft(anchor).dy, 1),
      );
      focus.unfocus();
      await tester.pumpAndSettle();
      expect(options, findsNothing);
    },
  );

  testWidgets(
    'the open RTL dropdown follows its field and dismisses offscreen',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 800);
      addTearDown(tester.view.reset);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        OneUiApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: OneUiScaffold(
              body: SingleChildScrollView(
                controller: scroll,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      const SizedBox(height: 180),
                      OneUiDropdownFormField<String>(
                        hintText: 'Choose',
                        items: const [
                          OneUiMenuItem(value: 'one', label: 'First'),
                          OneUiMenuItem(value: 'two', label: 'Second'),
                        ],
                      ),
                      const SizedBox(height: 1600),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Choose'));
      await tester.pumpAndSettle();
      final field = find.byType(OneUiDropdownFormField<String>);
      final menu = find.byType(OneUiDropdownMenu<String>);
      final before = tester.getRect(menu);
      final fieldBefore = tester.getRect(field);
      expect(before.top, closeTo(fieldBefore.bottom + 4, 1));
      scroll.jumpTo(64);
      await tester.pumpAndSettle();
      final after = tester.getRect(menu);
      expect(after.top, closeTo(before.top - 64, 1));
      expect(after.right, closeTo(tester.getRect(field).right, 1));
      tester.view.physicalSize = const Size(720, 480);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(menu).right,
        closeTo(tester.getRect(field).right, 1),
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(menu).bottom,
        closeTo(tester.getRect(field).top - 4, 1),
      );
      scroll.jumpTo(700);
      await tester.pumpAndSettle();
      expect(menu, findsNothing);
    },
  );

  testWidgets('removing the form field dismisses its own menu', (tester) async {
    final show = ValueNotifier(true);
    addTearDown(show.dispose);
    await tester.pumpWidget(
      OneUiApp(
        home: Center(
          child: ValueListenableBuilder<bool>(
            valueListenable: show,
            builder: (_, visible, _) => visible
                ? OneUiDropdownFormField<String>(
                    hintText: 'Open menu',
                    items: const [OneUiMenuItem(value: 'one', label: 'First')],
                  )
                : const Text('Field removed'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open menu'));
    await tester.pumpAndSettle();
    expect(find.byType(OneUiDropdownMenu<String>), findsOneWidget);
    show.value = false;
    await tester.pumpAndSettle();
    expect(find.byType(OneUiDropdownMenu<String>), findsNothing);
    expect(find.text('Field removed').hitTestable(), findsOneWidget);
  });

  testWidgets(
    'a highlighted option stays visible when the keyboard shrinks the list',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 800);
      addTearDown(tester.view.reset);
      final late = Completer<List<String>>();
      final selected = <String>[];
      await tester.pumpWidget(
        OneUiApp(
          home: OneUiScaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 160),
                  OneUiAutocomplete<String>(
                    optionsBuilder: (value) => value.text == 'late'
                        ? late.future
                        : List.generate(12, (i) => 'Choice $i'),
                    onSelected: selected.add,
                  ),
                  const SizedBox(height: 900),
                ],
              ),
            ),
          ),
        ),
      );
      final editor = find.byType(EditableText);
      await tester.enterText(editor, 'q');
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
      }
      expect(find.text('Choice 4').hitTestable(), findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 520);
      await tester.pumpAndSettle();
      expect(find.text('Choice 4').hitTestable(), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(selected, ['Choice 4']);
      await tester.enterText(editor, 'late');
      await tester.pump();
      tester.widget<EditableText>(editor).focusNode.unfocus();
      late.complete(['Delayed match']);
      await tester.pumpAndSettle();
      expect(find.text('Delayed match'), findsNothing);
    },
  );
}
