import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_notes.dart';

Finder _action(String tooltip) => find.byWidgetPredicate(
  (widget) => widget is OneUiIconButton && widget.tooltip == tooltip,
);

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _launch(WidgetTester tester, {double scale = 1}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 780);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    OneUiApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: const GalaxyNotesDemo(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('title size follows wrapping while preserving editing state', (
    tester,
  ) async {
    await _launch(tester, scale: 1.65);
    await _tap(tester, find.bySemanticsLabel('노트 작성'));
    final title = find.byType(EditableText).first;
    EditableText field() => tester.widget<EditableText>(title);
    expect(tester.widget<Text>(find.text('제목')).style!.fontSize, 28);
    await tester.enterText(title, 'A');
    await tester.pumpAndSettle();
    expect(field().style.fontSize, 28);
    expect(field().style.fontWeight, FontWeight.w400);
    final controller = field().controller;
    final focus = field().focusNode;
    await tester.enterText(title, 'A\nB');
    await tester.pumpAndSettle();
    expect(field().style.fontSize, 28);
    await tester.enterText(title, 'A\nB\nC');
    await tester.pumpAndSettle();
    expect(field().style.fontSize, 20);
    expect(field().maxLines, 3);
    // The proportional Galaxy face fits twelve Latin A's in two lines. Use
    // a Korean title that wraps in both the system and test typefaces.
    await tester.enterText(title, '다음주회의일정과준비물다시확인하기');
    await tester.pumpAndSettle();
    expect(field().style.fontSize, 20);
    controller.selection = const TextSelection.collapsed(offset: 4);
    tester.view.physicalSize = const Size(800, 780);
    await tester.pumpAndSettle();
    expect(field().style.fontSize, 28);
    expect(field().controller, same(controller));
    expect(field().controller.selection.extentOffset, 4);
    expect(field().focusNode, same(focus));
    expect(focus.hasFocus, isTrue);
    tester.view.physicalSize = const Size(320, 780);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(field().style.fontSize, 20);
    expect(tester.takeException(), isNull);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).last)
          .focusNode
          .hasFocus,
      isTrue,
    );
  });

  testWidgets(
    'a note opens as an editable page and survives reading, color and keyboard changes',
    (tester) async {
      await _launch(tester, scale: 1.65);
      await _tap(tester, find.bySemanticsLabel('노트 작성'));
      final fields = find.byType(EditableText);
      expect(fields, findsNWidgets(2));
      expect(
        tester.widget<EditableText>(fields.first).controller.text,
        isEmpty,
      );
      expect(tester.widget<EditableText>(fields.last).controller.text, isEmpty);
      expect(tester.getRect(fields.first).top, lessThan(60));
      expect(tester.getRect(fields.last).top, lessThan(100));
      expect(tester.getRect(fields.last).height, greaterThan(500));
      await tester.tapAt(tester.getRect(fields.last).center);
      await tester.pump();
      expect(
        tester.widget<EditableText>(fields.last).focusNode.hasFocus,
        isTrue,
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();
      expect(tester.getRect(fields.last).bottom, lessThan(480));
      final body = List.generate(32, (i) => '메모 ${i + 1}').join('\n');
      await tester.enterText(fields.last, body);
      await tester.pumpAndSettle();
      await _tap(tester, _action('읽기 모드'));
      expect(tester.widget<EditableText>(fields.last).readOnly, isTrue);
      expect(tester.widget<EditableText>(fields.last).controller.text, body);
      expect(tester.testTextInput.isVisible, isFalse);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      final scroll = tester
          .state<ScrollableState>(
            find.descendant(of: fields.last, matching: find.byType(Scrollable)),
          )
          .position;
      expect(scroll.maxScrollExtent, greaterThan(100));
      final before = scroll.pixels;
      await tester.drag(fields.last, Offset(0, before < 100 ? -120 : 120));
      await tester.pumpAndSettle();
      expect((scroll.pixels - before).abs(), greaterThan(40));
      await _tap(tester, _action('편집 모드'));
      await _tap(tester, _action('표지 색상'));
      final palette = find.byType(OneUiSwatchPalette);
      final swatches = find.descendant(
        of: palette,
        matching: find.byType(OneUiTappable),
      );
      final chosen = tester.widget<OneUiSwatchPalette>(palette).colors.last;
      await _tap(tester, swatches.last);
      expect(tester.widget<OneUiIconButton>(_action('표지 색상')).color, chosen);
      await _tap(tester, find.text('저장'));
      await _tap(tester, find.text('제목 없는 노트'));
      expect(
        tester.widget<EditableText>(fields.first).controller.text,
        isEmpty,
      );
      expect(tester.widget<EditableText>(fields.last).controller.text, body);
      expect(tester.widget<OneUiIconButton>(_action('표지 색상')).color, chosen);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'undo and redo target the edited field and cancelling preserves the original note',
    (tester) async {
      await _launch(tester);
      await _tap(tester, find.text('산책 코스'));
      final title = find.byType(EditableText).first;
      await tester.enterText(title, '산책 2');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.enterText(title, '산책 3');
      await tester.pump(const Duration(milliseconds: 600));
      await _tap(tester, _action('실행 취소'));
      expect(tester.widget<EditableText>(title).controller.text, '산책 2');
      await _tap(tester, _action('다시 실행'));
      expect(tester.widget<EditableText>(title).controller.text, '산책 3');
      await _tap(tester, _action('편집 메뉴'));
      await _tap(tester, find.text('취소'));
      expect(find.text('산책 코스'), findsOneWidget);
      expect(find.text('산책 3'), findsNothing);
    },
  );

  testWidgets(
    'note search matches title and body and refreshes an edited result',
    (tester) async {
      await _launch(tester);
      await _tap(tester, _action('노트 검색'));
      final query = find.byType(EditableText);
      final bar = find.byType(OneUiSearchBar);
      expect(
        tester.widget<OneUiSearchBar>(bar).actionStyle,
        OneUiSearchActionStyle.notes,
      );
      expect(tester.getRect(bar), const Rect.fromLTWH(10, 718, 340, 52));
      await tester.enterText(query, ' 우유 ');
      await tester.pumpAndSettle();
      expect(find.text('주말 장보기'), findsOneWidget);
      expect(find.text('회의 메모'), findsNothing);
      await tester.enterText(query, '회의');
      await tester.pumpAndSettle();
      await _tap(tester, find.text('회의 메모'));
      await tester.enterText(find.byType(EditableText).first, '정리한 메모');
      await _tap(tester, find.text('저장'));
      expect(find.text('검색 결과가 없어요.'), findsOneWidget);
      await tester.enterText(query, '정리한');
      await tester.pumpAndSettle();
      expect(find.text('정리한 메모'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await _tap(tester, _action('노트 메뉴'));
      await _tap(tester, find.text('제목순'));
      final labels = tester
          .widgetList<OneUiListTile>(find.byType(OneUiListTile))
          .map((w) => w.title);
      expect(labels, ['산책 코스', '정리한 메모', '주말 장보기']);
    },
  );
}
