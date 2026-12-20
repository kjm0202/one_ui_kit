import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/gallery_l10n.dart';
import 'package:one_ui_kit_example/main.dart';
import 'package:one_ui_kit_example/pages/galaxy_connections_page.dart';
import 'package:one_ui_kit_example/pages/galaxy_hub_page.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_demo_index.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_screen.dart';

const _viewingApps = {'messages', 'notes', 'contacts', 'clock'};

const _apps = {
  'settings': '설정',
  'phone': '전화',
  'messages': '메시지',
  'health': 'Samsung Health',
  'notes': '모든 노트',
  'gallery': '갤러리',
  'my-files': '내 파일',
  'contacts': '연락처',
  'clock': '알람',
};

Finder _icon(String tooltip) => find.byWidgetPredicate(
  (widget) => widget is OneUiIconButton && widget.tooltip == tooltip,
);

Finder _tapTarget(String label) => find.byWidgetPredicate(
  (widget) => widget is OneUiTappable && widget.semanticsLabel == label,
);

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void _setViewport(WidgetTester tester) {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.viewPadding = const FakeViewPadding(top: 103);
  tester.view.padding = const FakeViewPadding(top: 103);
  addTearDown(tester.view.resetViewPadding);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetPadding);
}

Future<void> _launch(
  WidgetTester tester,
  Brightness brightness, {
  String? route,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  tester.binding.platformDispatcher.platformBrightnessTestValue = brightness;
  await tester.pumpWidget(
    OneUiGalleryApp(initialRoute: route, initialLanguage: GalleryLanguage.en),
  );
  await tester.pumpAndSettle();
}

void _expectRouteTitle(String title) {
  if (title == 'Samsung Health') {
    expect(find.bySemanticsLabel('삼성 헬스'), findsOneWidget);
    return;
  }
  final hiddenTitle = {'전화', '메시지', '갤러리', '알람'}.contains(title);
  expect(
    hiddenTitle
        ? find.byWidgetPredicate(
            (widget) => widget is GalaxyScreen && widget.title == title,
          )
        : find.text(title),
    findsWidgets,
  );
}

// The S25 reference coordinates include the status bar, but not the
// gallery's own return button above the demo on web and iOS.
double _returnBarHeight(WidgetTester tester) {
  final exit = find.byKey(const ValueKey('galaxy-demo-exit'));
  return exit.evaluate().isEmpty ? 0 : tester.getSize(exit).height;
}

void _expectMeasuredLayout(WidgetTester tester, String slug, Brightness theme) {
  final scaffold = tester.element(find.byType(OneUiScaffold).first);
  final colors = OneUiTheme.of(scaffold).colorScheme;
  final top = _returnBarHeight(tester);
  switch (slug) {
    case 'messages':
      final nameplate = find.bySemanticsLabel('채팅 플러스');
      expect(nameplate, findsOneWidget);
      expect(tester.getSize(nameplate), const Size(89, 39));
      final row = tester.getRect(find.byType(OneUiConversationTile).first);
      final selectedTab = tester.getRect(_tapTarget('전체'));
      expect(selectedTab.left, 14);
      expect(selectedTab.height, 40);
      expect(selectedTab.width, greaterThanOrEqualTo(56));
      expect(selectedTab.center.dy, closeTo(row.top - 30, .01));
      expect(_tapTarget('미확인'), findsOneWidget);
      expect(row.top - top, closeTo(863 / 3, 1));
      expect(row.left, 10);
      expect(row.width, 340);
    case 'contacts':
      final profile = find.byWidgetPredicate(
        (widget) => widget is OneUiListTile && widget.title == '내 프로필',
      );
      expect(tester.getRect(profile).top - top, closeTo(863 / 3, 1));
      expect(tester.getSize(profile).height, 53);
    case 'notes':
      final note = find.byWidgetPredicate(
        (widget) => widget is OneUiListTile && widget.title == '회의 메모',
      );
      expect(tester.getTopLeft(note).dy - top, closeTo(988 / 3, .01));
      expect(tester.getSize(note).height, 85);
      final tile = tester.widget<OneUiListTile>(note);
      expect(tile.borderRadius, BorderRadius.circular(16));
      final paper = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: note,
              matching: find.byWidgetPredicate(
                (w) =>
                    w is DecoratedBox &&
                    w.decoration is BoxDecoration &&
                    (w.decoration as BoxDecoration).border != null,
              ),
            )
            .first,
      );
      final border = (paper.decoration as BoxDecoration).border! as Border;
      expect(border.top.width, .5);
      expect(
        border.top.color,
        theme == Brightness.dark
            ? const Color(0xFF69696C)
            : const Color(0xFFC9C9CC),
      );
      expect(
        colors.background,
        theme == Brightness.dark
            ? const Color(0xFF010101)
            : const Color(0xFFFCFCFC),
      );
    case 'clock':
      final alarm = find
          .byWidgetPredicate(
            (widget) => widget is OneUiListTile && widget.minHeight == 114,
          )
          .first;
      expect(tester.getRect(alarm).top - top, closeTo(863 / 3, 1));
      expect(tester.getSize(alarm).height, 114);
    case 'my-files':
      final panels = find.byType(OneUiCard);
      expect(tester.getSize(panels.first), const Size(340, 200));
      final thumbnails = find.descendant(
        of: panels.at(1),
        matching: find.byWidgetPredicate(
          (w) =>
              w is OneUiTappable &&
              const {
                '제주 해안.jpg',
                '회의록.pdf',
                '산책 기록.mp4',
                '녹음 연습.m4a',
              }.contains(w.semanticsLabel),
        ),
      );
      expect(thumbnails, findsNWidgets(4));
      expect(
        find.descendant(of: panels.at(1), matching: _tapTarget('최근 파일 모두 보기')),
        findsOneWidget,
      );
      final search = find.byType(OneUiCollapsedSearch);
      final searchRect = tester.getRect(
        find.descendant(
          of: search,
          matching: find.byKey(const ValueKey('one-ui-collapsed-search-track')),
        ),
      );
      expect(searchRect.size, const Size(245, 53));
      expect(searchRect.left, closeTo(172 / 3, .34));
      expect(searchRect.top, closeTo(2150 / 3, .01));
      expect(find.text('검색'), findsOneWidget);
      final mic = find.descendant(
        of: search,
        matching: find.byWidgetPredicate(
          (w) => w is OneUiIcon && w.icon == OneUiIcons.searchHomeVoice,
        ),
      );
      expect(tester.getSize(mic), const Size.square(24));
      expect(
        tester.widget<OneUiIcon>(mic).color,
        theme == Brightness.dark
            ? const Color(0xFFFCFCFF)
            : const Color(0xFF252528),
      );
      expect(tester.getTopLeft(mic).dx, closeTo(785 / 3, .01));
      expect(tester.getTopLeft(mic).dy, closeTo(2193 / 3, .01));
    case 'gallery':
      final cover = find.byType(OneUiAlbumCard).first;
      final first = tester.getRect(cover);
      expect(first.size, const Size(165, 198));
      expect(first.left, 10);
      expect(
        tester.getTopLeft(find.byType(OneUiAlbumCard).at(1)),
        Offset(first.right + 10, first.top),
      );
      expect(
        tester.getTopLeft(find.byType(OneUiAlbumCard).at(2)),
        Offset(first.left, first.bottom + 10),
      );
      final coverClip = tester.widget<ClipRRect>(
        find.descendant(of: cover, matching: find.byType(ClipRRect)).first,
      );
      // AlbumsViewHolderFactory.getGridRoundRadiusId selects the 12dp
      // album_view_corner_radius_grid_blur on the One UI 9 MX grid.
      expect(coverClip.borderRadius, BorderRadius.circular(12));
      final tip = tester.widget<OneUiContainer>(
        find.ancestor(
          of: find.text('앨범 탭을 원하는 대로'),
          matching: find.byType(OneUiContainer),
        ),
      );
      expect(tester.getSize(_icon('앨범 추가')), const Size.square(40));
      expect(tester.getSize(_icon('갤러리 검색')), const Size.square(40));
      final searchIcon = tester.widget<OneUiIconButton>(_icon('갤러리 검색'));
      expect(searchIcon.icon!.name, 'tw_ic_ab_search_mtrl');
      expect(searchIcon.icon!.viewBoxWidth, 72);
      expect(searchIcon.iconSize, 24);
      expect(
        searchIcon.color,
        theme == Brightness.dark
            ? const Color(0xFFFAFAFA)
            : const Color(0xFF252525),
      );
      expect(tester.getSize(_icon('갤러리 메뉴')), const Size.square(40));
      expect(
        tip.shape,
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      );
    case 'phone':
      final firstKey = find.byKey(const ValueKey('galaxy-dial-1'));
      expect(tester.getTopLeft(firstKey).dy, closeTo(311.3, 5));
      expect(colors.background, colors.containerBackground);
  }
}

