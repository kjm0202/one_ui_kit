import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_clock.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_counters.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_sound.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_settings_health.dart';
import 'package:one_ui_kit_example/pages/galaxy_connections_page.dart';

Future<void> _s25(
  WidgetTester tester,
  Widget child, {
  bool dark = false,
  bool rtl = false,
  bool accessible = false,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.viewPadding = const FakeViewPadding(top: 103);
  tester.view.padding = const FakeViewPadding(top: 103);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetViewPadding);
  addTearDown(tester.view.resetPadding);
  await tester.pumpWidget(
    OneUiApp(
      themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
      home: child,
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(context).copyWith(accessibleNavigation: accessible),
        child: rtl
            ? Directionality(textDirection: TextDirection.rtl, child: page!)
            : page!,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Connections keeps a full toolbar button when pushed', (
    tester,
  ) async {
    await _s25(tester, const SizedBox.shrink(key: ValueKey('home')));
    final nav = Navigator.of(
      tester.element(find.byKey(const ValueKey('home'))),
    );
    nav.push<void>(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => const GalaxyConnectionsPage(),
      ),
    );
    await tester.pumpAndSettle();
    final back = find.descendant(
      of: find.byType(OneUiSliverAppBar),
      matching: find.byType(OneUiTappable),
    );
    // Settings toolbarNavigationButtonStyle, collapsed S25 ImageButton.
    expect(tester.getSize(back), const Size.square(60));
    expect(tester.getTopLeft(back).dx, 0);
    expect(tester.getTopLeft(back).dy * 3, closeTo(115, .01));
    final icon = find.descendant(of: back, matching: find.byType(OneUiIcon));
    expect(tester.getCenter(icon).dx * 3, closeTo(108, .01));
    await tester.tapAt(const Offset(1, 40));
    await tester.pumpAndSettle();
    expect(find.byType(GalaxyConnectionsPage), findsNothing);
  });
  testWidgets(
    'Connections switch uses its blank start padding at both edges in RTL',
    (tester) async {
      await _s25(tester, const GalaxyConnectionsPage(), rtl: true);
      final toggle = find.byWidgetPredicate(
        (w) => w is OneUiSwitch && w.semanticsLabel == 'Wi-Fi',
      );
      final box = tester.getRect(toggle);
      expect(box.left * 3, closeTo(96, .001));
      expect(box.right * 3, closeTo(231, .001));
      final paint = tester.getRect(
        find
            .descendant(of: toggle, matching: find.byType(AnimatedContainer))
            .first,
      );
      expect(paint.left * 3, closeTo(96, .001));
      await tester.tapAt(box.topRight + const Offset(-1, 1));
      await tester.pumpAndSettle();
      expect(tester.widget<OneUiSwitch>(toggle).value, isFalse);
      await tester.tapAt(
        tester.getRect(toggle).bottomRight - const Offset(1, 1),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<OneUiSwitch>(toggle).value, isTrue);
    },
  );
  testWidgets(
    'TimerFragmentHelper separates setup, running and finished toolbar actions',
    (tester) async {
      await _s25(tester, const GalaxyClockDemo());
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is OneUiTappable && w.semanticsLabel == '타이머',
        ),
      );
      await tester.pumpAndSettle();
      Finder icon(String label) => find.byWidgetPredicate(
        (w) => w is OneUiIconButton && w.tooltip == label,
      );
      final restart = icon('다시 시작');
      expect(restart, findsNothing);
      expect(icon('1분 추가'), findsNothing);
      final more = tester.getRect(icon('타이머 더보기'));
      expect(more.left, 308);
      expect(more.top * 3, closeTo(115, .01));
      expect(tester.getSize(icon('타이머 더보기')), const Size(36, 60));
      await tester.tap(find.text('시작'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getSize(restart), const Size(40, 60));
      expect(tester.getRect(restart).left * 3, closeTo(682, .01));
      expect(tester.getSize(icon('1분 추가')).width * 3, closeTo(122, .01));
      expect(tester.widget<OneUiIconButton>(restart).onPressed, isNotNull);
      await tester.pump(const Duration(hours: 1));
      expect(tester.widget<OneUiIconButton>(restart).onPressed, isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'Alarm controls expand for accessible navigation and mirror in RTL',
    (tester) async {
      await _s25(tester, const GalaxyClockDemo(), rtl: true, accessible: true);
      for (final (label, left) in [('알람 더보기', 16), ('알람 추가', 64)]) {
        final finder = find.byWidgetPredicate(
          (w) => w is OneUiIconButton && w.tooltip == label,
        );
        expect(tester.getRect(finder).left, closeTo(left, .01));
        expect(tester.getSize(finder), const Size(48, 60));
      }
    },
  );
  testWidgets('Clock action hit targets include edges above and below glyphs', (
    tester,
  ) async {
    await _s25(tester, const GalaxyClockDemo());
    // Just inside the top-left of the overflow action.
    await tester.tapAt(const Offset(925, 684) / 3);
    await tester.pumpAndSettle();
    expect(find.text('정렬'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    // Just inside the bottom-right of the neighboring add action.
    await tester.tapAt(const Offset(923, 862) / 3);
    await tester.pumpAndSettle();
    expect(find.byType(OneUiTimePicker), findsOneWidget);
  });
  testWidgets(
    'AlarmSortPopup mirrors END anchoring and dismisses outside in RTL',
    (tester) async {
      await _s25(tester, const GalaxyClockDemo(), rtl: true);
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is OneUiIconButton && w.tooltip == '알람 더보기',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('정렬'));
      await tester.pumpAndSettle();
      final popup = find.byKey(const ValueKey('alarm-sort-popup'));
      final check = find.descendant(
        of: popup,
        matching: find.byType(OneUiIcon),
      );
      expect(tester.getRect(popup).left, 10);
      expect(tester.getRect(check).left, 34);
      expect(
        tester.getRect(find.text('직접 설정한 순서')).left -
            tester.getRect(check).right,
        closeTo(16, .01),
      );
      await tester.tapAt(const Offset(325, 500));
      await tester.pumpAndSettle();
      expect(popup, findsNothing);
      expect(find.byType(ReorderableList), findsNothing);
    },
  );
  for (final dark in [true, false]) {
    testWidgets('TimerPresetAdapter normal and selected layers, dark=$dark', (
      tester,
    ) async {
      await _s25(tester, const GalaxyTimer(), dark: dark);
      Finder preset(String name) => find.byWidgetPredicate(
        (w) => w is OneUiTappable && w.semanticsLabel == name,
      );
      final ten = preset('10분');
      expect(tester.getSize(ten), const Size(92, 52));
      expect(
        tester.getCenter(preset('15분')).dx - tester.getCenter(ten).dx,
        110,
      );
      BoxDecoration surface() =>
          tester
                  .widget<Container>(
                    find.descendant(
                      of: ten,
                      matching: find.byWidgetPredicate(
                        (w) => w is Container && w.decoration is BoxDecoration,
                      ),
                    ),
                  )
                  .decoration!
              as BoxDecoration;
      expect(surface().color!.a, closeTo(.84, .0001));
      expect(
        surface().color!.toARGB32() & 0xffffff,
        dark ? 0x2a2a2a : 0xffffff,
      );
      expect(
        surface().border,
        Border.all(color: Color(dark ? 0xff3a3a3d : 0xffe4e4e7)),
      );
      await tester.tap(ten);
      await tester.pumpAndSettle();
      expect(
        surface().border,
        Border.all(color: Color(dark ? 0xff8587fe : 0xff6060e6)),
      );
    });
    testWidgets(
      'AlarmSortPopup toolbar anchor, selection and retained manual order, dark=$dark',
      (tester) async {
        await _s25(tester, const GalaxyClockDemo(), dark: dark);
        final surface = find.byKey(const ValueKey('alarm-sort-popup'));
        final tick = find.descendant(
          of: surface,
          matching: find.byType(OneUiIcon),
        );
        Future<void> tap(Finder f) async {
          await tester.tap(f);
          await tester.pumpAndSettle();
        }

        Future<void> open() async {
          await tap(
            find.byWidgetPredicate(
              (w) => w is OneUiIconButton && w.tooltip == '알람 더보기',
            ),
          );
          await tap(find.text('정렬'));
          expect(surface, findsOneWidget);
        }

        await open();
        final bounds = tester.getRect(surface);
        expect(bounds.right, 350);
        expect(bounds.top * 3, closeTo(683, .1));
        final panel = tester.widget<Container>(surface);
        expect(
          (panel.decoration! as BoxDecoration).color,
          Color(dark ? 0xff252528 : 0xfffcfcff),
        );
        final outline = panel.foregroundDecoration! as BoxDecoration;
        expect(outline.borderRadius, BorderRadius.circular(26));
        expect(
          outline.border,
          Border.all(
            width: 2 / 3,
            color: Color(dark ? 0xff3a3a3d : 0xffdedee1),
          ),
        );
        expect(tester.getSize(tick), const Size.square(20));
        expect(tester.getRect(tick).right, bounds.right - 24);
        expect(
          tester.widget<OneUiIcon>(tick).icon.name,
          'ic_tw_dropdown_ic_check',
        );
        expect(
          tester.widget<OneUiIcon>(tick).color,
          Color(dark ? 0xff8587fe : 0xff6060e6),
        );
        final time = find.text('알람 시간순');
        final manual = find.text('직접 설정한 순서');
        expect(
          tester.getCenter(tick).dy,
          closeTo(tester.getCenter(time).dy, .01),
        );
        expect(tester.getRect(time).left - bounds.left, closeTo(24, .01));
        expect(tester.getRect(time).top - bounds.top, closeTo(14, .01));
        expect(
          tester.getRect(tick).left - tester.getRect(manual).right,
          closeTo(16, .01),
        );
        await tap(manual);
        final gesture = await tester.startGesture(
          tester.getCenter(find.text('기상')),
        );
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump();
        for (var i = 0; i < 12; i++) {
          await gesture.moveBy(const Offset(0, 10));
          await tester.pump(const Duration(milliseconds: 30));
        }
        await tester.pump(const Duration(milliseconds: 300));
        await gesture.up();
        await tester.pumpAndSettle();
        bool firstWake() =>
            tester.getCenter(find.text('기상')).dy <
            tester.getCenter(find.text('점심 산책')).dy;
        expect(firstWake(), isFalse);
        await tap(find.text('기상'));
        await tap(find.text('저장'));
        expect(firstWake(), isFalse);
        await open();
        expect(
          tester.getCenter(tick).dy,
          closeTo(tester.getCenter(manual).dy, .01),
        );
        await tap(time);
        expect(firstWake(), isTrue);
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -240));
        await tester.pumpAndSettle();
        await open();
        expect(tester.getRect(surface).top * 3, closeTo(115, .1));
        await tap(manual);
        expect(firstWake(), isFalse);
        await open();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(surface, findsNothing);
        expect(firstWake(), isFalse);
      },
    );
    testWidgets(
      'sec_homepage_preference applies its own drawables, dark=$dark',
      (tester) async {
        await _s25(tester, const GalaxySettingsDemo(), dark: dark);
        for (final (name, ink, width) in [
          ('보증 및 케어', 0xff65c23b, 18.0),
          ('연결', 0xff387aff, 20.0),
          ('기기 간 연결', 0xff387aff, 18.0),
          ('모드 및 루틴', 0xff715aff, 18.0),
          ('알림', 0xffe65b17, 18.0),
          ('디스플레이', 0xffa4d925, 18.0),
        ]) {
          final row = find.widgetWithText(OneUiListTile, name);
          final glyph = find.descendant(
            of: row,
            matching: find.byType(OneUiIcon),
          );
          expect(tester.getSize(glyph), Size.square(width));
          expect(tester.getCenter(glyph).dx, 41);
          expect(tester.getTopLeft(find.text(name)).dx, 68);
          final oval = find.descendant(
            of: row,
            matching: find.byWidgetPredicate(
              (w) =>
                  w is DecoratedBox &&
                  w.decoration is BoxDecoration &&
                  (w.decoration as BoxDecoration).color == Color(ink),
            ),
          );
          expect(tester.getSize(oval), const Size.square(26));
        }
      },
    );
    testWidgets(
      'sec_connections_settings xxhdpi split and row pitch, dark=$dark',
      (tester) async {
        await _s25(tester, const GalaxyConnectionsPage(), dark: dark);
        final split = find.byType(OneUiVerticalDivider).first;
        expect(tester.getSize(split), const Size(2 / 3, 22));
        final wifi = tester.getRect(
          find.widgetWithText(OneUiListTile, 'Wi-Fi'),
        );
        final bt = tester.getRect(find.widgetWithText(OneUiListTile, '블루투스'));
        expect(bt.top - wifi.top, closeTo(196 / 3, .01));
        for (final (label, top, height) in [
          ('Wi-Fi', 295, 196),
          ('블루투스', 491, 196),
          ('NFC 및 비접촉 결제', 687, 156),
          ('비행기 탑승 모드', 903, 156),
        ]) {
          final toggle = find.byWidgetPredicate(
            (w) => w is OneUiSwitch && w.semanticsLabel == label,
          );
          final bound = tester.getRect(toggle);
          expect(bound.left * 3, closeTo(849, .001));
          expect(bound.right * 3, closeTo(984, .001));
          expect(bound.top * 3, closeTo(top, .001));
          expect(bound.height * 3, closeTo(height, .001));
          final paint = tester.getRect(
            find
                .descendant(
                  of: toggle,
                  matching: find.byType(AnimatedContainer),
                )
                .first,
          );
          expect(paint.left * 3, closeTo(888, .001));
          expect(paint.size, const Size(32, 20));
          expect(paint.center.dy, closeTo(bound.center.dy, .001));
        }
        expect(tester.getRect(split).left * 3, closeTo(847, .001));
        expect(tester.getRect(split).top * 3, closeTo(360, .001));
        Rect card(String label) => tester.getRect(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(OneUiCardGroup),
          ),
        );
        expect(card('Wi-Fi').top * 3, closeTo(295, .001));
        expect(card('Wi-Fi').height * 3, closeTo(548, .001));
        expect(card('비행기 탑승 모드').top * 3, closeTo(903, .001));
        expect(card('SIM 관리자').top * 3, closeTo(1119, .001));
        expect(card('SIM 관리자').height * 3, closeTo(644, .001));
        final labels = ['SIM 관리자', '모바일 네트워크', '데이터 사용', '모바일 핫스팟 및 테더링'];
        for (final (i, label) in labels.indexed) {
          final rect = tester.getRect(
            find.widgetWithText(OneUiListTile, label),
          );
          expect(
            rect.height * 3,
            closeTo(i.isEven ? 153 : 163, .001),
            reason: label,
          );
          expect(rect.top * 3, closeTo([1122, 1278, 1444, 1600][i], .001));
        }
        await tester.drag(find.byType(CustomScrollView), const Offset(0, 240));
        await tester.pumpAndSettle();
        expect(card('Wi-Fi').top * 3, closeTo(863, .001));
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -130));
        await tester.pumpAndSettle();
        expect(card('Wi-Fi').top * 3, closeTo(295, .001));
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -550));
        await tester.pumpAndSettle();
        final links = find.widgetWithText(OneUiCard, '다른 기능을 찾고 있나요?');
        final fill = tester.widget<OneUiCard>(links).color;
        expect(
          fill,
          Color.alphaBlend(
            Color(dark ? 0x26387aff : 0x14387aff),
            Color(dark ? 0xff010102 : 0xfff3f3f5),
          ),
        );
        expect(tester.getRect(find.text('삼성 클라우드')).left, 28);
      },
    );
    testWidgets(
      'Alarm phone rows and switch bounds follow alarm_list_item.xml, dark=$dark',
      (tester) async {
        await _s25(tester, const GalaxyClockDemo(), dark: dark);
        // nat_clock_exp_before toolbar descendants. The overflow drawable
        // uses x=34.8/72, so the dots' ink is at 970.8 px, not 972 px.
        for (final (name, left, right, side, x) in [
          ('알람 추가', 802, 924, 74 / 3, 863),
          ('알람 더보기', 924, 1032, 24.0, 972),
        ]) {
          final action = find.byWidgetPredicate(
            (w) => w is OneUiIconButton && w.tooltip == name,
          );
          final glyph = find.descendant(
            of: action,
            matching: find.byType(OneUiIcon),
          );
          final rect = tester.getRect(action);
          expect(rect.left * 3, closeTo(left, .001));
          expect(rect.right * 3, closeTo(right, .001));
          expect(rect.top * 3, closeTo(683, .001));
          expect(rect.bottom * 3, closeTo(863, .001));
          expect(tester.getSize(glyph), Size.square(side));
          expect(tester.getCenter(glyph).dx * 3, closeTo(x, .5));
          expect(tester.getCenter(glyph).dy * 3, closeTo(773, .5));
        }
        final alarm = find.byType(OneUiListTile).first;
        final toggle = find.byType(OneUiSwitch).first;
        final group = tester.widget<OneUiCardGroup>(
          find.byType(OneUiCardGroup).first,
        );
        expect(group.color, Color(dark ? 0x993a3a3d : 0xb3fcfcff));
        expect(tester.getRect(alarm).top * 3, closeTo(863, .001));
        expect(tester.getSize(alarm), const Size(340, 114));
        final slot = tester.getRect(toggle);
        expect(slot.left * 3, 900);
        expect(slot.top * 3, closeTo(863, .001));
        expect(slot.size, const Size(50, 114));
        final paint = tester.getRect(
          find
              .descendant(of: toggle, matching: find.byType(AnimatedContainer))
              .first,
        );
        expect(paint.size, const Size(32, 20));
        expect(paint.left, slot.left);
        expect(paint.center.dy, slot.center.dy);
        expect(
          tester.widget<OneUiSwitch>(toggle).activeColor,
          Color(dark ? 0xff8587fe : 0xff6060e6),
        );
        final line = find.byType(OneUiDivider).first;
        expect(tester.getRect(line).top * 3, closeTo(1202, .001));
        final divider = tester.widget<OneUiDivider>(line);
        expect(divider.thickness, 1);
        expect(divider.indent, 16);
        expect(divider.endIndent, 16);
        expect(divider.color, Color(dark ? 0xff3a3a3d : 0xffe4e4e7));
        await tester.tapAt(slot.topLeft + const Offset(2, 3));
        await tester.pumpAndSettle();
        expect(tester.widget<OneUiSwitch>(toggle).value, isFalse);
        await tester.tapAt(slot.bottomRight - const Offset(7, 5));
        await tester.pumpAndSettle();
        expect(tester.widget<OneUiSwitch>(toggle).value, isTrue);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
  testWidgets('Sound radio slot and mode splitters from S25 native bounds', (
    tester,
  ) async {
    await _s25(tester, GalaxySoundDemo(settings: GalaxySoundSettings()));
    final radio = find.byWidgetPredicate((widget) => widget is OneUiRadio);
    final rect = tester.getRect(radio.first);
    expect(rect.size, const Size.square(32));
    expect(rect.center.dy * 3, closeTo(574, .01));
    expect(rect.center.dx * 3, closeTo(196, 1));
    final line = tester.getRect(find.byType(OneUiVerticalDivider).first);
    expect(line.top * 3, closeTo(367, .01));
    expect(line.height * 3, 123);
    expect(line.left * 3, closeTo(361, 1));
  });
}
