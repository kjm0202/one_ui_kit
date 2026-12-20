import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_settings_health.dart';

Future<void> _launch(WidgetTester tester, {required bool largeText}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = Size(largeText ? 840 : 1080, 2340);
  tester.view.padding = const FakeViewPadding(top: 103, bottom: 48);
  tester.platformDispatcher.textScaleFactorTestValue = largeText ? 2 : 1;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    const OneUiApp(themeMode: OneUiThemeMode.dark, home: GalaxyHealthDemo()),
  );
  await tester.pumpAndSettle();
}

Finder _category(String label) => find.descendant(
  of: find.byType(OneUiIconTabBar),
  matching: find.bySemanticsLabel(label),
);

Finder _tool(String label) => find.byWidgetPredicate(
  (widget) => widget is OneUiIconButton && widget.tooltip == label,
);

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.tap(target.hitTestable());
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> _reveal(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      240,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
  }
  // Center nested targets away from the floating toolbar and navigation bar.
  await Scrollable.ensureVisible(tester.element(target), alignment: .5);
  await tester.pumpAndSettle();
  expect(target.hitTestable(), findsOneWidget);
}

Future<void> _open(WidgetTester tester, String label) async {
  final target = find.text(label);
  await _reveal(tester, target);
  await _tap(tester, target);
}

void main() {
  testWidgets('Discover keeps the service card textures until a resize', (
    tester,
  ) async {
    await _launch(tester, largeText: false);
    await _tap(tester, find.text('발견'));
    final feed = find.byKey(const PageStorageKey('health-discover'));
    Finder serviceCards() => find.descendant(
      of: feed,
      matching: find.byWidgetPredicate(
        (w) => w is RawImage && w.image!.height >= 840,
      ),
    );
    final cards = serviceCards();
    expect(cards, findsNWidgets(2));
    final first = tester.getRect(cards.first);
    expect(first.left, 10);
    expect(first.width, 340);
    expect(first.top, closeTo(475 / 3, .5));
    expect(first.height, 280);
    expect(tester.getRect(cards.last).top - first.bottom, 18);
    final texture = tester.widget<RawImage>(cards.first).image!;
    final menu = tester.getRect(_tool('더보기'));
    await tester.drag(feed, const Offset(0, -175));
    await tester.pumpAndSettle();
    expect(tester.getRect(_tool('더보기')), menu);
    expect(tester.widget<RawImage>(cards.first).image, same(texture));
    await _tap(tester, find.text('발견').last);
    expect(tester.getRect(cards.first), first);
    tester.view.physicalSize = const Size(1236, 2745);
    await tester.pumpAndSettle();
    expect(tester.widget<RawImage>(cards.first).image!.width, 1176);
    expect(texture.debugDisposed, isTrue);
  });

  for (final largeText in [false, true]) {
    group(
      largeText ? 'Health at 280dp with double text' : 'Health at 360dp',
      () {
        _routeTests(largeText: largeText);
      },
    );
  }
}

