import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_media.dart';

Future<void> _launch(WidgetTester tester, Widget page) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(OneUiApp(home: page));
  await tester.pumpAndSettle();
}

void _check(WidgetTester tester, String text, double size, FontWeight weight) {
  final rich = tester.widget<RichText>(
    find.descendant(of: find.text(text), matching: find.byType(RichText)),
  );
  expect(rich.text.style!.fontSize, size, reason: text);
  expect(rich.text.style!.fontWeight, weight, reason: text);
}

Future<void> _tapAction(WidgetTester tester, String name) async {
  await tester.tap(
    find.byWidgetPredicate(
      (w) => w is OneUiTappable && w.semanticsLabel == name,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Gallery tip, date and story roles follow their own layouts', (
    tester,
  ) async {
    await _launch(tester, const GalaxyPhotoDemo());
    _check(tester, '앨범 탭을 원하는 대로', 16, FontWeight.w600);
    _check(tester, '주요 앨범 선택', 15, FontWeight.w600);
    _check(tester, '주요 앨범', 14, FontWeight.w600);
    _check(tester, '모두 보기', 13, FontWeight.w600);
    _check(tester, '최근 항목', 13, FontWeight.w500);
    _check(tester, '즐겨찾기', 13, FontWeight.w500);
    final later = find.widgetWithText(OneUiButton, '나중에');
    expect(tester.getSize(later).height, closeTo(33, .01));
    await tester.tap(later);
    await tester.pumpAndSettle();
    expect(find.text('앨범 탭을 원하는 대로'), findsNothing);
    expect(find.text('주요 앨범'), findsOneWidget);
    expect(find.text('모두 보기'), findsOneWidget);
    await _tapAction(tester, '사진');
    _check(tester, '12월 7일', 14, FontWeight.w700);
    await _tapAction(tester, '컬렉션');
    _check(tester, '12월 첫째 주', 20, FontWeight.w600);
    _check(tester, '가을 산책', 13, FontWeight.w500);
  });

  testWidgets('My Files uses distinct category, search and filter styles', (
    tester,
  ) async {
    await _launch(tester, const GalaxyFilesDemo());
    _check(tester, '다운로드', 13, FontWeight.w600);
    _check(tester, '최근 파일', 14, FontWeight.w600);
    _check(tester, '내장 저장공간', 17, FontWeight.w400);
    _check(tester, '38% 사용 중', 13, FontWeight.w400);
    await _tapAction(tester, '검색');
    final overflow = find.byWidgetPredicate(
      (w) => w is OneUiIcon && w.icon == OneUiIcons.toolbarMore,
    );
    expect(tester.getSize(overflow), const Size.square(24));
    _check(tester, '이런 파일을 찾고 있나요?', 19, FontWeight.w600);
    _check(tester, 'PDF 문서', 13, FontWeight.w400);
    _check(tester, '필터', 17, FontWeight.w600);
    await tester.tap(find.text('필터'));
    await tester.pumpAndSettle();
    _check(tester, '시간', 13, FontWeight.w600);
    _check(tester, '지난 7일', 13, FontWeight.w400);
  });

  testWidgets('Notes keeps distinct compact list and grid captions', (
    tester,
  ) async {
    await _launch(tester, const GalaxyNotesDemo());
    _check(tester, '오늘', 14, FontWeight.w600);
    _check(tester, '회의 메모', 17, FontWeight.w600);
    await tester.tap(
      find.byWidgetPredicate(
        (widget) => widget is OneUiIconButton && widget.tooltip == '격자 보기',
      ),
    );
    await tester.pumpAndSettle();
    _check(tester, '회의 메모', 14, FontWeight.w600);
    _check(
      tester,
      '앱 화면 검토\n• 날짜 선택 흐름 확인\n• 라이트와 다크 테마 비교',
      12,
      FontWeight.w400,
    );
  });
}
