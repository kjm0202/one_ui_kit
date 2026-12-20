import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_settings_health.dart';

Future<void> _launch(
  WidgetTester tester, {
  double width = 360,
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = Size(width * 3, 2340);
  tester.view.padding = const FakeViewPadding(top: 103);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    const OneUiApp(themeMode: OneUiThemeMode.dark, home: GalaxyHealthDemo()),
  );
  await tester.pumpAndSettle();
}

Finder _card(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(OneUiContainer));
Finder get _vertical => find
    .byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    )
    .first;

Future<void> _scroll(WidgetTester tester, String label) async {
  await tester.scrollUntilVisible(find.text(label), 240, scrollable: _vertical);
  await tester.pumpAndSettle();
}

void main() {
  Finder category(String label) => find.descendant(
    of: find.byType(OneUiIconTabBar),
    matching: find.bySemanticsLabel(label),
  );

  testWidgets('the Health graphic keeps its size and accessible name', (
    tester,
  ) async {
    await _launch(tester, scale: 2);
    final heading = find.bySemanticsLabel('삼성 헬스');
    expect(heading, findsOneWidget);
    expect(tester.getSize(heading), const Size(146, 20));
    expect(
      tester.getSemantics(heading).getSemanticsData().flagsCollection.isHeader,
      isTrue,
    );
    await tester.tap(find.text('투게더'));
    await tester.pumpAndSettle();
    expect(heading, findsNothing);
    expect(find.text('투게더'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the docked tab glyphs land on whole pixels at 3x', (
    tester,
  ) async {
    await _launch(tester);
    const icons = [
      OneUiAppTabIcons.healthHomeSelected,
      OneUiAppTabIcons.healthTogether,
      OneUiAppTabIcons.healthDiscover,
      OneUiAppTabIcons.healthFitness,
    ];
    for (final (index, icon) in icons.indexed) {
      final glyph = find.byWidgetPredicate(
        (widget) => widget is OneUiIcon && widget.icon == icon,
      );
      final position = tester.getTopLeft(glyph) * tester.view.devicePixelRatio;
      expect(position.dx, closeTo(139 + 182 * index, .01), reason: icon.name);
      expect(position.dy, closeTo(2153, .01), reason: icon.name);
    }
  });

  testWidgets('Activity clears before Favorites fades back in', (tester) async {
    await _launch(tester);
    await tester.tap(category('활동'));
    await tester.pumpAndSettle();
    expect(find.text('이번 주 운동'), findsOneWidget);
    await tester.tap(category('즐겨찾기'));
    await tester.pump();
    expect(
      tester
          .widget<OneUiIconTabBar>(find.byType(OneUiIconTabBar))
          .selectedIndex,
      0,
    );
    double opacity(String title) => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.text(title),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;
    expect(opacity('일일 활동'), 1);
    await tester.pump(const Duration(milliseconds: 8));
    expect(opacity('일일 활동'), 0);
    expect(opacity('이번 주 운동'), 1);
    await tester.pump(const Duration(milliseconds: 64));
    expect(opacity('이번 주 운동'), closeTo(.5, .02));
    expect(find.text('이번 주 운동').hitTestable(), findsNothing);
    expect(find.text('에너지 점수'), findsNothing);
    await tester.pump(const Duration(milliseconds: 58));
    expect(find.text('이번 주 운동'), findsNothing);
    expect(opacity('에너지 점수'), closeTo(0, .01));
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacity('에너지 점수'), closeTo(.5, .02));
    await tester.pumpAndSettle();
    expect(opacity('에너지 점수'), 1);
  });

  testWidgets('a new category cancels the pending Favorites reveal', (
    tester,
  ) async {
    await _launch(tester);
    for (final ms in [50, 200]) {
      await tester.tap(category('활동'));
      await tester.pumpAndSettle();
      await tester.tap(category('즐겨찾기'));
      await tester.pump();
      await tester.pump(Duration(milliseconds: ms));
      await tester.tap(category('수면'));
      await tester.pumpAndSettle();
      expect(find.text('수면 코칭'), findsOneWidget);
      expect(find.text('에너지 점수'), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('enabling reduced motion immediately restores Favorites', (
    tester,
  ) async {
    await _launch(tester);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.tap(category('활동'));
    await tester.pumpAndSettle();
    await tester.tap(category('즐겨찾기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pump();
    expect(find.text('이번 주 운동'), findsNothing);
    expect(find.text('에너지 점수').hitTestable(), findsOneWidget);
    await tester.tap(category('활동'));
    await tester.pump();
    await tester.tap(category('즐겨찾기'));
    await tester.pump();
    expect(find.text('에너지 점수').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'the dock and pinned actions share a backdrop without resampling the sky',
    (tester) async {
      await _launch(tester);
      final sky = find.byType(RawImage);
      final before = tester.widget<RawImage>(sky).image;
      expect(before!.width, 360);
      final key = tester
          .widget<OneUiNavigationBar>(find.byType(OneUiNavigationBar))
          .backdropGroupKey;
      expect(key, isNotNull);
      Finder layers() => find.byWidgetPredicate(
        (widget) =>
            widget is OneUiBlurSurface && widget.backdropGroupKey == key,
      );
      expect(layers(), findsNWidgets(2));
      await tester.drag(_vertical, const Offset(0, -240));
      await tester.pumpAndSettle();
      expect(layers(), findsNWidgets(3));
      for (final surface in tester.widgetList<OneUiBlurSurface>(layers())) {
        expect(surface.sigma, OneUiBlur.navigationSigma);
      }
      expect(tester.widget<RawImage>(sky).image, same(before));
      tester.view.physicalSize = const Size(1236, 2745);
      await tester.pumpAndSettle();
      expect(tester.widget<RawImage>(sky).image!.width, 412);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('an open dashboard picks up the next local six-hour period', (
    tester,
  ) async {
    final now = tester.binding.clock.now().toLocal();
    final next = DateTime(
      now.year,
      now.month,
      now.day,
      (now.hour ~/ 6 + 1) * 6,
    );
    await tester.pump(next.difference(now) - const Duration(seconds: 2));
    await _launch(tester);
    final sky = find.byType(RawImage);
    final before = tester.widget<RawImage>(sky).image;
    await tester.pump(const Duration(seconds: 2));
    expect(tester.widget<RawImage>(sky).image, isNot(same(before)));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'pulling at the top refreshes the sample feed below the toolbar',
    (tester) async {
      await _launch(tester);
      final indicator = find.byType(OneUiCircularProgressIndicator);
      final dots = find.byType(OneUiPageIndicator);
      final start = tester.getCenter(find.byKey(const ValueKey('health-tips')));
      await tester.dragFrom(start, const Offset(0, 164));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 225));
      expect(indicator, findsOneWidget);
      expect(tester.getCenter(indicator).dy, closeTo(103 / 3 + 64 + 40, 1));
      expect(tester.widget<OneUiPageIndicator>(dots).currentIndex, 0);
      await tester.pump(const Duration(milliseconds: 710));
      await tester.pumpAndSettle();
      expect(indicator, findsNothing);
      await _scroll(tester, '홈 편집');
      expect(
        find.textContaining(RegExp(r'예시 데이터 · \d\d:\d\d 업데이트')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Health suggestions page horizontally without moving the dashboard',
    (tester) async {
      await _launch(tester);
      final dots = find.byType(OneUiPageIndicator);
      final pager = find.byKey(const ValueKey('health-tips'));
      final energy = tester.getRect(_card('에너지 점수'));
      expect(tester.widget<OneUiPageIndicator>(dots).count, 5);
      expect(tester.getCenter(dots).dy, closeTo(472, 1));
      await tester.drag(pager, const Offset(-280, 0));
      await tester.pumpAndSettle();
      expect(tester.widget<OneUiPageIndicator>(dots).currentIndex, 1);
      expect(find.textContaining('나의 수면 패턴'), findsOneWidget);
      expect(tester.getRect(_card('에너지 점수')), energy);
      final controls = find.descendant(
        of: dots,
        matching: find.byType(OneUiTappable),
      );
      await tester.tap(controls.at(4));
      await tester.pumpAndSettle();
      expect(tester.widget<OneUiPageIndicator>(dots).currentIndex, 4);
      expect(find.textContaining('지금 내 마음'), findsOneWidget);
      await _scroll(tester, '홈 편집');
      await tester.scrollUntilVisible(dots, -240, scrollable: _vertical);
      await tester.pumpAndSettle();
      expect(tester.widget<OneUiPageIndicator>(dots).currentIndex, 4);
      expect(find.textContaining('지금 내 마음'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Health lays out the S25 initial and scrolled rows', (
    tester,
  ) async {
    await _launch(tester);
    final daily = tester.getRect(_card('일일 활동'));
    expect(daily.width, closeTo(162, .01));
    expect(daily.height, closeTo(162, .01));
    expect(daily.top, closeTo(682, 1));
    expect(tester.getRect(_card('수면')), daily.shift(const Offset(174, 0)));
    await _scroll(tester, '음식');
    final food = tester.getRect(_card('음식'));
    final heart = tester.getRect(_card('심장 건강'));
    expect(food.width, closeTo(162, .01));
    expect(food.height, closeTo(162, .01));
    expect(heart.width, closeTo(336, .01));
    expect(heart.height, closeTo(162, .01));
    expect(heart.top - food.bottom, closeTo(12, .1));
    for (final name in ['기분', '호흡', '명상', '마음챙김 더보기']) {
      expect(
        tester.getSize(find.bySemanticsLabel(name)),
        const Size.square(60),
      );
    }
    await _scroll(tester, '홈 편집');
    for (final (left, right) in [
      ('약', '건강 기록'),
      ('청력', '걸음'),
      ('생체 징후', '일일 유산소 부하'),
    ]) {
      final first = tester.getRect(_card(left));
      expect(first.width, closeTo(162, .01));
      expect(first.height, closeTo(162, .01));
      expect(tester.getRect(_card(right)), first.shift(const Offset(174, 0)));
    }
    expect(find.text('6,420'), findsOneWidget);
    expect(find.text('8,000 걸음'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Health edits the visible rows in this session', (tester) async {
    await _launch(tester);
    await _scroll(tester, '홈 편집');
    await tester.tap(find.text('홈 편집'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(OneUiSwitch).first);
    await tester.pumpAndSettle();
    await _scroll(tester, '완료');
    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byType(OneUiPageIndicator),
      -240,
      scrollable: _vertical,
    );
    await tester.pumpAndSettle();
    expect(find.text('에너지 점수'), findsNothing);
    expect(find.text('일일 활동'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Large text reflows Health suggestions and each pair of tiles', (
    tester,
  ) async {
    await _launch(tester, width: 280, scale: 2);
    await _scroll(tester, '일일 활동');
    final daily = tester.getRect(_card('일일 활동'));
    final sleep = tester.getRect(_card('수면'));
    expect(daily.width, 256);
    expect(sleep.top, closeTo(daily.bottom + 12, .1));
    await _scroll(tester, '홈 편집');
    expect(find.text('일일 유산소 부하'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
