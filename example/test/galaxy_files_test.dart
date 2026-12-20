import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_media.dart';

Finder _button(String label) => find.byWidgetPredicate(
  (w) => w is OneUiTappable && w.semanticsLabel == label,
);
Finder _row(String label) =>
    find.byWidgetPredicate((w) => w is OneUiListTile && w.title == label);

Future<void> _launch(
  WidgetTester tester, {
  Size size = const Size(360, 780),
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = Size(size.width * 3, size.height * 3);
  tester.view.padding = const FakeViewPadding(top: 103);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetPadding);
  await tester.pump(
    DateTime.utc(
      2026,
      12,
      12,
      9,
    ).difference(tester.binding.clock.now().toUtc()),
  );
  await tester.pumpWidget(const OneUiApp(home: GalaxyFilesDemo()));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder.hitTestable());
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('search options control the lifetime of new local history', (
    tester,
  ) async {
    await _launch(tester);
    await _tap(tester, _button('검색'));
    expect(find.text('무엇을 찾고 있나요?'), findsOneWidget);
    expect(tester.getSize(find.byType(OneUiSearchBar)), const Size(340, 52));

    Future<void> remember(String option) async {
      await _tap(tester, _button('더보기'));
      await _tap(tester, find.text('검색 설정'));
      await _tap(tester, find.text(option));
      await _tap(tester, find.text('완료'));
    }

    await remember('사용 안 함');
    expect(find.text('최근 검색어'), findsNothing);
    await tester.enterText(find.byType(EditableText), 'PDF');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(_row('회의록.pdf'), findsOneWidget);
    await _back(tester);
    await _tap(tester, _button('검색'));
    expect(find.text('최근 검색어'), findsNothing);
    await remember('사용');
    expect(find.text('최근 검색어가 없어요.'), findsOneWidget);
    expect(find.text('PDF'), findsNothing);
  });

  testWidgets(
    'Typing, submitting, opening details, and returning keep the same search',
    (tester) async {
      await _launch(tester);
      await _tap(tester, _button('검색'));
      expect(find.text('PDF 문서'), findsOneWidget);
      expect(find.text('최근 검색어가 없어요.'), findsOneWidget);
      expect(_row('회의록.pdf'), findsNothing);
      final editor = find.byType(EditableText);
      expect(tester.widget<EditableText>(editor).focusNode.hasFocus, isTrue);
      await tester.enterText(editor, 'PDF');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(_row('회의록.pdf'), findsOneWidget);
      expect(_row('제주 해안.jpg'), findsNothing);
      await _tap(tester, _row('회의록.pdf'));
      expect(find.text('480 KB'), findsOneWidget);
      await _back(tester);
      expect(tester.widget<EditableText>(editor).controller.text, 'PDF');
      expect(tester.testTextInput.isVisible, isFalse);
      await _back(tester);
      expect(find.byType(OneUiCollapsedSearch), findsOneWidget);
      await _tap(tester, _button('검색'));
      expect(find.text('PDF'), findsOneWidget);
      await _tap(tester, find.text('PDF'));
      expect(_row('회의록.pdf'), findsOneWidget);
      await _back(tester);
      await _tap(tester, _button('검색'));
      await _tap(tester, _button('PDF 검색어 삭제'));
      expect(find.text('최근 검색어가 없어요.'), findsOneWidget);
    },
  );

  testWidgets(
    'Time, multiple file types and filename filters combine and can be cleared',
    (tester) async {
      await _launch(tester);
      await _tap(tester, _button('검색'));
      await _tap(tester, find.text('필터'));
      await _tap(tester, find.text('설치 파일'));
      expect(find.text('일치하는 파일이 없어요.'), findsOneWidget);
      await _tap(tester, find.text('설치 파일'));
      await _tap(tester, find.text('문서'));
      expect(_row('회의록.pdf'), findsOneWidget);
      expect(_row('여행 일정.txt'), findsOneWidget);
      expect(_row('산책 기록.mp4'), findsNothing);
      await _tap(tester, find.text('동영상'));
      expect(_row('산책 기록.mp4'), findsOneWidget);
      await _tap(tester, find.text('지난 7일'));
      expect(_row('여행 일정.txt'), findsNothing);
      expect(_row('회의록.pdf'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), '산책');
      await tester.pumpAndSettle();
      expect(_row('산책 기록.mp4'), findsOneWidget);
      expect(_row('회의록.pdf'), findsNothing);
      await _tap(tester, find.text('어제'));
      expect(find.text('일치하는 파일이 없어요.'), findsOneWidget);
      await _tap(tester, find.text('어제'));
      expect(_row('산책 기록.mp4'), findsOneWidget);
      await _tap(tester, _row('산책 기록.mp4'));
      await _back(tester);
      expect(
        tester
            .widget<OneUiChip>(find.widgetWithText(OneUiChip, '동영상'))
            .selected,
        isTrue,
      );
    },
  );

  testWidgets(
    'Suggestion and recent-file buttons open the correct local file on a short display',
    (tester) async {
      await _launch(tester, size: const Size(288, 480));
      await _tap(tester, _button('검색'));
      await _tap(tester, find.text('ZIP 압축 파일'));
      expect(_row('프로젝트 예시.zip'), findsOneWidget);
      await _tap(tester, _row('프로젝트 예시.zip'));
      await _back(tester);
      await _back(tester);
      await _tap(tester, _button('최근 파일 모두 보기'));
      final results = tester.widgetList<OneUiListTile>(
        find.byType(OneUiListTile),
      );
      expect(results.first.title, '프로젝트 예시.zip');
      await _tap(tester, _row('프로젝트 예시.zip'));
      expect(find.text('9.1 MB'), findsOneWidget);
      await _back(tester);
      await _back(tester);
      await _tap(tester, _button('검색'));
      expect(find.text('.zip'), findsOneWidget);
      await _tap(tester, find.text('모두 삭제'));
      expect(find.text('최근 검색어가 없어요.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'The active editor follows the IME and a live result returns with the keyboard dismissed',
    (tester) async {
      await _launch(tester, size: const Size(288, 520));
      await _tap(tester, _button('검색'));
      tester.view.viewInsets = const FakeViewPadding(bottom: 600);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(find.byType(OneUiSearchBar)).dy,
        closeTo(310, .01),
      );
      await tester.enterText(find.byType(EditableText), '.pdf');
      await tester.pump();
      await _tap(tester, _row('회의록.pdf'));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await _back(tester);
      final editor = tester.widget<EditableText>(find.byType(EditableText));
      expect(editor.controller.text, '.pdf');
      expect(editor.focusNode.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
      await _back(tester);
      expect(find.byType(OneUiCollapsedSearch), findsOneWidget);
    },
  );
}
