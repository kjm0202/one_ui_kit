import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Future<GlobalKey> _host(
  WidgetTester t, {
  bool rtl = false,
  bool reduce = false,
}) async {
  t.view.devicePixelRatio = 3;
  t.view.physicalSize = const Size(1080, 2340);
  t.view.padding = const FakeViewPadding(top: 103);
  addTearDown(t.view.reset);
  final key = GlobalKey();
  await t.pumpWidget(
    OneUiApp(
      home: Builder(
        builder: (context) => Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
            child: Stack(
              children: [
                PositionedDirectional(
                  top: 175 / 3,
                  end: 24,
                  child: SizedBox(key: key, width: 24, height: 24),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  return key;
}

Future<int?> _open(GlobalKey key) => showOneUiDropdownMenuFromKey<int>(
  context: key.currentContext!,
  anchorKey: key,
  profile: OneUiDropdownMenuProfile.clock,
  items: const [OneUiMenuItem(value: 1, label: '설정')],
);

void main() {
  final menu = find.byType(OneUiDropdownMenu<int>);
  testWidgets('Clock menu follows the S25 label fade and edge trajectory', (
    t,
  ) async {
    final key = await _host(t);
    final result = _open(key);
    await t.pump();
    double alpha() => t
        .widgetList<FadeTransition>(
          find.ancestor(of: menu, matching: find.byType(FadeTransition)),
        )
        .fold<double>(1, (a, f) => a * f.opacity.value);
    const enter = Cubic(.22, .25, 0, 1);
    const exit = Cubic(.33, 0, .67, 1);
    final route = ModalRoute.of(t.element(menu))!;
    expect(route.transitionDuration, const Duration(milliseconds: 350));
    expect(route.reverseTransitionDuration, const Duration(milliseconds: 200));
    void frame(double scale, double opacity) {
      final bounds = t.getRect(menu);
      expect(bounds.left, closeTo(182, .001));
      expect(bounds.top, closeTo(175 / 3, .001));
      expect(bounds.width, closeTo(168 * scale, .001));
      expect(bounds.height, closeTo(44 * scale, .001));
      expect(alpha(), closeTo(opacity, .001));
    }

    frame(.8, 0);
    await t.pump(const Duration(milliseconds: 60));
    frame(.8 + .2 * enter.transform(60 / 350), .3);
    await t.pump(const Duration(milliseconds: 40));
    frame(.8 + .2 * enter.transform(100 / 350), .5);
    await t.pump(const Duration(milliseconds: 100));
    frame(.8 + .2 * enter.transform(200 / 350), 1);
    await t.pump(const Duration(milliseconds: 150));
    frame(1, 1);
    expect(t.getSize(menu), const Size(168, 44));
    expect(t.getRect(menu).top * 3, closeTo(175, .001));
    expect(t.getRect(find.text('설정')).left, 206);
    final surface = t.widget<OneUiBlurSurface>(
      find.descendant(of: menu, matching: find.byType(OneUiBlurSurface)),
    );
    expect(surface.color, const Color(0xfffcfcff));
    await t.pumpAndSettle();
    await t.binding.handlePopRoute();
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    frame(1 - .2 * exit.transform(.25), .75);
    await t.pump(const Duration(milliseconds: 50));
    frame(1 - .2 * exit.transform(.5), .5);
    await t.pump(const Duration(milliseconds: 36));
    frame(1 - .2 * exit.transform(.68), .32);
    await t.pumpAndSettle();
    expect(await result, isNull);
    expect(menu, findsNothing);
  });

  testWidgets(
    'Clock menu mirrors its edge and closes mid-entry without a jump',
    (t) async {
      final key = await _host(t, rtl: true);
      final result = _open(key);
      await t.pump();
      await t.pump(const Duration(milliseconds: 60));
      final before = t.getRect(menu);
      const enter = Cubic(.22, .25, 0, 1);
      expect(
        before.left,
        closeTo(10 + 168 * .2 * (1 - enter.transform(60 / 350)), .001),
      );
      await t.binding.handlePopRoute();
      await t.pump();
      expect(t.getRect(menu), before);
      await t.pumpAndSettle();
      expect(await result, isNull);
    },
  );

  testWidgets('Clock menu skips motion and returns the selected item', (
    t,
  ) async {
    final key = await _host(t, reduce: true);
    final result = _open(key);
    await t.pump();
    expect(t.getRect(menu).right, 350);
    expect(t.getRect(menu).size, const Size(168, 44));
    await t.tap(find.text('설정'));
    await t.pumpAndSettle();
    expect(await result, 1);
  });
}