void _expectSystemBarStyle(WidgetTester tester, Brightness theme) {
  final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
    find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
  );
  final icons = theme == Brightness.light ? Brightness.dark : Brightness.light;
  expect(region.value.statusBarIconBrightness, icons);
  expect(region.value.systemNavigationBarIconBrightness, icons);
  expect(region.value.statusBarColor, const Color(0x00000000));
  expect(region.value.systemNavigationBarColor, const Color(0x00000000));
}

void main() {
  testWidgets('The iOS return bar consumes the top inset exactly once', (
    tester,
  ) async {
    _setViewport(tester);
    addTearDown(
      tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
    );
    await _launch(
      tester,
      Brightness.light,
      route: '$galaxyDemoIndexRoute/clock',
    );
    final exit = find.byKey(const ValueKey('galaxy-demo-exit'));
    expect(tester.getTopLeft(exit).dy * 3, closeTo(103, .01));
    final toolbar = tester.widget<OneUiSliverAppBar>(
      find.byType(OneUiSliverAppBar),
    );
    // AppBarLayout applies 34% after subtracting the status bar, truncates
    // physical pixels, then excludes 4dp above the toolbar.
    expect(
      toolbar.expandedHeight * 3,
      closeTo((2340 - 103) * 34 ~/ 100 - 12, .01),
    );
    _expectMeasuredLayout(tester, 'clock', Brightness.light);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));
  testWidgets('Phone keeps local dial shortcuts, tab preference and search', (
    tester,
  ) async {
    _setViewport(tester);
    addTearDown(
      tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
    );
    await _launch(tester, Brightness.light, route: galaxyDemoIndexRoute);
    final phone = find.byKey(const ValueKey('galaxy-demo-phone'));
    await _tap(tester, phone);
    final launchPhone = find.byKey(const ValueKey('launch-phone'));
    await _tap(tester, launchPhone);
    await _tap(tester, _icon('더보기'));
    await _tap(tester, find.text('키패드 화면을 기본으로 사용'));
    await _tap(tester, _icon('더보기'));
    await _tap(tester, find.text('설정'));
    await _tap(tester, find.text('영문'));
    await _tap(tester, find.text('확인'));
    expect(find.text('ㄱㅋ'), findsNothing);
    final key = find.byKey(const ValueKey('galaxy-dial-4'));
    await tester.longPress(key);
    await tester.pumpAndSettle();
    await _tap(tester, find.text('나래'));
    await _tap(tester, _icon('연락처 검색'));
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isTrue,
    );
    await tester.enterText(find.byType(EditableText), '다온');
    await tester.pumpAndSettle();
    await _tap(tester, _tapTarget('최근기록'));
    await _tap(tester, _tapTarget('연락처'));
    expect(find.text('한결'), findsNothing);
    expect(find.text('검색 결과'), findsOneWidget);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      '다온',
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await _tap(tester, launchPhone);
    expect(key, findsOneWidget);
    expect(find.text('ㄱㅋ'), findsNothing);
    await tester.longPress(key);
    await tester.pumpAndSettle();
    expect(find.text('010-••••-0102'), findsOneWidget);
    await _tap(tester, _icon('더보기'));
    await _tap(tester, find.text('단축번호'));
    await _tap(tester, find.text('나래'));
    await _tap(tester, find.text('단축번호 해제'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('stopwatch laps stay still and time continues on a hidden tab', (
    tester,
  ) async {
    _setViewport(tester);
    addTearDown(
      tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
    );
    await _launch(
      tester,
      Brightness.light,
      route: '$galaxyDemoIndexRoute/clock',
    );
    await _tap(tester, _tapTarget('스톱워치'));
    await tester.tap(find.text('시작'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('00:00.12'), findsOneWidget);
    await tester.tap(find.text('랩'));
    await tester.pump();
    final lap = find.byKey(const ValueKey('lap-1'));
    final firstLap = tester.widget(lap);
    await tester.pump(const Duration(milliseconds: 800));
    expect(tester.widget(lap), same(firstLap));
    expect(find.text('00:00.92'), findsOneWidget);

    await tester.tap(_tapTarget('알람'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(_tapTarget('스톱워치'));
    await tester.pump();
    await tester.pump();
    expect(find.text('00:06.92'), findsOneWidget);
    await _tap(tester, find.text('중지'));
    // Split and overall times coincide on the first lap.
    expect(
      find.descendant(of: lap, matching: find.text('00:00.12')),
      findsNWidgets(2),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'simultaneous timer wheel changes count down on second boundaries',
    (tester) async {
      _setViewport(tester);
      addTearDown(
        tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
      );
      await _launch(
        tester,
        Brightness.light,
        route: '$galaxyDemoIndexRoute/clock',
      );
      await _tap(tester, _tapTarget('타이머'));
      void moveWheel(String label, int index) {
        final wheel = find.byWidgetPredicate(
          (w) => w is OneUiWheelPicker && w.semanticLabel == label,
        );
        final list = tester.widget<ListWheelScrollView>(
          find.descendant(
            of: wheel,
            matching: find.byType(ListWheelScrollView),
          ),
        );
        (list.controller! as FixedExtentScrollController).jumpToItem(index);
      }

      moveWheel('시간', 0);
      moveWheel('분', 0);
      moveWheel('초', 3);
      await tester.pump();
      await tester.tap(find.text('시작'));
      await tester.pump();
      final first = tester.widget<Text>(find.text('0:03'));
      await tester.pump(const Duration(milliseconds: 900));
      expect(tester.widget(find.text('0:03')), same(first));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('0:02'), findsOneWidget);
      await _tap(tester, _tapTarget('세계시각'));
      await tester.pump(const Duration(seconds: 3));
      await _tap(tester, _tapTarget('타이머'));
      expect(find.text('0:00'), findsOneWidget);
      expect(find.text('시작'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets('Gallery stages essential albums and returns to the full grid', (
    tester,
  ) async {
    _setViewport(tester);
    addTearDown(
      tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
    );
    await _launch(
      tester,
      Brightness.light,
      route: '$galaxyDemoIndexRoute/gallery',
    );
    Finder album(String name) =>
        find.byWidgetPredicate((w) => w is OneUiAlbumCard && w.title == name);
    final guide = find.text('앨범 탭을 원하는 대로');
    final firstTop = tester.getTopLeft(album('최근 항목')).dy;
    await _tap(tester, find.text('주요 앨범 선택'));
    await _tap(tester, find.text('취소'));
    expect(guide, findsOneWidget);
    await _tap(tester, find.text('나중에'));
    expect(guide, findsNothing);
    expect(tester.getTopLeft(album('최근 항목')).dy, lessThan(firstTop - 80));
    await _tap(tester, _tapTarget('사진'));
    await _tap(tester, _tapTarget('앨범'));
    expect(guide, findsNothing);
    await _tap(tester, _icon('갤러리 메뉴'));
    await _tap(tester, find.text('주요 앨범 선택'));
    final travelChoice = find.descendant(
      of: find.byType(OneUiMultiChoiceDialog<String>),
      matching: find.text('여행'),
    );
    await _tap(tester, travelChoice);
    await _tap(tester, find.text('완료'));
    expect(album('여행'), findsNothing);
    await tester.tap(find.text('모두 보기').hitTestable());
    await tester.pumpAndSettle();
    expect(album('여행'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(album('여행'), findsNothing);
    await _tap(tester, _icon('갤러리 메뉴'));
    await _tap(tester, find.text('모든 앨범 표시'));
    expect(album('여행'), findsOneWidget);
  });

  testWidgets('Gallery creates local albums and searches photos and albums', (
    tester,
  ) async {
    _setViewport(tester);
    addTearDown(
      tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
    );
    await _launch(
      tester,
      Brightness.dark,
      route: '$galaxyDemoIndexRoute/gallery',
    );
    await _tap(tester, _icon('앨범 추가'));
    await tester.enterText(find.byType(EditableText), '취소된 앨범');
    await _tap(tester, find.text('취소'));
    expect(find.text('취소된 앨범'), findsNothing);
    await _tap(tester, _icon('앨범 추가'));
    await tester.enterText(find.byType(EditableText), '여행');
    await _tap(tester, find.text('만들기'));
    expect(find.text('같은 이름의 앨범이 있어요.'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), '  겨울 여행  ');
    await _tap(tester, find.text('만들기'));
    await _tap(tester, find.text('겨울 여행'));
    expect(find.text('표시할 사진이 없어요.'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await _tap(tester, _icon('갤러리 검색'));
    await tester.enterText(find.byType(EditableText), '겨울');
    await tester.pumpAndSettle();
    expect(find.text('겨울 여행'), findsOneWidget);
    expect(find.text('오후의 커피'), findsNothing);
    await tester.enterText(find.byType(EditableText), '없는 사진');
    await tester.pumpAndSettle();
    expect(find.text('검색 결과가 없어요.'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), '커피');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('오후의 커피'));
    expect(find.byType(InteractiveViewer), findsOneWidget);
  });

  testWidgets('Gallery retains the album position across tab changes', (
    tester,
  ) async {
    _setViewport(tester);
    tester.view.physicalSize = const Size(1080, 1560);
    addTearDown(
      tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
    );
    await _launch(
      tester,
      Brightness.light,
      route: '$galaxyDemoIndexRoute/gallery',
    );
    double albumTop() =>
        tester.getTopLeft(find.byType(OneUiAlbumCard).first).dy;
    final initialTop = albumTop();
    await tester.drag(find.byType(ListView), const Offset(0, -150));
    await tester.pumpAndSettle();
    final scrolledTop = albumTop();
    expect(scrolledTop, lessThan(initialTop - 100));
    await _tap(tester, _tapTarget('사진'));
    final scroller = find.byType(Scrollable);
    expect(scroller, findsOneWidget);
    double photoOffset() =>
        tester.state<ScrollableState>(scroller).position.pixels;
    expect(photoOffset(), 0);
    await tester.drag(scroller, const Offset(0, -100));
    await tester.pumpAndSettle();
    final scrolledPhotos = photoOffset();
    expect(scrolledPhotos, greaterThan(50));
    await _tap(tester, _tapTarget('앨범'));
    expect(albumTop(), closeTo(scrolledTop, .01));
    await _tap(tester, _tapTarget('사진'));
    expect(photoOffset(), closeTo(scrolledPhotos, .01));
  });

  testWidgets('A short viewing list settles to both header positions', (
    tester,
  ) async {
    _setViewport(tester);
    await tester.pumpWidget(
      const OneUiApp(
        home: GalaxyScreen.viewing(title: '메시지', children: [Text('대화')]),
      ),
    );
    final row = find.text('대화');
    final expanded = tester.getTopLeft(row).dy;
    final view = find.byType(CustomScrollView);
    Future<void> pull(double distance) async {
      await tester.timedDrag(
        view,
        Offset(0, distance),
        const Duration(milliseconds: 1100),
      );
      await tester.pumpAndSettle();
    }

    await pull(-65);
    expect(tester.getTopLeft(row).dy, closeTo(expanded, .5));
    await pull(-352 / 3);
    expect(tester.getTopLeft(row).dy, closeTo(295 / 3, 1));
    await pull(65);
    expect(tester.getTopLeft(row).dy, closeTo(295 / 3, 1));
    await pull(352 / 3);
    expect(tester.getTopLeft(row).dy, closeTo(expanded, .5));
  });

  for (final brightness in Brightness.values) {
    group(brightness.name, () {
      testWidgets('gallery and named routes open all nine apps', (
        tester,
      ) async {
        _setViewport(tester);
        addTearDown(
          tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
        );
        await _launch(tester, brightness);
        _expectSystemBarStyle(tester, brightness);
        await _tap(tester, _tapTarget('Open Apps'));
        final hub = find.byType(GalaxyHubPage);
        expect(hub, findsOneWidget);
        for (final entry in _apps.entries) {
          final link = find.byKey(ValueKey('galaxy-demo-${entry.key}'));
          await tester.scrollUntilVisible(
            link,
            110,
            scrollable: find
                .descendant(of: hub, matching: find.byType(Scrollable))
                .first,
          );
          await Scrollable.ensureVisible(tester.element(link), alignment: .4);
          await tester.pumpAndSettle();
          expect(link.hitTestable(), findsOneWidget);
          await _tap(tester, link);
          expect(find.byType(AppOverviewPage), findsOneWidget);
          await _tap(tester, find.byKey(ValueKey('launch-${entry.key}')));
          _expectRouteTitle(entry.value);
          final scaffold = tester.element(find.byType(OneUiScaffold).first);
          expect(OneUiTheme.of(scaffold).brightness, brightness);
          _expectSystemBarStyle(tester, brightness);
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(find.byType(AppOverviewPage), findsOneWidget);
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(hub, findsOneWidget);
          expect(tester.takeException(), isNull);
        }
        for (final entry in _apps.entries) {
          await _launch(
            tester,
            brightness,
            route: '$galaxyDemoIndexRoute/${entry.key}',
          );
          _expectRouteTitle(entry.value);
          if (_viewingApps.contains(entry.key)) {
            final bar = tester.widget<OneUiSliverAppBar>(
              find.byType(OneUiSliverAppBar),
            );
            expect(bar.controlsBelowHeader, isTrue);
            expect(bar.automaticallyImplyLeading, isFalse);
            expect(bar.expandedHeight, closeTo(249.33, 1));
          }
          _expectSystemBarStyle(tester, brightness);
          _expectMeasuredLayout(tester, entry.key, brightness);
          expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(const SizedBox.shrink());
      });

      testWidgets('settings and Health open local preview flows', (
        tester,
      ) async {
        _setViewport(tester);
        addTearDown(
          tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
        );
        await _launch(
          tester,
          brightness,
          route: '$galaxyDemoIndexRoute/settings',
        );
        await _tap(tester, find.text('연결'));
        expect(find.byType(GalaxyConnectionsPage), findsOneWidget);
        expect(find.text('Wi-Fi'), findsOneWidget);
        await _launch(
          tester,
          brightness,
          route: '$galaxyDemoIndexRoute/health',
        );
        expect(find.byType(OneUiNavigationBar), findsOneWidget);
        await _tap(tester, _tapTarget('피트니스'));
        expect(find.text('오전 산책'), findsWidgets);
        await _tap(tester, _tapTarget('홈'));
        expect(find.text('수면'), findsWidgets);
        expect(tester.takeException(), isNull);
      });

      testWidgets('phone, contacts and messages use synthetic records', (
        tester,
      ) async {
        _setViewport(tester);
        addTearDown(
          tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
        );
        await _launch(tester, brightness, route: '$galaxyDemoIndexRoute/phone');
        await _tap(tester, find.byKey(const ValueKey('galaxy-dial-1')));
        await _tap(tester, find.byKey(const ValueKey('galaxy-dial-2')));
        expect(find.text('12'), findsOneWidget);
        await _tap(tester, _icon('번호 지우기'));
        final dialNumber = tester.widget<Text>(
          find.byKey(const ValueKey('galaxy-dial-number')),
        );
        expect(dialNumber.data, '1');
        expect(find.text('통화 미리보기'), findsNothing);
        expect(tester.getSize(_tapTarget('통화 미리보기')), const Size.square(65));
        final call = tester.widget<OneUiIcon>(
          find.descendant(
            of: _tapTarget('통화 미리보기'),
            matching: find.byType(OneUiIcon),
          ),
        );
        expect(call.icon.name, 'phone_keypad_ic_call');
        expect(call.size, 44);
        expect(call.color, const Color(0xFFFCFCFF));
        expect(
          tester.getSize(find.byKey(const ValueKey('galaxy-dial-1'))).height,
          75,
        );

        await _tap(tester, _tapTarget('최근기록'));
        expect(find.text('오전 8:35'), findsOneWidget);
        await _tap(tester, find.text('다온'));
        expect(find.text('부재중 · 오전 8:35'), findsOneWidget);
        expect(find.textContaining('010-••••-0103'), findsOneWidget);
        await _tap(tester, _tapTarget('연락처'));
        await _tap(tester, find.text('가람').first);
        expect(find.text('010-••••-0101'), findsOneWidget);

        await _launch(
          tester,
          brightness,
          route: '$galaxyDemoIndexRoute/contacts',
        );
        await _tap(tester, _icon('연락처 검색'));
        await tester.enterText(find.byType(EditableText), '나래');
        await tester.pumpAndSettle();
        await _tap(
          tester,
          find.descendant(
            of: find.byType(OneUiListTile),
            matching: find.text('나래'),
          ),
        );
        expect(find.text('010-••••-0102'), findsOneWidget);

        await _launch(
          tester,
          brightness,
          route: '$galaxyDemoIndexRoute/messages',
        );
        await _tap(tester, _tapTarget('미확인'));
        expect(find.text('가람'), findsNothing);
        expect(find.text('디자인 팀'), findsOneWidget);
        await _tap(tester, _tapTarget('전체'));
        expect(find.text('가람'), findsOneWidget);
        await _tap(tester, find.text('디자인 팀'));
        expect(find.text('새 시안을 공유했어요.'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        final compose = _tapTarget('메시지 작성');
        expect(tester.getRect(compose), const Rect.fromLTWH(280, 700, 56, 56));
        await _tap(tester, compose);
        await _tap(tester, find.text('한결'));
        await tester.enterText(find.byType(EditableText).last, '오늘의 샘플');
        await tester.pumpAndSettle();
        await _tap(tester, _tapTarget('보내기'));
        expect(find.text('오늘의 샘플'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('notes, gallery and files reach editor and details', (
        tester,
      ) async {
        _setViewport(tester);
        addTearDown(
          tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
        );
        await _launch(tester, brightness, route: '$galaxyDemoIndexRoute/notes');
        expect(
          tester.getRect(_tapTarget('노트 작성')),
          const Rect.fromLTWH(275, 687, 56, 56),
        );
        await tester.tap(_icon('격자 보기'));
        await tester.pumpAndSettle();
        final covers = find.descendant(
          of: find.byType(OneUiNoteCard),
          matching: find.byType(OneUiClipSquircle),
        );
        final top = _returnBarHeight(tester);
        final today = tester.getRect(covers.first);
        final yesterday = tester.getRect(covers.at(1));
        expect(tester.getSize(covers.first), const Size.square(165));
        expect(today.left, 10);
        expect(today.top - top, closeTo(994 / 3, .01));
        expect(yesterday.left, 10);
        expect(yesterday.top - top, closeTo(1797 / 3, 1.01));
        expect(
          tester.getTopLeft(covers.at(2)),
          Offset(yesterday.right + 10, yesterday.top),
        );
        await _tap(tester, find.text('회의 메모'));
        final title = find.byType(EditableText).first;
        await tester.enterText(title, '화면 확인 메모');
        await tester.pumpAndSettle();
        await _tap(tester, find.text('저장'));
        expect(find.text('화면 확인 메모'), findsOneWidget);

        await _launch(
          tester,
          brightness,
          route: '$galaxyDemoIndexRoute/gallery',
        );
        await _tap(tester, find.text('여행'));
        await _tap(tester, _tapTarget('제주 해안'));
        expect(find.text('제주 해안'), findsOneWidget);
        expect(find.byType(InteractiveViewer), findsOneWidget);
        for (var i = 0; i < 2; i++) {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
        await _tap(tester, _tapTarget('메뉴'));
        await _tap(
          tester,
          find.descendant(
            of: find.byType(OneUiPopoutMenu<String>),
            matching: find.text('즐겨찾기'),
          ),
        );
        await _tap(tester, _tapTarget('제주 해안'));
        await _tap(tester, _icon('즐겨찾기 해제'));
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('표시할 사진이 없어요.'), findsOneWidget);

        await _launch(
          tester,
          brightness,
          route: '$galaxyDemoIndexRoute/my-files',
        );
        tester.view.padding = const FakeViewPadding(top: 103, bottom: 72);
        await tester.pumpAndSettle();
        final fileSearch = find.byType(OneUiCollapsedSearch);
        final field = tester.widget<OneUiCollapsedSearch>(fileSearch);
        expect(field.showVoiceIcon, isTrue);
        expect(field.onVoicePressed, isNull);
        expect(
          tester.getBottomLeft(fileSearch).dy,
          closeTo(2309 / 3 - 24, .01),
        );
        await _tap(tester, find.text('문서'));
        expect(find.text('회의록.pdf'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await _tap(tester, _tapTarget('검색'));
        await tester.enterText(find.byType(EditableText), '.zip');
        await tester.pumpAndSettle();
        expect(find.text('회의록.pdf'), findsNothing);
        await _tap(tester, find.text('프로젝트 예시.zip'));
        expect(find.text('9.1 MB'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('clock traverses tabs and saves a dated alarm', (
        tester,
      ) async {
        _setViewport(tester);
        addTearDown(
          tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
        );
        await _launch(tester, brightness, route: '$galaxyDemoIndexRoute/clock');
        final add = _icon('알람 추가');
        final expandedTop = tester.getTopLeft(add).dy;
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -240));
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(add).dy, lessThan(expandedTop - 175));
        await _tap(tester, _tapTarget('세계시각'));
        expect(find.text('서울'), findsOneWidget);
        await _tap(tester, _tapTarget('스톱워치'));
        expect(find.text('00:00.00'), findsOneWidget);
        await tester.tap(find.text('시작'));
        await tester.pump();
        await tester.tap(find.text('랩'));
        await tester.pump();
        expect(find.byKey(const ValueKey('lap-1')), findsOneWidget);
        await _tap(tester, find.text('중지'));
        await _tap(tester, _tapTarget('타이머'));
        expect(find.text('00:10:00'), findsOneWidget);
        await tester.tap(find.text('시작'));
        await tester.pump();
        await _tap(tester, find.text('일시정지'));
        expect(find.text('계속'), findsOneWidget);
        await _tap(tester, find.text('초기화'));
        await _tap(tester, _tapTarget('알람'));
        await _tap(tester, _icon('알람 추가'));
        final hourWheel = tester.getRect(
          find.byKey(const ValueKey('one-ui-hour-wheel-true')),
        );
        expect(hourWheel.top, closeTo(188 / 3, 1));
        expect(hourWheel.left, closeTo(166 / 3, .01));
        expect(hourWheel.width, closeTo(102, .01));
        expect(hourWheel.height, closeTo(725 / 3, .01));
        final save = find.widgetWithText(OneUiButton, '저장');
        expect(tester.getRect(save).top, closeTo(2172 / 3, .01));
        await _tap(tester, _tapTarget('날짜 선택'));
        expect(find.byType(OneUiDatePicker), findsOneWidget);
        await _tap(tester, find.text('완료'));
        final name = find.byType(EditableText).last;
        await tester.ensureVisible(name);
        await tester.enterText(name, '일정 확인');
        await tester.pumpAndSettle();
        await _tap(tester, find.text('저장'));
        expect(find.text('일정 확인'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    });
  }
}
