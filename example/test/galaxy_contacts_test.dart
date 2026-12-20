import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_communication.dart';

Finder _icon(String label) => find.byWidgetPredicate(
  (widget) => widget is OneUiIconButton && widget.tooltip == label,
);

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> _launch(WidgetTester tester) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.viewPadding = const FakeViewPadding(top: 103);
  tester.view.padding = const FakeViewPadding(top: 103);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const OneUiApp(home: GalaxyContactsDemo()));
  await tester.pumpAndSettle();
}

void _expectType(
  WidgetTester tester,
  String text,
  double size,
  FontWeight weight,
) {
  final rich = tester.widget<RichText>(
    find
        .descendant(of: find.text(text).first, matching: find.byType(RichText))
        .first,
  );
  expect(rich.text.style?.fontSize, size, reason: text);
  expect(rich.text.style?.fontWeight, weight, reason: text);
}

void main() {
  testWidgets('Contacts distinguish card names, members, counts and details', (
    tester,
  ) async {
    await _launch(tester);
    final group = find.byWidgetPredicate(
      (w) => w is OneUiIcon && w.icon.name == 'ic_group_person',
    );
    expect(tester.getSize(group), const Size.square(36 * 22 / 34));
    expect(tester.widget<OneUiIcon>(group).color, const Color(0xCCFFFFFF));
    final circle = find
        .ancestor(of: group, matching: find.byType(DecoratedBox))
        .first;
    expect(tester.getSize(circle), const Size.square(36));
    expect(
      (tester.widget<DecoratedBox>(circle).decoration as BoxDecoration).color,
      const Color(0xFFBCBCBC),
    );
    final card = tester.widget<PhysicalModel>(
      find
          .descendant(
            of: find.byKey(const ValueKey('galaxy-contact-favorites')),
            matching: find.byType(PhysicalModel),
          )
          .first,
    );
    expect(card.elevation, 4);
    expect(card.borderRadius, BorderRadius.circular(15));
    _expectType(tester, '내 프로필', 17, FontWeight.w400);
    _expectType(tester, '즐겨찾기', 13, FontWeight.w600);
    _expectType(tester, 'ㄱ', 13, FontWeight.w600);
    for (final name in ['내 프로필', '그룹', '가람']) {
      expect(tester.getTopLeft(find.text(name).last).dx, 78, reason: name);
    }
    _expectType(tester, '가람', 13, FontWeight.w500);
    _expectType(tester, '그룹', 17, FontWeight.w400);
    await _tap(tester, find.text('그룹'));
    _expectType(tester, '친구', 17, FontWeight.w400);
    _expectType(tester, '2', 13, FontWeight.w600);
    await _tap(tester, find.text('친구'));
    _expectType(tester, '나래', 17, FontWeight.w400);
    await _tap(tester, find.text('나래'));
    _expectType(tester, '나래', 29, FontWeight.w600);
    _expectType(tester, '휴대전화', 16, FontWeight.w600);
    _expectType(tester, '010-••••-0102', 16, FontWeight.w600);
    _expectType(tester, '그룹', 13, FontWeight.w400);
    _expectType(tester, '친구', 17, FontWeight.w400);
    _expectType(tester, '저장 위치', 17, FontWeight.w700);
  });

  testWidgets('Search and editor inputs keep user scaling', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _launch(tester);
    await _tap(tester, _icon('연락처 검색'));
    final fields = find.byType(EditableText);
    final search = tester.widget<EditableText>(fields);
    expect(search.style.fontSize, 17);
    expect(search.style.fontWeight, FontWeight.w600);
    expect(
      tester
          .state<EditableTextState>(fields)
          .renderEditable
          .textScaler
          .scale(17),
      closeTo(22.1, .01),
    );
    _expectType(tester, '나래', 17, FontWeight.w400);
    await tester.enterText(fields, '없음');
    await tester.pumpAndSettle();
    _expectType(tester, '일치하는 연락처가 없어요.', 17, FontWeight.w400);
    await _tap(tester, _icon('검색 닫기'));
    await _tap(tester, _icon('연락처 추가'));
    expect(fields, findsNWidgets(2));
    for (final field in tester.widgetList<EditableText>(fields)) {
      expect(field.style.fontSize, 17);
      expect(field.style.fontWeight, FontWeight.w400);
      expect(
        tester
            .state<EditableTextState>(find.byWidget(field))
            .renderEditable
            .textScaler
            .scale(17),
        closeTo(22.1, .01),
      );
    }
  });

  testWidgets(
    'The collapsed list keeps its place across search, details and keyboard changes',
    (tester) async {
      await _launch(tester);
      final list = find.byType(CustomScrollView);
      final position = tester
          .state<ScrollableState>(
            find.descendant(of: list, matching: find.byType(Scrollable)).first,
          )
          .position;
      await tester.drag(list, const Offset(0, -330));
      await tester.pumpAndSettle();
      final before = position.pixels;
      expect(before, greaterThanOrEqualTo(189));
      await tester.tap(_icon('연락처 검색'));
      await tester.pumpAndSettle();
      final input = find.byType(EditableText);
      expect(tester.widget<EditableText>(input).focusNode.hasFocus, isTrue);
      tester.view.viewInsets = const FakeViewPadding(bottom: 880);
      await tester.pumpAndSettle();
      // bottom_search_view centers 52dp inside a 70dp keyboard-aware frame.
      final search = find.byType(OneUiSearchBar);
      expect(
        tester.widget<OneUiSearchBar>(search).actionStyle,
        OneUiSearchActionStyle.contacts,
      );
      expect(tester.getSize(search), const Size(336, 52));
      expect(tester.getBottomLeft(search).dy, closeTo(780 - 880 / 3 - 9, .01));
      await tester.enterText(input, 'ㄴㄹ');
      await tester.pumpAndSettle();
      expect(find.text('한결'), findsNothing);
      await _tap(tester, find.text('나래'));
      expect(find.text('010-••••-0102'), findsOneWidget);
      await _tap(tester, _icon('메시지 작성'));
      expect(tester.widget<EditableText>(input.first).controller.text, '나래');
      await _back(tester);
      await _back(tester);
      expect(tester.widget<EditableText>(input).controller.text, 'ㄴㄹ');
      expect(tester.widget<EditableText>(input).focusNode.hasFocus, isTrue);
      await tester.enterText(input, '없는 이름');
      await tester.pumpAndSettle();
      expect(find.text('일치하는 연락처가 없어요.'), findsOneWidget);
      tester.view.resetViewInsets();
      await _tap(tester, _icon('검색 닫기'));
      expect(position.pixels, closeTo(before, .01));
      expect(input, findsNothing);
    },
  );

  testWidgets(
    'Groups link to their local members and detail favorites return to the list',
    (tester) async {
      await _launch(tester);
      final add = tester.getCenter(_icon('연락처 추가'));
      final search = tester.getCenter(_icon('연락처 검색'));
      final more = tester.getCenter(_icon('더보기'));
      expect(add.dy, search.dy);
      expect(search.dy, more.dy);
      expect(add.dx, lessThan(search.dx));
      expect(search.dx, lessThan(more.dx));
      await _tap(tester, find.text('그룹'));
      await _tap(tester, find.text('친구'));
      expect(find.text('다온'), findsOneWidget);
      expect(find.text('한결'), findsNothing);
      await _tap(tester, find.text('나래'));
      final favorite = find.byWidgetPredicate(
        (widget) => widget is OneUiButton && widget.semanticsLabel == '즐겨찾기 추가',
      );
      await _tap(tester, favorite);
      await _back(tester);
      await _back(tester);
      await _back(tester);
      final cards = find.byKey(const ValueKey('galaxy-contact-favorites'));
      expect(
        find.descendant(of: cards, matching: find.text('나래')),
        findsOneWidget,
      );
      await _tap(tester, find.descendant(of: cards, matching: find.text('나래')));
      await _tap(
        tester,
        find.byWidgetPredicate(
          (widget) =>
              widget is OneUiButton && widget.semanticsLabel == '즐겨찾기 해제',
        ),
      );
      await _back(tester);
      expect(
        find.descendant(of: cards, matching: find.text('나래')),
        findsNothing,
      );
      await _tap(tester, find.descendant(of: cards, matching: find.text('가람')));
      await _tap(
        tester,
        find.byWidgetPredicate(
          (widget) =>
              widget is OneUiButton && widget.semanticsLabel == '즐겨찾기 해제',
        ),
      );
      await _back(tester);
      final star = tester.widget<OneUiIcon>(
        find.byWidgetPredicate(
          (w) =>
              w is OneUiIcon && w.icon.name == 'ic_add_to_favorite_star_plus',
        ),
      );
      expect(star.size, 24);
      expect(star.icon.fillEvenOdd, isTrue);
      expect(star.color, const Color(0xFFFFFFFF));
      await _tap(tester, find.text('즐겨찾는 연락처 추가'));
      await _tap(tester, find.text('다온').last);
      expect(
        find.descendant(of: cards, matching: find.text('다온')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Four favorite cards wrap at three columns and keep their members in list view',
    (tester) async {
      await _launch(tester);
      await tester.tap(_icon('연락처 검색'));
      await tester.pumpAndSettle();
      final addFavorite = find.byWidgetPredicate(
        (w) => w is OneUiButton && w.semanticsLabel == '즐겨찾기 추가',
      );
      for (final name in ['나래', '다온', '한결']) {
        await _tap(tester, find.text(name));
        expect(
          tester.getCenter(find.text(name)).dx,
          lessThan(tester.getCenter(find.text(name.characters.first)).dx),
        );
        await _tap(tester, addFavorite);
        await _back(tester);
      }
      await _tap(tester, _icon('검색 닫기'));
      final cards = find.byKey(const ValueKey('galaxy-contact-favorites'));
      Offset center(String name) => tester.getCenter(
        find.descendant(of: cards, matching: find.text(name)),
      );
      expect(center('가람').dy, center('다온').dy);
      expect(center('가람').dx, closeTo(center('한결').dx, .01));
      expect(center('한결').dy, greaterThan(center('가람').dy));
      await _tap(tester, _icon('더보기'));
      await _tap(tester, find.text('즐겨찾기 목록으로 보기'));
      expect(cards, findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) => w is OneUiCardGroup && w.children.length == 4,
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'New local contacts appear in their initial section and can be found by number',
    (tester) async {
      await _launch(tester);
      await _tap(tester, _icon('연락처 추가'));
      final fields = find.byType(EditableText);
      await tester.enterText(fields.first, '초롱');
      await tester.enterText(fields.last, '010-0000-1004');
      await tester.pumpAndSettle();
      await _tap(tester, find.text('저장'));
      await tester.scrollUntilVisible(
        find.text('ㅊ'),
        130,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('초롱'), findsOneWidget);
      await tester.tap(_icon('연락처 검색'));
      await tester.pumpAndSettle();
      await tester.enterText(fields, '01000001004');
      await tester.pumpAndSettle();
      await _tap(tester, find.text('초롱'));
      expect(find.text('010-0000-1004'), findsOneWidget);
      await _back(tester);
      await _back(tester);
      await tester.tap(_icon('더보기'));
      await tester.pumpAndSettle();
      await _tap(tester, find.text('저장위치별 보기'));
      await _tap(tester, find.text('휴대전화'));
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 680));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<OneUiSliverAppBar>(find.byType(OneUiSliverAppBar))
            .subtitle,
        '휴대전화',
      );
    },
  );
}
