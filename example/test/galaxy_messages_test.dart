import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_communication.dart';

Finder _icon(String label) =>
    find.byWidgetPredicate((w) => w is OneUiIconButton && w.tooltip == label);
Finder _tab(String label) => find.byWidgetPredicate(
  (w) => w is OneUiTappable && w.semanticsLabel == label,
);
Finder _row(String name) => find.widgetWithText(OneUiConversationTile, name);

Future<void> _open(WidgetTester tester) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(const OneUiApp(home: GalaxyMessagesDemo()));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _more(WidgetTester tester, String label) async {
  await _tap(tester, _icon('더보기'));
  await _tap(tester, find.text(label));
}

Future<void> _choose(WidgetTester tester, String label, String confirm) async {
  await _tap(
    tester,
    find.descendant(
      of: find.byType(OneUiMultiChoiceDialog<String>),
      matching: find.text(label),
    ),
  );
  await _tap(tester, find.text(confirm));
}

void main() {
  testWidgets('the sample inbox scrolls beyond the pinned paired toolbar', (
    tester,
  ) async {
    tester.view.viewPadding = const FakeViewPadding(top: 103, bottom: 42);
    addTearDown(tester.view.resetViewPadding);
    tester.view.padding = const FakeViewPadding(top: 103, bottom: 42);
    addTearDown(tester.view.resetPadding);
    await _open(tester);
    final glass = find.descendant(
      of: find.byType(OneUiSliverAppBar),
      matching: find.byType(OneUiBlurSurface),
    );
    void checkTint(bool visible) {
      expect(glass, findsNWidgets(2));
      for (final surface in tester.widgetList<OneUiBlurSurface>(glass)) {
        expect(surface.color!.a > 0, visible);
      }
    }

    checkTint(false);
    expect(find.bySemanticsLabel('채팅 플러스'), findsOneWidget);
    final inbox = find.byType(CustomScrollView);
    await tester.drag(inbox, const Offset(0, -330));
    await tester.pumpAndSettle();
    checkTint(true);
    final tabs = _tab('전체');
    final pinned = tester.getRect(tabs);
    expect(pinned.top, closeTo(145 / 3, .01));
    expect(pinned.height, closeTo(40, .001));
    expect(tester.getCenter(_icon('더보기')).dy, pinned.center.dy);
    for (final (label, data, shift) in [
      ('대화 필터', OneUiIcons.conversationFilter, 0.0),
      ('대화 검색', OneUiIcons.toolbarSearch, 0.0),
      ('더보기', OneUiIcons.toolbarMore, -4.4),
    ]) {
      final button = _icon(label);
      final glyph = find.descendant(
        of: button,
        matching: find.byWidgetPredicate(
          (w) => w is OneUiIcon && w.icon == data,
        ),
      );
      expect(tester.getSize(button), const Size.square(40));
      expect(tester.getSize(glyph), const Size.square(24));
      expect(
        tester.getCenter(glyph).dx,
        closeTo(tester.getCenter(button).dx + shift, .001),
      );
    }
    await tester.drag(inbox, const Offset(0, -120));
    await tester.pumpAndSettle();
    expect(tester.getRect(tabs), pinned);
    expect(tabs.hitTestable(), findsOneWidget);
    await tester.tap(tabs);
    await tester.pumpAndSettle();
    expect(_tab('전체').hitTestable(), findsOneWidget);
  });

  testWidgets('the pinned strip scrolls independently to the friends list', (
    tester,
  ) async {
    await _open(tester);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -370));
    await tester.pumpAndSettle();
    final strip = find.byType(OneUiTopNavBar);
    final pinned = tester.getRect(strip);
    await tester.drag(strip, const Offset(-180, 0));
    await tester.pumpAndSettle();
    expect(tester.getRect(strip), pinned);
    await _tap(tester, _tab('친구'));
    expect(_row('가람'), findsOneWidget);
    expect(_row('나래'), findsOneWidget);
    expect(_row('디자인 팀'), findsNothing);
    await _tap(tester, _tab('전체'));
    expect(_row('디자인 팀'), findsOneWidget);
  });

  testWidgets('notice badges follow the visible SIM and read state', (
    tester,
  ) async {
    await _open(tester);
    final indicators = find.descendant(
      of: find.byType(OneUiTopNavBar),
      matching: find.byType(OneUiBadge),
    );
    expect(indicators, findsNWidgets(2));
    expect(
      tester.widget<OneUiBadge>(indicators.first).backgroundColor,
      const Color(0xFFE65B17),
    );
    await _tap(tester, _tab('안내 문자'));
    expect(_row('시립 도서관'), findsOneWidget);
    expect(_row('한강 문화센터'), findsOneWidget);
    expect(_row('디자인 팀'), findsNothing);
    await _tap(tester, _icon('대화 필터'));
    await _tap(tester, find.text('SIM 2'));
    await _tap(tester, find.text('확인'));
    expect(_row('시립 도서관'), findsNothing);
    expect(_row('한강 문화센터'), findsOneWidget);
    await _tap(tester, _row('한강 문화센터'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(indicators, findsOneWidget);
    await _tap(tester, _tab('미확인'));
    expect(_row('귤빛 책방'), findsOneWidget);
    expect(_row('한강 문화센터'), findsNothing);
    await _tap(tester, _row('귤빛 책방'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(indicators, findsNothing);
    expect(find.text('읽지 않은 대화가 없어요.'), findsOneWidget);
  });

  testWidgets(
    'S25 four-day conversation preserves all seven bubble positions',
    (tester) async {
      tester.view.viewPadding = const FakeViewPadding(top: 103, bottom: 42);
      addTearDown(tester.view.resetViewPadding);
      tester.view.padding = const FakeViewPadding(top: 103, bottom: 42);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewInsets);
      await _open(tester);
      await _tap(tester, _row('가람'));
      Rect bubbleAt(String time) {
        final row = find.widgetWithText(OneUiMessageBubble, time);
        final fill = find.descendant(
          of: row,
          matching: find.byType(DecoratedBox),
        );
        return tester.getRect(fill);
      }

      // Reference edges normalized to 1080x2340, before the XML toolbar
      // height correction from 64 dp to 63 dp.
      const bounds = [
        ('19:08', 454, 598),
        ('13:25', 769, 913),
        ('13:26', 967, 1111),
        ('13:46', 1165, 1309),
        ('19:32', 1480, 1624),
        ('09:12', 1795, 1939),
        ('09:15', 1993, 2089),
      ];
      void checkPositions() {
        expect(find.byType(OneUiMessageDateSeparator), findsNWidgets(4));
        for (final (time, top, bottom) in bounds) {
          final bubble = bubbleAt(time);
          expect(bubble.top * 3, closeTo(top - 3, 1), reason: time);
          expect(bubble.bottom * 3, closeTo(bottom - 3, 1), reason: time);
        }
      }

      checkPositions();
      await tester.tap(find.byType(EditableText));
      tester.view.viewInsets = const FakeViewPadding(bottom: 1026);
      await tester.pumpAndSettle();
      expect(bubbleAt('09:15').bottom * 3, closeTo(1080, 1));
      expect(
        bubbleAt('09:15').top - bubbleAt('09:12').bottom,
        closeTo(18, .01),
      );
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      checkPositions();
    },
  );

  testWidgets(
    'replying preserves day breaks and original groups after reopening',
    (tester) async {
      await _open(tester);
      await _tap(tester, _row('가람'));
      final separators = find.byType(OneUiMessageDateSeparator);
      List<String> dates() => tester
          .widgetList<OneUiMessageDateSeparator>(separators)
          .map((w) => w.label)
          .toList();
      final before = dates();
      expect(before, hasLength(4));
      Future<void> send(String value) async {
        await tester.enterText(find.byType(EditableText), value);
        await tester.pumpAndSettle();
        await _tap(tester, _tab('보내기'));
      }

      await send('첫 답장');
      await tester.pump(const Duration(minutes: 2));
      await send('다음 답장');
      final after = dates();
      expect(after, containsAllInOrder(before));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await _tap(tester, _row('가람'));
      expect(dates(), after);
      for (final time in ['13:25', '13:26', '13:46', '09:15']) {
        expect(find.text(time), findsOneWidget);
      }
      for (final reply in ['첫 답장', '다음 답장']) {
        final row = tester.widget<OneUiMessageBubble>(
          find.widgetWithText(OneUiMessageBubble, reply),
        );
        expect(row.grouped, isFalse);
        expect(row.time, isNotNull);
      }
    },
  );

  testWidgets('open a thread, focus, reply locally and reopen from the inbox', (
    tester,
  ) async {
    tester.view.viewPadding = const FakeViewPadding(top: 103, bottom: 42);
    addTearDown(tester.view.resetViewPadding);
    tester.view.padding = const FakeViewPadding(top: 103, bottom: 42);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewInsets);
    await _open(tester);
    await _tap(tester, _row('디자인 팀'));
    final bar = find.byType(OneUiConversationBar);
    final composer = find.byType(OneUiMessageComposer);
    expect(tester.getBottomLeft(bar).dy * 3, closeTo(103 + 63 * 3, .01));
    expect(tester.getTopLeft(composer).dy * 3, 2166);
    expect(tester.getCenter(_tab('갤러리')) * 3, const Offset(108, 2253));
    expect(find.byType(OneUiMessageDateSeparator), findsOneWidget);
    expect(find.byType(OneUiMessageBubble), findsNWidgets(3));
    expect(find.text('샘플 대화'), findsNothing);
    expect(find.text('10:30'), findsOneWidget);
    final field = find.byType(EditableText);
    await tester.tap(field);
    tester.view.viewInsets = const FakeViewPadding(bottom: 1026);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(composer).dy * 3, 1314);
    expect(tester.getTopLeft(field).dx * 3, 192);
    expect(find.text('문자 메시지'), findsOneWidget);
    await tester.enterText(field, 'Hello');
    await tester.pumpAndSettle();
    expect(find.text('155/160'), findsOneWidget);
    expect(tester.getCenter(_tab('보내기')) * 3, const Offset(993, 1227));
    await tester.enterText(field, '안녕하세요\n다음 줄');
    await tester.pumpAndSettle();
    expect(tester.getSize(composer).height, greaterThan(68));
    await _tap(tester, _tab('보내기'));
    expect(tester.widget<EditableText>(field).controller.text, isEmpty);
    expect(find.byType(OneUiMessageBubble), findsNWidgets(4));
    tester.view.resetViewInsets();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('안녕하세요\n다음 줄'), findsOneWidget);
    await _tap(tester, _row('디자인 팀'));
    expect(find.text('안녕하세요\n다음 줄'), findsOneWidget);
  });

  testWidgets(
    'SIM filtering commits on confirmation and intersects search and unread',
    (tester) async {
      await _open(tester);
      final actions = [_icon('대화 필터'), _icon('대화 검색'), _icon('더보기')];
      for (final action in actions) {
        expect(tester.getSize(action), const Size.square(40));
      }
      expect(tester.getCenter(actions.first).dx, 250);
      expect(tester.getCenter(actions[1]).dx, 290);
      expect(tester.getCenter(actions.last).dx, closeTo(328, 2));
      await _tap(tester, _icon('대화 검색'));
      final bar = find.byType(OneUiSearchBar);
      expect(
        tester.widget<OneUiSearchBar>(bar).actionStyle,
        OneUiSearchActionStyle.messages,
      );
      expect(tester.getSize(bar), const Size(340, 52));
      expect(tester.getRect(bar).bottom, closeTo(772, .01));
      await tester.enterText(find.byType(EditableText), '모임');
      await tester.pumpAndSettle();
      await _tap(tester, _icon('대화 필터'));
      expect(find.text('전체 탭에 표시할 항목 선택'), findsOneWidget);
      expect(find.text('모든 SIM'), findsOneWidget);
      await _tap(tester, find.text('SIM 1'));
      await _tap(tester, find.text('취소'));
      expect(_row('독서 모임'), findsOneWidget);
      expect(_row('윤슬 모임'), findsOneWidget);
      await _tap(tester, _icon('대화 필터'));
      await _tap(tester, find.text('SIM 2'));
      await _tap(tester, find.text('확인'));
      expect(_row('독서 모임'), findsNothing);
      expect(_row('윤슬 모임'), findsOneWidget);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        '모임',
      );
      await _tap(tester, _icon('검색 닫기'));
      await _tap(tester, _tab('미확인'));
      expect(_row('귤빛 책방'), findsOneWidget);
      expect(_row('디자인 팀'), findsNothing);
      await _tap(tester, _icon('대화 필터'));
      expect(
        tester
            .widget<OneUiSelectionDialog<int>>(
              find.byType(OneUiSelectionDialog<int>),
            )
            .selectedValue,
        2,
      );
      await _tap(tester, find.text('모든 SIM'));
      await _tap(tester, find.text('확인'));
      expect(_row('디자인 팀'), findsOneWidget);
      expect(_row('가람'), findsNothing);
    },
  );

  testWidgets('Messages menu order and reversible deletion and blocking', (
    tester,
  ) async {
    await _open(tester);
    final trigger = tester.getCenter(_icon('더보기'));
    await tester.tap(_icon('더보기'));
    await tester.pumpAndSettle();
    final labels = ['삭제', '카테고리 편집', '별표 메시지', '차단된 메시지', '휴지통', '설정'];
    final offsets = labels
        .map((label) => tester.getCenter(find.text(label)).dy)
        .toList();
    expect(tester.getTopLeft(find.text('삭제')).dx, 624 / 3);
    for (var i = 0; i < offsets.length; i++) {
      expect(offsets[i], closeTo(trigger.dy + (136 * i - 4) / 3, 0.01));
    }
    await _tap(tester, find.text('삭제'));
    await _choose(tester, '가람', '삭제');
    expect(_row('가람'), findsNothing);
    await _more(tester, '휴지통');
    await _choose(tester, '가람', '복원');
    expect(_row('가람'), findsOneWidget);
    await tester.longPress(_row('가람'));
    await tester.pumpAndSettle();
    await _tap(tester, find.text('대화 차단'));
    expect(_row('가람'), findsNothing);
    await _more(tester, '차단된 메시지');
    await _choose(tester, '가람', '차단 해제');
    expect(_row('가람'), findsOneWidget);
  });

  testWidgets(
    'Messages group, starred conversation and preview setting work locally',
    (tester) async {
      await _open(tester);
      await _more(tester, '카테고리 편집');
      await _choose(tester, '가람', '저장');
      await _tap(tester, _tab('모임'));
      expect(_row('가람'), findsOneWidget);
      expect(_row('디자인 팀'), findsNothing);
      await tester.longPress(_row('가람'));
      await tester.pumpAndSettle();
      await _tap(tester, find.text('최근 메시지에 별표 추가'));
      await _more(tester, '별표 메시지');
      await _tap(tester, find.text('가람').last);
      expect(find.byType(OneUiMessageComposer), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await _more(tester, '설정');
      await _tap(tester, find.text('내용 숨기기'));
      expect(find.text('내용 숨김'), findsOneWidget);
      await _more(tester, '카테고리 편집');
      await _choose(tester, '가람', '저장');
      expect(_tab('모임'), findsNothing);
      expect(_row('디자인 팀'), findsOneWidget);
    },
  );
}