void _routeTests({required bool largeText}) {
  testWidgets('Favorites link to categories and nested activities', (
    tester,
  ) async {
    await _launch(tester, largeText: largeText);
    await _tap(tester, find.textContaining('식사 후 속이'));
    expect(find.text('영양소'), findsOneWidget);
    await _open(tester, '물');
    await _back(tester);
    expect(find.text('2잔'), findsOneWidget);
    await _tap(tester, find.text('물'));
    await _tap(tester, find.text('물 한 잔 추가'));
    await _tap(tester, find.text('홈'));
    await _tap(tester, _category('즐겨찾기'));

    final more = find.bySemanticsLabel('마음챙김 더보기');
    await _reveal(tester, more);
    await _tap(tester, more);
    await _open(tester, '호흡');
    expect(find.textContaining('지난 호흡 연습'), findsOneWidget);
    await _tap(tester, find.text('확인'));
    await _tap(tester, find.text('홈'));
    await _tap(tester, _category('즐겨찾기'));
    await _open(tester, '음식');
    await _reveal(tester, find.text('750mL'));
    expect(find.text('3잔'), findsOneWidget);
  });

  testWidgets(
    'Categories reach their last tile and rewind on Home reselection',
    (tester) async {
      await _launch(tester, largeText: largeText);
      for (final (category, tile, detail) in const [
        ('활동', '걸음 수', '하루 목표 8,000걸음'),
        ('수면', '오늘의 명상', '노을이 지는 바닷가'),
        ('생체 징후', '심박수', '57~112bpm'),
        ('마음챙김', '스트레스', '오후에는 조금 긴장했어요'),
        ('식이 관리', '물', '물 한 잔 추가'),
      ]) {
        await _tap(tester, _category(category));
        await _open(tester, tile);
        expect(
          find.descendant(
            of: find.byType(
              category == '식이 관리' ? OneUiBottomSheet : OneUiDialog,
            ),
            matching: find.textContaining(detail),
          ),
          findsOneWidget,
          reason: category,
        );
        await _back(tester);
        await _reveal(tester, find.text('예시 데이터'));
        expect(
          tester.getBottomLeft(find.text('예시 데이터')).dy,
          lessThan(tester.getTopLeft(find.byType(OneUiNavigationBar)).dy),
        );
        await _tap(tester, find.text('홈'));
        final tabs = tester.widget<OneUiIconTabBar>(
          find.byType(OneUiIconTabBar),
        );
        expect(tabs.destinations[tabs.selectedIndex].label, category);
        expect(_category(category).hitTestable(), findsOneWidget);
      }
      await _tap(tester, _category('즐겨찾기'));
      await _open(tester, '홈 편집');
      await _reveal(tester, find.text('완료'));
      await _back(tester);
      await _open(tester, '일일 유산소 부하');
      expect(find.text('일일 활동'), findsOneWidget);
      expect(_category('활동').hitTestable(), findsOneWidget);
    },
  );

  testWidgets('Quick add separates scanner and manual previews', (
    tester,
  ) async {
    await _launch(tester, largeText: largeText);
    for (final (item, message) in const [
      ('혈당 스캔', '카메라를 켜거나'),
      ('혈압', '실제 건강 데이터에는 저장되지 않아요'),
    ]) {
      await _tap(tester, find.bySemanticsLabel('빠른 추가'));
      final exercise = tester.getRect(find.text('운동'));
      final sleep = tester.getRect(find.text('수면 시간'));
      if (largeText) {
        expect(sleep.top, greaterThan(exercise.bottom));
      } else {
        expect(sleep.left, greaterThan(exercise.right));
        expect(sleep.center.dy, closeTo(exercise.center.dy, 1));
      }
      await _open(tester, item);
      expect(find.textContaining(message), findsOneWidget);
      await _tap(tester, find.text('확인'));
      expect(find.byType(OneUiPageIndicator), findsOneWidget);
    }
  });

  testWidgets('Badges clear independently and Discover opens both reports', (
    tester,
  ) async {
    await _launch(tester, largeText: largeText);
    Iterable<String> unread() => tester
        .widget<OneUiNavigationBar>(find.byType(OneUiNavigationBar))
        .destinations
        .where((item) => item.badge != null)
        .map((item) => item.label);

    expect(unread(), ['발견', '피트니스']);
    await _tap(tester, find.text('투게더'));
    await _open(tester, '시작');
    expect(find.text('목표 50,000걸음'), findsOneWidget);
    await _back(tester);
    await _tap(tester, find.text('발견'));
    expect(unread(), ['피트니스']);
    expect(find.text('일상을 더 건강하게'), findsOneWidget);
    await _open(tester, '주간 활동 리포트');
    expect(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == '수요일 58분',
      ),
      findsOneWidget,
    );
    await _open(tester, '걷기 챌린지');
    expect(find.text('12월 걷기 챌린지'), findsOneWidget);
    await _back(tester);
    await _back(tester);
    await _open(tester, '깊은 휴식');
    expect(find.textContaining('잠금 표시'), findsOneWidget);
    await _tap(tester, find.text('확인'));
    await _open(tester, '아침 햇살');
    expect(find.textContaining('천천히 내쉬세요'), findsOneWidget);
    await _tap(tester, find.text('확인'));
    await _open(tester, '산책으로 시작한 하루');
    await _reveal(tester, find.text('공원 산책로를 따라 가볍게 걸은 기록이에요.'));
    await _back(tester);
    await _tap(tester, find.text('피트니스'));
    await _tap(tester, find.text('홈'));
    expect(unread(), isEmpty);
  });

  testWidgets('Fitness previews and lists open the same workout', (
    tester,
  ) async {
    await _launch(tester, largeText: largeText);
    await _tap(tester, find.text('피트니스'));
    await _open(tester, '신체 체력 지수');
    expect(find.textContaining('그래프는 예시입니다'), findsOneWidget);
    await _tap(tester, find.text('확인'));
    for (final (heading, item, duration) in const [
      ('운동 프로그램', '저녁 스트레칭', '12분'),
      ('오늘 추천하는 운동 클래스', '리듬을 타며 제자리 걷기', '18분'),
    ]) {
      final carousel = find.byKey(PageStorageKey(heading));
      await _reveal(tester, carousel);
      await tester.drag(carousel, const Offset(-700, 0));
      await tester.pumpAndSettle();
      await _tap(tester, find.text(item));
      expect(find.text(duration), findsOneWidget);
      expect(find.text('운동 소개'), findsOneWidget);
      await _back(tester);
      expect(find.text(item).hitTestable(), findsOneWidget);
      await _open(tester, heading);
      await _open(tester, item);
      expect(find.text(duration), findsOneWidget);
      expect(find.text('운동 소개'), findsOneWidget);
      await _back(tester);
      await _back(tester);
    }
  });

  testWidgets('Fitness shows all six additional rows and retains position', (
    tester,
  ) async {
    await _launch(tester, largeText: largeText);
    await _tap(tester, find.text('피트니스'));
    final menu = tester.getRect(_tool('더보기'));
    for (final item in [
      '오늘의 인기 운동',
      '서서 하는 복부 운동',
      '짧은 덤벨 운동',
      '달리기 전 스트레칭',
      '점심시간 가벼운 운동',
      '음악과 함께 댄스',
    ]) {
      await _reveal(tester, find.text(item));
      expect(tester.getRect(_tool('더보기')), menu);
      await _tap(tester, find.text(item));
      expect(find.text('운동 소개'), findsOneWidget);
      await _back(tester);
      expect(find.text(item).hitTestable(), findsOneWidget);
    }
    await _tap(tester, find.text('피트니스').last);
    expect(find.text('신체 체력 지수').hitTestable(), findsOneWidget);
  });

  testWidgets('Toolbar opens device, profile, saved and filtered workouts', (
    tester,
  ) async {
    await _launch(tester, largeText: largeText);
    await _tap(tester, _tool('더보기'));
    await _tap(tester, find.text('연결된 기기'));
    expect(find.text('연결된 웨어러블이 없어요.'), findsOneWidget);
    await _tap(tester, find.text('확인'));
    await _tap(tester, _tool('프로필'));
    await _open(tester, '앱 안내');
    expect(find.text('Samsung Health 예제'), findsOneWidget);
    await _tap(tester, find.text('확인'));
    await _back(tester);
    await _tap(tester, find.text('피트니스'));
    await _tap(tester, _tool('즐겨찾기'));
    expect(find.byType(OneUiListTile), findsNWidgets(2));
    expect(find.text('오전 산책'), findsOneWidget);
    await _open(tester, '가볍게 시작하는 전신 운동');
    expect(find.text('15분'), findsOneWidget);
    await _back(tester);
    await _back(tester);
    for (final (option, lastItem, count) in const [
      ('운동 클래스', '리듬을 타며 제자리 걷기', 3),
      ('운동 프로그램', '저녁 스트레칭', 4),
    ]) {
      await _tap(tester, _tool('필터'));
      await _tap(tester, find.text(option));
      expect(find.byType(OneUiListTile), findsNWidgets(count));
      await _reveal(tester, find.text(lastItem));
      await _back(tester);
    }
  });
}
