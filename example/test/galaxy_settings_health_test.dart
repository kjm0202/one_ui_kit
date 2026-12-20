import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_connections_page.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_settings_health.dart';

Future<void> _launch(
  WidgetTester tester,
  Widget page, {
  OneUiThemeMode theme = OneUiThemeMode.light,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.padding = const FakeViewPadding(top: 103);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetPadding);
  await tester.pumpWidget(OneUiApp(themeMode: theme, home: page));
  await tester.pumpAndSettle();
}

Finder _cardWith(String text, {Type cardType = OneUiCard}) =>
    find.ancestor(of: find.text(text), matching: find.byType(cardType));

void main() {
  testWidgets('Settings offers searchable groups and opens Connections', (
    tester,
  ) async {
    await _launch(tester, const GalaxySettingsDemo());
    expect(find.text('삼성 계정'), findsOneWidget);
    expect(find.byType(OneUiSliverAppBar), findsOneWidget);
    final account = tester.getRect(_cardWith('삼성 계정'));
    expect(account.left, 10);
    expect(account.top, closeTo(288, 1));
    expect(account.height, 85);
    final support = tester.getRect(
      _cardWith('보증 및 케어', cardType: OneUiCardGroup),
    );
    final connections = tester.getRect(
      _cardWith('연결', cardType: OneUiCardGroup),
    );
    expect(support.top - account.bottom, 20);
    expect(connections.top - support.bottom, 20);

    final view = find.byType(CustomScrollView);
    await tester.drag(view, const Offset(0, -130));
    await tester.pumpAndSettle();
    expect(tester.getRect(_cardWith('삼성 계정')).top, closeTo(103 / 3 + 60, 1));

    final search = find.byType(EditableText);
    final searchSurface = tester.getRect(find.byType(OneUiSearchBar));
    expect(searchSurface.size, const Size(244, 52));
    expect(searchSurface.bottom, 770);

    await tester.enterText(search, '블루투스');
    await tester.pumpAndSettle();
    expect(find.text('삼성 계정'), findsNothing);
    expect(find.text('연결'), findsOneWidget);

    await tester.tap(find.text('연결'));
    await tester.pumpAndSettle();
    expect(find.byType(GalaxyConnectionsPage), findsOneWidget);
    expect(find.text('Wi-Fi'), findsOneWidget);
    final group = _cardWith('Wi-Fi', cardType: OneUiCardGroup);
    final groupRect = tester.getRect(group);
    expect(groupRect.left, 10);
    expect(groupRect.top, closeTo(98, 1));
    expect(groupRect.height, closeTo(183, 1));
    expect(find.text('샘플 스마트워치'), findsOneWidget);
    final bluetooth = find.byType(OneUiSwitch).at(1);
    await tester.tap(bluetooth);
    await tester.pumpAndSettle();
    expect(find.text('샘플 스마트워치'), findsNothing);
    expect(
      groupRect.height - tester.getRect(group).height,
      closeTo(40 / 3, .01),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Health opens its dashboard and records water from docked action',
    (tester) async {
      await _launch(
        tester,
        const GalaxyHealthDemo(),
        theme: OneUiThemeMode.dark,
      );
      final heading = find.bySemanticsLabel('삼성 헬스');
      expect(heading, findsOneWidget);
      expect(tester.getSize(heading), const Size(146, 20));
      final origin = tester.getTopLeft(heading) * 3;
      expect(origin.dx, closeTo(72, .01));
      expect(origin.dy, closeTo(175, .01));
      expect(find.byType(OneUiPageIndicator), findsOneWidget);
      final tipsCard = find.ancestor(
        of: find.byType(OneUiPageIndicator),
        matching: find.byType(OneUiContainer),
      );
      final energyCard = _cardWith('에너지 점수', cardType: OneUiContainer);
      final tips = tester.getRect(tipsCard);
      final energy = tester.getRect(energyCard);
      expect(
        tester.widget<OneUiContainer>(tipsCard).shape,
        const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(26)),
        ),
      );
      expect(
        tester.widget<OneUiContainer>(energyCard).shape,
        const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(22)),
        ),
      );
      expect(tips.left, 12);
      expect(tips.top, closeTo(172, 1));
      expect(tips.height, closeTo(971 / 3, .5));
      expect(energy.width, tips.width);
      expect(energy.top - tips.bottom, 12);
      expect(energy.top, closeTo(508, 1));
      expect(energy.height, 162);
      expect(
        tester
            .widget<OneUiNavigationBar>(find.byType(OneUiNavigationBar))
            .destinations
            .length,
        4,
      );

      await tester.drag(find.byType(ListView), const Offset(0, -160));
      await tester.pumpAndSettle();
      final scrolledTop = tester.getRect(tipsCard).top;
      expect(scrolledTop, lessThan(tips.top - 100));
      await tester.tap(find.text('피트니스'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('홈'));
      await tester.pumpAndSettle();
      expect(tester.getRect(tipsCard).top, closeTo(scrolledTop, .01));

      await tester.tap(find.bySemanticsLabel('빠른 추가'));
      await tester.pumpAndSettle();
      expect(find.text('카메라로 기록'), findsOneWidget);
      expect(find.text('직접 기록'), findsOneWidget);
      await tester.tap(find.text('물'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('물 한 잔 추가'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('홈'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('식이 관리'));
      await tester.pumpAndSettle();
      expect(find.text('3잔'), findsOneWidget);
      expect(find.text('750mL'), findsOneWidget);

      await tester.tap(find.text('투게더'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('시작'));
      await tester.pumpAndSettle();
      expect(find.text('12월 걷기 챌린지'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Health keeps all seven energy scores readable at large text', (
    tester,
  ) async {
    await _launch(tester, const GalaxyHealthDemo());
    await tester.tap(find.text('에너지 점수'));
    await tester.pumpAndSettle();
    final chart = find.byWidgetPredicate(
      (widget) =>
          widget is Semantics && widget.properties.label == '지난 7일 에너지 점수',
    );
    final score = find.text('82점');
    expect(
      tester.getTopLeft(chart).dx,
      greaterThan(tester.getTopRight(score).dx),
    );
    expect(
      tester.widget<Semantics>(chart).properties.value,
      '69점, 77점, 85점, 73점, 81점, 86점, 82점',
    );

    tester.view.physicalSize = const Size(840, 2340);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      chart,
      160,
      scrollable: find.byType(Scrollable).first,
    );
    final summary = find.text('지난 7일 평균 79점');
    expect(
      tester.getTopLeft(chart).dy,
      greaterThan(tester.getBottomLeft(summary).dy),
    );
    expect(
      find.descendant(of: chart, matching: find.byType(Text)),
      findsNWidgets(7),
    );
    expect(tester.takeException(), isNull);
  });
}
