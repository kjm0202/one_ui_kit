import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_clock.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_world_clock.dart';

Finder _icon(String name) =>
    find.byWidgetPredicate((w) => w is OneUiIconButton && w.tooltip == name);
Finder _row(String city) =>
    find.byWidgetPredicate((w) => w is OneUiListTile && w.title == city);
Finder _card(String city) => find
    .ancestor(of: find.text(city), matching: find.byType(OneUiTappable))
    .first;

OneUiBlurSurface _surface(WidgetTester tester, String city) => tester.widget(
  find.descendant(of: _card(city), matching: find.byType(OneUiBlurSurface)),
);

Finder _blur(String city) =>
    find.descendant(of: _card(city), matching: find.byType(BackdropFilter));

Future<ValueNotifier<bool>> _launch(
  WidgetTester tester,
  DateTime utc, {
  Widget home = const GalaxyWorldClock(),
  bool fullDay = true,
  bool dark = false,
  bool blur = true,
  bool highContrast = false,
  bool disableAnimations = false,
  double textScale = 1,
  Size size = const Size(360, 780),
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = Size(size.width * 3, size.height * 3);
  tester.view.padding = const FakeViewPadding(top: 103);
  tester.view.viewPadding = const FakeViewPadding(top: 103);
  addTearDown(tester.view.resetViewPadding);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPadding);
  await tester.pump(utc.difference(tester.binding.clock.now().toUtc()));
  final enabled = ValueNotifier(true);
  addTearDown(enabled.dispose);
  await tester.pumpWidget(
    OneUiApp(
      theme: OneUiThemeData.light(blurEnabled: blur),
      darkTheme: OneUiThemeData.dark(blurEnabled: blur),
      themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          alwaysUse24HourFormat: fullDay,
          highContrast: highContrast,
          disableAnimations: disableAnimations,
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: ValueListenableBuilder(
        valueListenable: enabled,
        builder: (_, value, child) => TickerMode(enabled: value, child: child!),
        child: home,
      ),
    ),
  );
  return enabled;
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.tap(target.hitTestable());
  await tester.pumpAndSettle();
}

Future<void> _add(WidgetTester tester, String city) async {
  await _tap(tester, _icon('도시 추가'));
  await tester.enterText(find.byType(EditableText), city);
  await tester.pump();
  await _tap(tester, _row(city));
}

Future<List<Color>> _sample(WidgetTester tester, List<Offset> points) async {
  final scene = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('world scene')),
  );
  return (await tester.runAsync(() async {
    final frame = await scene.toImage();
    try {
      final pixels = (await frame.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      return [
        for (final p in points)
          Color(
            0xFF000000 |
                (pixels.getUint32(
                      (p.dy.round() * frame.width + p.dx.round()) * 4,
                    ) >>
                    8),
          ),
      ];
    } finally {
      frame.dispose();
    }
  }))!;
}

