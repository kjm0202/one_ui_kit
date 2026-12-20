import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_settings_health.dart';

Future<void> _launch(WidgetTester tester, {bool dark = true}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.padding = const FakeViewPadding(top: 103, bottom: 48);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    OneUiApp(
      themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
      home: const GalaxyHealthDemo(),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _icon(String name) =>
    find.byWidgetPredicate((w) => w is OneUiIcon && w.icon.name == name);

Finder _paint(Color color) => find.byWidgetPredicate(
  (w) =>
      w is DecoratedBox &&
      w.decoration is BoxDecoration &&
      (w.decoration as BoxDecoration).color == color,
);

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.tap(target.hitTestable());
  await tester.pumpAndSettle();
}

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'NewMeQuickAddActivity and home_manual_logging_item_layout, dark=$dark',
      (tester) async {
        await _launch(tester, dark: dark);
        await _tap(tester, find.bySemanticsLabel('빠른 추가'));
        final bp = _icon('tracker_bp_quick_add_tile');
        final bg = _icon('tracker_bg_scan_quick_tile');
        expect(tester.getSize(bp), const Size.square(18));
        expect(tester.getCenter(bg).dx - tester.getCenter(bp).dx, 110);
        final first = _icon('ic_quick_add_exercise');
        final second = _icon('ic_sleep_time_quick_add_icon');
        final third = _icon('ic_mood_check_in');
        expect(tester.getSize(first), const Size(16, 15));
        expect(tester.getSize(second), const Size.square(20));
        expect(
          tester.getSize(_icon('water_quick_add_icon')),
          const Size(13, 15),
        );
        expect(
          tester.getSize(_icon('body_composition_quick_add_icon')),
          const Size(17, 10),
        );
        expect(
          tester.widget<OneUiIcon>(first).color,
          Color(dark ? 0xffb7b7bb : 0xff636368),
        );
        expect(tester.widget<OneUiIcon>(first).icon.matchTextDirection, isTrue);
        expect(
          tester
              .widget<OneUiIcon>(_icon('wh_quick_add_icon'))
              .icon
              .matchTextDirection,
          isTrue,
        );
        // 10 + 18 + 5 + half of 28. Vertical pitch includes both 9dp margins.
        expect(tester.getCenter(first).dx, 47);
        expect(
          tester.getCenter(second) - tester.getCenter(first),
          const Offset(152, 0),
        );
        expect(
          tester.getCenter(third) - tester.getCenter(first),
          const Offset(0, 74),
        );
        tester.view.physicalSize = const Size(2340, 1080);
        await tester.pumpAndSettle();
        expect(tester.getCenter(third).dy, tester.getCenter(first).dy);
        expect(
          tester.getCenter(third).dx,
          greaterThan(tester.getCenter(second).dx),
        );
      },
    );

    testWidgets(
      'vitality_basic_tile_view image and StepHBarChart mode 0, dark=$dark',
      (tester) async {
        await _launch(tester, dark: dark);
        final card = find
            .ancestor(
              of: find.text('에너지 점수'),
              matching: find.byType(OneUiContainer),
            )
            .first;
        final image = find.descendant(
          of: card,
          matching: find.byWidgetPredicate(
            (w) => w is SizedBox && w.width == 94 && w.height == 90,
          ),
        );
        expect(tester.getTopRight(image), tester.getTopRight(card));
        final bar = find.byWidgetPredicate(
          (w) =>
              w is OneUiLinearProgressIndicator && w.semanticsLabel == '걸음 목표',
        );
        await tester.scrollUntilVisible(
          bar,
          230,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        );
        final step = tester.widget<OneUiLinearProgressIndicator>(bar);
        expect(step.minHeight, 12);
        expect(step.color, Color(dark ? 0xff46cd12 : 0xff3cb50d));
        expect(step.trackColor, Color(dark ? 0xff4d4d52 : 0xffededf0));
      },
    );

    testWidgets('vitality_score_tile_large and ty90 dot levels, dark=$dark', (
      tester,
    ) async {
      await _launch(tester, dark: dark);
      await _tap(tester, find.text('에너지 점수'));
      final chart = find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == '지난 7일 에너지 점수',
      );
      expect(tester.getSize(chart), const Size(132, 77));
      Finder ink(int color) =>
          find.descendant(of: chart, matching: _paint(Color(color)));
      final tracks = ink(dark ? 0xff4d4d52 : 0xffededf0);
      final fair = ink(dark ? 0xffffec16 : 0xfff7b500);
      expect(tracks, findsNWidgets(7));
      expect(tester.getSize(tracks.first), const Size(12, 58));
      expect(tester.getSize(fair.first), const Size.square(12));
      expect(fair, findsNWidgets(2));
      expect(ink(dark ? 0xff46cd12 : 0xff3cb50d), findsNWidgets(3));
      expect(ink(dark ? 0xff049fff : 0xff3fa2ff), findsNWidgets(2));
      final rect = tester.getRect(chart);
      expect(tester.getCenter(fair.first).dx - rect.left, 7);
      expect(rect.right - tester.getCenter(tracks.last).dx, 7);
      expect(
        tester.getCenter(fair.first).dy - rect.top,
        closeTo(58 - 6 - 69 * .46, .001),
      );
    });
  }

  testWidgets(
    'mind_meditation_discover_card weights and program_new_tag_background',
    (tester) async {
      await _launch(tester);
      await _tap(tester, find.text('발견'));
      for (final width in [360.0, 300.0, 280.0]) {
        tester.view.physicalSize = Size(width * 3, 2340);
        await tester.pumpAndSettle();
        final side = width >= 300 ? 70.0 : (width - 20 - 4 * 18) / 3;
        final previews = find.byWidgetPredicate(
          (w) =>
              w is ClipRRect &&
              w.borderRadius == BorderRadius.circular(10) &&
              w.child is AspectRatio,
        );
        expect(previews, findsNWidgets(3));
        final first = tester.getRect(previews.first);
        final last = tester.getRect(previews.last);
        expect(first.width, closeTo(side, .001));
        expect(first.height, closeTo(side, .001));
        expect(
          first.left,
          closeTo(width >= 300 ? (width - 246) / 2 : 28, .001),
        );
        expect(last.left - first.left, closeTo(2 * (side + 18), .001));
      }
      await _tap(tester, find.text('피트니스'));
      final arrow = find.ancestor(
        of: find.text('운동 프로그램'),
        matching: find.byType(OneUiCard),
      );
      final more = find.descendant(
        of: arrow,
        matching: find.byType(OneUiChevron),
      );
      expect(tester.widget<OneUiChevron>(more).color, const Color(0xfffafafa));
      final badge = _paint(const Color(0xffe65b17)).first;
      expect(tester.getSize(badge), const Size(34, 17));
      final shape =
          tester.widget<DecoratedBox>(badge).decoration as BoxDecoration;
      expect(shape.borderRadius, BorderRadius.circular(8.5));
    },
  );
}