void main() {
  testWidgets('World Clock packs the controls above the first city at 3x', (
    tester,
  ) async {
    await _launch(tester, DateTime.utc(2026, 12, 12, 18));
    // WorldclockCommonFragment.onPrepareOptionsMenu with a nonempty list.
    // tw_fab_add_mtrl rounds to 74 px, converter to 72 px. Each has 24 px
    // padding on both sides. Overflow uses the 108 px minimum width.
    for (final (label, width, x) in const [
      ('도시 추가', 122, 743),
      ('시간대 변환기', 120, 864),
      ('세계시각 메뉴', 108, 978),
    ]) {
      final control = _icon(label);
      expect(tester.getSize(control).width * 3, closeTo(width, .001));
      expect(tester.getSize(control).height, 60);
      expect(tester.getCenter(control).dx * 3, closeTo(x, .01), reason: label);
      expect(tester.getCenter(control).dy * 3, closeTo(773, .01));
    }
    // The hit targets stay in place while glyphs follow the Clock toolbar.
    for (final (label, icon, side, x) in const [
      ('도시 추가', OneUiIcons.add, 74 / 3, 743.0),
      ('시간대 변환기', OneUiIcons.timeZoneConverter, 24.0, 864.0),
      ('세계시각 메뉴', OneUiIcons.moreVert, 24.0, 972.0),
    ]) {
      final glyph = find.descendant(
        of: _icon(label),
        matching: find.byType(OneUiIcon),
      );
      expect(tester.widget<OneUiIcon>(glyph).icon, icon);
      expect(tester.getSize(glyph), Size.square(side));
      expect(tester.getCenter(glyph).dx * 3, closeTo(x, .01));
    }
    expect(tester.getTopLeft(_card('런던')).dy * 3, closeTo(863, .01));
    expect(find.text('한국 표준시'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -208));
    await tester.pumpAndSettle();
    final title = find.text('세계시각').hitTestable();
    expect(tester.getTopLeft(title).dx * 3, closeTo(114, .01));
    expect(tester.getCenter(title).dy * 3, closeTo(205, 1));
    expect(DefaultTextStyle.of(tester.element(title)).style.fontSize, 20);
    expect(find.text('한국 표준시').hitTestable(), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final dark in [false, true]) {
    testWidgets(
      'The city tint follows the fixed map when scrolling (dark: $dark)',
      (tester) async {
        await _launch(
          tester,
          DateTime.utc(2026, 12, 12, 1),
          dark: dark,
          home: const RepaintBoundary(
            key: ValueKey('world scene'),
            child: GalaxyClockDemo(),
          ),
        );
        await _tap(
          tester,
          find.byWidgetPredicate(
            (w) => w is OneUiTappable && w.semanticsLabel == '세계시각',
          ),
        );
        final card = _card('런던');
        Future<List<Color>> samples() {
          final y = tester.getTopLeft(card).dy + 14;
          return _sample(tester, [
            Offset(25, y + 8),
            Offset(240, y + 46 / 3),
            const Offset(280, 640),
          ]);
        }

        final expanded = await samples();
        expect(tester.getRect(card).top, closeTo(863 / 3, .01));
        final time = tester.getRect(find.text('01:00'));
        expect(time.right, closeTo(299, 1));
        expect(
          time.center.dy - tester.getCenter(card).dy,
          closeTo(time.height * .08, .1),
        );
        expect(tester.getCenter(find.text('8°')).dx, closeTo(321.5, .5));
        if (dark) {
          // Native night samples (75, 917) and (720, 939) at 3x,
          // from doc/s25-galaxy-apps.csv, above the city and time.
          expect(
            expanded[0],
            isSameColorAs(const Color(0xFF2F3249), threshold: 4 / 255),
          );
          expect(
            expanded[1],
            isSameColorAs(const Color(0xFF2A3347), threshold: 6 / 255),
          );
          expect(
            expanded[2],
            isSameColorAs(const Color(0xFF434950), threshold: 6 / 255),
          );
        }
        expect(expanded[0].r, greaterThan(expanded[1].r));
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
        await tester.pumpAndSettle();
        final collapsed = await samples();
        expect(collapsed[1].r, greaterThan(expanded[1].r + 4 / 255));
        expect(collapsed[2], expanded[2]);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets(
    'Seoul advances on exact wall seconds, sleeps off-tab and resumes with the current time',
    (tester) async {
      final enabled = await _launch(
        tester,
        DateTime.utc(2026, 12, 11, 14, 59, 59, 750),
      );
      expect(find.text('23:59:59'), findsOneWidget);
      final initial = tester.widget(find.text('23:59:59'));
      await tester.pump(const Duration(milliseconds: 249));
      expect(tester.widget(find.text('23:59:59')), same(initial));
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('00:00:00'), findsOneWidget);
      expect(find.text('00:00'), findsOneWidget);
      enabled.value = false;
      await tester.pump();
      final hidden = tester.widget(find.text('00:00:00'));
      await tester.pump(const Duration(seconds: 70));
      expect(tester.widget(find.text('00:00:00')), same(hidden));
      enabled.value = true;
      await tester.pump();
      expect(find.text('00:01:10'), findsOneWidget);
      expect(find.text('00:01'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'The two city cards use local daylight and keep native proportions when the header collapses',
    (tester) async {
      await _launch(tester, DateTime.utc(2026, 12, 12, 1), fullDay: false);
      expect(find.text('오전 10:00:00'), findsOneWidget);
      final london = tester.getRect(_card('런던'));
      final seoul = tester.getRect(_card('서울'));
      expect(london.width, closeTo(340, .01));
      // The test font wraps the longer Korean time difference. A short
      // label fits at the minimum, while a wrapped label keeps both insets.
      expect(seoul.height, closeTo(116, .01));
      final labelTop = tester.getTopLeft(find.text('런던')).dy;
      final labelBottom = tester.getBottomLeft(find.text('서울보다 9시간 느림')).dy;
      expect(labelTop - london.top, closeTo(34, .01));
      expect(london.bottom - labelBottom, closeTo(34, .01));
      expect(london.left, 10);
      expect(seoul.top - london.bottom, closeTo(5, .01));
      final night = _surface(tester, '런던');
      final day = _surface(tester, '서울');
      expect(night.color, const Color(0x660B0B3D));
      expect(day.color, const Color(0xB3FCFCFF));
      expect(night.borderSide, const BorderSide(color: Color(0x26FFFFFF)));
      expect(day.borderSide, const BorderSide(color: Color(0xCCFFFFFF)));
      expect(
        night.shape,
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      );
      expect(day.backdropGroupKey, isNotNull);
      expect(night.backdropGroupKey, same(day.backdropGroupKey));
      expect(_blur('런던'), findsOneWidget);
      expect(_blur('서울'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('현지 시간대')).style!.color,
        const Color(0xFF8C8C91),
      );
      expect(
        tester.widget<Text>(find.text('서울보다 9시간 느림')).style!.color,
        const Color(0xFFE9E9EC),
      );
      final addTop = tester.getTopLeft(_icon('도시 추가')).dy;
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(_icon('도시 추가')).dy, lessThan(addTop - 175));
      expect(find.text('서울'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Large 12-hour readouts keep room for the city and temperature', (
    tester,
  ) async {
    await _launch(
      tester,
      DateTime.utc(2026, 12, 12, 11, 59, 59),
      fullDay: false,
      textScale: 2,
      size: const Size(284, 780),
    );
    final city = tester.getRect(find.text('런던'));
    expect(city.height, lessThan(60));
    final time = tester.getRect(find.text('오전 11:59'));
    expect(time.top, greaterThan(city.bottom));
    expect(time.width, greaterThan(160));
    expect(time.right, lessThan(tester.getRect(find.text('8°')).left));
    expect(tester.getRect(find.text('8°')).width, greaterThan(25));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getRect(find.text('오후 12:00')), time);
    await _tap(tester, find.text('런던'));
    final noon = tester.getRect(find.text('오후 12:00'));
    expect(noon.width, greaterThan(160));
    final slider = find.byType(OneUiSlider);
    await tester.tapAt(tester.getTopRight(slider) + const Offset(-1, 20));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('오전 12:00')).left, noon.left);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Reduced motion switches day and night without a fade', (
    tester,
  ) async {
    await _launch(
      tester,
      DateTime.utc(2026, 12, 12, 17, 59, 59),
      disableAnimations: true,
    );
    expect(_surface(tester, '런던').color, const Color(0xB3FCFCFF));
    await tester.pump(const Duration(seconds: 1));
    expect(_surface(tester, '런던').color, const Color(0x660B0B3D));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('A long city can use the card width with large text', (
    tester,
  ) async {
    await _launch(
      tester,
      DateTime.utc(2026, 12, 12, 18),
      fullDay: false,
      textScale: 2,
      size: const Size(320, 780),
    );
    await _add(tester, '샌프란시스코');
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -450));
    await tester.pumpAndSettle();
    final city = tester.getRect(find.text('샌프란시스코'));
    expect(city.height, lessThan(60));
    expect(tester.getRect(find.text('오전 10:00')).top, greaterThan(city.bottom));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('London changes at 01 UTC on the last Sunday of March', (
    tester,
  ) async {
    await _launch(tester, DateTime.utc(2026, 3, 29, 0, 59, 59, 750));
    expect(find.text('서울보다 9시간 느림'), findsOneWidget);
    expect(find.text('00:59'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('서울보다 8시간 느림'), findsOneWidget);
    expect(find.text('02:00'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'High contrast keeps night text readable without sampling the backdrop',
    (tester) async {
      await _launch(tester, DateTime.utc(2026, 12, 12, 1), highContrast: true);
      final ink = tester.widget<Text>(find.text('서울보다 9시간 느림')).style!.color!;
      final surface = _surface(tester, '런던').color!;
      expect(_blur('런던'), findsNothing);
      final cloud = tester.widget<OneUiIcon>(
        find.descendant(of: _card('런던'), matching: find.byType(OneUiIcon)),
      );
      expect(cloud.color, ink);
      expect(ink.a, 1);
      expect(surface.a, 1);
      expect(
        (ink.computeLuminance() + .05) / (surface.computeLuminance() + .05),
        greaterThanOrEqualTo(7),
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Dark mode preserves the blue night tint and dims the day outline',
    (tester) async {
      await _launch(tester, DateTime.utc(2026, 12, 12, 1), dark: true);
      expect(_surface(tester, '런던').color, const Color(0x660B0B3D));
      expect(_surface(tester, '서울').color, const Color(0x4DCBCBCB));
      expect(
        _surface(tester, '서울').borderSide,
        const BorderSide(color: Color(0x26FFFFFF)),
      );
      expect(
        tester.widget<Text>(find.text('현지 시간대')).style!.color,
        const Color(0xFF99999E),
      );
      expect(_blur('런던'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Disabling blur removes the city filters', (tester) async {
    await _launch(tester, DateTime.utc(2026, 12, 12, 1), blur: false);
    expect(_blur('런던'), findsNothing);
    expect(_blur('서울'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('London crosses dawn while Seoul remains in daylight', (
    tester,
  ) async {
    await _launch(tester, DateTime.utc(2026, 12, 12, 5, 59, 59));
    const night = Color(0x660B0B3D);
    const day = Color(0xB3FCFCFF);
    expect(_surface(tester, '런던').color, night);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(_surface(tester, '서울').color, day);
    expect(_surface(tester, '런던').color, day);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'US clocks fall back at the local transition, distinct from the UK',
    (tester) async {
      await _launch(tester, DateTime.utc(2026, 11, 1, 5, 59, 50));
      await _add(tester, '뉴욕');
      expect(find.text('서울보다 13시간 느림'), findsOneWidget);
      expect(find.text('01:59'), findsOneWidget);
      await tester.pump(const Duration(seconds: 11));
      expect(find.text('서울보다 14시간 느림'), findsOneWidget);
      expect(find.text('01:00'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Half-hour cities, duplicate protection, cancellation and deletion',
    (tester) async {
      await _launch(tester, DateTime.utc(2026, 12, 12, 1));
      await _add(tester, '뉴델리');
      expect(find.text('서울보다 3시간 30분 느림'), findsOneWidget);
      await _tap(tester, _icon('도시 추가'));
      final bar = find.byType(OneUiSearchBar);
      expect(
        tester.widget<OneUiSearchBar>(bar).actionStyle,
        OneUiSearchActionStyle.bottom,
      );
      expect(tester.getRect(bar).bottom, closeTo(770, .01));
      expect(tester.getSize(bar), const Size(340, 52));
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isTrue,
      );
      expect(find.bySemanticsLabel('Voice search'), findsNothing);
      await tester.enterText(find.byType(EditableText), '뉴델리');
      await tester.pump();
      expect(tester.widget<OneUiListTile>(_row('뉴델리')).enabled, isFalse);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      Future<void> selectForDeletion() async {
        await _tap(tester, _icon('세계시각 메뉴'));
        await _tap(tester, find.text('도시 관리'));
        final choice = find.descendant(
          of: find.byType(OneUiDialog),
          matching: find.text('뉴델리'),
        );
        await _tap(tester, choice);
      }

      await selectForDeletion();
      await _tap(tester, find.text('취소'));
      expect(_card('뉴델리'), findsOneWidget);
      await selectForDeletion();
      await _tap(tester, find.text('삭제'));
      expect(find.text('뉴델리'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Slider cards keep their raw UTC offset during summer and scrubbing',
    (tester) async {
      await _launch(tester, DateTime.utc(2026, 7, 12, 4));
      await _tap(tester, _icon('시간대 변환기'));
      void checkCards() {
        for (final (name, x) in [('현지 시각', 140), ('런던', 50)]) {
          final bounds = tester.getRect(
            find
                .ancestor(
                  of: find.text(name),
                  matching: find.byType(OneUiWorldClockCard),
                )
                .first,
          );
          expect(bounds.width, 200);
          expect(bounds.left, closeTo(x, .01));
        }
      }

      checkCards();
      final slider = find.byType(OneUiSlider);
      await tester.tapAt(tester.getTopRight(slider) + const Offset(-1, 20));
      await tester.pumpAndSettle();
      checkCards();
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'A short, narrow converter shows the previous date, shifts all cities and restores now',
    (tester) async {
      await _launch(
        tester,
        DateTime.utc(2026, 12, 12, 16),
        size: const Size(284, 460),
      );
      await _tap(tester, _icon('시간대 변환기'));
      expect(find.text('현지 시각'), findsOneWidget);
      expect(find.text('전날'), findsOneWidget);
      expect(find.text('12월 13일 · 0시간'), findsOneWidget);
      final slider = find.byType(OneUiSlider);
      await tester.tapAt(tester.getTopRight(slider) + const Offset(-1, 20));
      await tester.pumpAndSettle();
      expect(find.text('12월 13일 · +12시간'), findsOneWidget);
      expect(find.text('전날'), findsNothing);
      await _tap(tester, _icon('현재 시각으로'));
      expect(find.text('12월 13일 · 0시간'), findsOneWidget);
      await _add(tester, '두바이');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -320));
      await tester.pumpAndSettle();
      expect(find.text('두바이'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
