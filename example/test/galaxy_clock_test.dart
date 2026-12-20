import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_clock.dart';

Finder _control(String label) => find.byWidgetPredicate(
  (w) => w is OneUiTappable && w.semanticsLabel == label,
);

Future<void> _open(
  WidgetTester t, {
  Size size = const Size(360, 780),
  double scale = 1,
}) async {
  t.view.devicePixelRatio = 3;
  t.view.physicalSize = size * 3;
  t.view.padding = const FakeViewPadding(top: 103);
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.resetDevicePixelRatio);
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetPadding);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(const OneUiApp(home: GalaxyClockDemo()));
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, Finder target) async {
  await t.ensureVisible(target);
  await t.tap(target);
  await t.pumpAndSettle();
}

Color _actionFill(WidgetTester t, Finder control) {
  final button = find.descendant(of: control, matching: find.byType(Container));
  return (t.widget<Container>(button.first).decoration! as BoxDecoration)
      .color!;
}

void main() {
  testWidgets('alarm cues have independent switches and keep saved choices', (
    t,
  ) async {
    await _open(t);
    await _tap(t, _control('알람 추가'));
    Finder toggle(String label) => find.byWidgetPredicate(
      (w) => w is OneUiSwitch && w.semanticsLabel == label,
    );
    bool isOn(String label) => t.widget<OneUiSwitch>(toggle(label)).value;
    const holiday = '공휴일에는 끄기';
    expect(isOn(holiday), isFalse);
    expect(toggle(holiday).hitTestable(), findsNothing);
    await _tap(t, _control('월요일'));
    await _tap(t, toggle(holiday));
    expect(isOn(holiday), isTrue);
    await _tap(t, toggle('소리'));
    expect(isOn('소리'), isFalse);
    expect(find.text('사용 안 함'), findsOneWidget);
    expect(isOn('진동'), isTrue);

    await _tap(t, find.text('소리'));
    await _tap(t, find.text('Chime'));
    await _tap(t, find.text('완료'));
    expect(isOn('소리'), isTrue);
    expect(find.text('Chime'), findsOneWidget);
    await _tap(t, find.text('진동'));
    await _tap(t, find.text('Pulse'));
    await _tap(t, find.text('완료'));
    await _tap(t, toggle('진동'));
    expect(isOn('진동'), isFalse);
    expect(isOn('소리'), isTrue);
    await t.enterText(find.byType(EditableText), '월요일 예제');
    await _tap(t, find.widgetWithText(OneUiButton, '저장'));
    await _tap(t, find.text('월요일 예제'));
    expect(isOn(holiday), isTrue);
    expect(isOn('진동'), isFalse);
    expect(find.text('Chime'), findsOneWidget);
    await _tap(t, toggle('진동'));
    expect(find.text('Pulse'), findsOneWidget);
    await _tap(t, find.widgetWithText(OneUiButton, '취소'));
    await _tap(t, find.text('월요일 예제'));
    expect(isOn('진동'), isFalse);
  });

  testWidgets(
    'alarm weekdays update in place and a specific date clears repeat',
    (t) async {
      await _open(t);
      await _tap(t, _control('알람 추가'));
      final weekdays = find.byType(OneUiWeekdayPicker);
      expect(t.widget<OneUiWeekdayPicker>(weekdays).selectedDays, isEmpty);
      await _tap(t, _control('일요일'));
      await _tap(t, _control('월요일'));
      expect(find.text('매주 일 월'), findsOneWidget);
      expect(t.widget<OneUiWeekdayPicker>(weekdays).selectedDays, {
        DateTime.sunday,
        DateTime.monday,
      });
      await _tap(t, _control('날짜 선택'));
      expect(find.byType(OneUiDatePicker), findsOneWidget);
      await _tap(t, find.text('완료'));
      expect(t.widget<OneUiWeekdayPicker>(weekdays).selectedDays, isEmpty);

      await _tap(t, _control('월요일'));
      expect(find.text('매주 월'), findsOneWidget);
      await _tap(t, find.widgetWithText(OneUiButton, '취소'));
      await _tap(t, _control('알람 추가'));
      expect(t.widget<OneUiWeekdayPicker>(weekdays).selectedDays, isEmpty);
    },
  );

  testWidgets(
    'alarm summary updates by minute, collapses and handles batch delete',
    (t) async {
      await _open(t);
      final countdown = find.textContaining('후 알람');
      final before = t.widget<Text>(countdown).data!;
      await t.pump(const Duration(minutes: 1));
      if (!before.contains('일')) {
        expect(t.widget<Text>(countdown).data, isNot(before));
      }
      await t.tap(find.byType(OneUiSwitch).first);
      await t.pumpAndSettle();
      expect(find.text('예정된 알람 없음'), findsOneWidget);
      await t.drag(find.byType(CustomScrollView), const Offset(0, -320));
      await t.pumpAndSettle();
      expect(find.text('알람').hitTestable(), findsOneWidget);

      await _tap(t, _control('알람 더보기'));
      await _tap(t, find.text('삭제'));
      final dialog = find.byType(OneUiMultiChoiceDialog<int>);
      for (final alarm in ['기상', '점심 산책']) {
        await _tap(t, find.descendant(of: dialog, matching: find.text(alarm)));
      }
      await _tap(t, find.descendant(of: dialog, matching: find.text('삭제')));
      expect(find.text('기상'), findsNothing);
      expect(find.text('점심 산책'), findsNothing);
      expect(find.text('스트레칭'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('stopwatch settings opens above the clock and keeps both views', (
    t,
  ) async {
    await _open(t);
    await _tap(t, _control('스톱워치'));
    final dial = find.byType(OneUiClockDial);
    final overflow = _control('스톱워치 더보기');
    final menu = find.byType(OneUiDropdownMenu<bool>);
    await _tap(t, overflow);
    expect(t.getRect(menu).left * 3, closeTo(546, .01));
    expect(t.getRect(menu).top * 3, closeTo(175, .01));
    expect(t.getSize(menu), const Size(168, 44));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(menu, findsNothing);
    expect(dial, findsOneWidget);
    for (final analog in [false, true]) {
      await _tap(t, overflow);
      await _tap(t, find.descendant(of: menu, matching: find.text('설정')));
      expect(find.text('스톱워치 설정'), findsOneWidget);
      await _tap(t, find.text(analog ? '아날로그 보기' : '디지털 보기'));
      expect(dial, analog ? findsOneWidget : findsNothing);
    }
  });

  testWidgets('S25 Stopwatch Start fades on hold and cancel at a fixed size', (
    t,
  ) async {
    await _open(t);
    await _tap(t, _control('스톱워치'));
    final start = _control('시작');
    final bounds = t.getRect(start);
    final transition = find.descendant(
      of: start,
      matching: find.byType(ScaleTransition),
    );
    final feedback = find.descendant(
      of: start,
      matching: find.byType(AnimatedContainer),
    );
    final paint = find.descendant(
      of: feedback,
      matching: find.byType(DecoratedBox),
    );
    Color composed() {
      final overlay =
          (t.widget<DecoratedBox>(paint).decoration as ShapeDecoration).color;
      final fill = _actionFill(t, start);
      return overlay == null ? fill : Color.alphaBlend(overlay, fill);
    }

    final rest = composed();
    expect(rest, const Color(0xFFC8C8F6));
    final gesture = await t.startGesture(bounds.center);
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    final halfway = composed();
    expect(halfway.toARGB32(), 0xFFBEBEE9);
    await t.pump(const Duration(milliseconds: 50));
    expect(composed().toARGB32(), 0xFFB4B4DD);
    expect(t.widget<ScaleTransition>(transition).scale.value, 1);
    expect(t.getRect(start), bounds);
    await gesture.cancel();
    await t.pump();
    await t.pump(const Duration(milliseconds: 150));
    expect(composed().toARGB32(), halfway.toARGB32());
    await t.pump(const Duration(milliseconds: 150));
    expect(composed(), rest);
    expect(_control('중지'), findsNothing);
  });

  testWidgets('digital stopwatch centers its stopped readout at the dial', (
    t,
  ) async {
    await _open(t);
    await _tap(t, _control('스톱워치'));
    final dial = find.byType(OneUiClockDial);
    final dialCenter = t.getCenter(dial);
    await t.drag(dial, const Offset(-260, 0));
    await t.pumpAndSettle();
    expect(dial, findsNothing);
    final readout = find.text('00:00.00');
    expect(t.getCenter(readout).dy, closeTo(dialCenter.dy + 1.27, .1));
    final style = t.widget<Text>(readout).style!;
    expect(style.fontFamily, 'sec-num-fixed');
    expect(style.fontSize, 44);
    expect(style.fontVariations, const [FontVariation('wght', 600)]);
  });

  testWidgets('analog and digital views share split, overall and paused time', (
    t,
  ) async {
    await _open(t);
    await _tap(t, _control('스톱워치'));
    final dial = find.byType(OneUiClockDial);
    final tab = _control('스톱워치');
    final icon = find.descendant(of: tab, matching: find.byType(OneUiIcon));
    expect(t.getCenter(icon).dy * 3, closeTo(2231, .01));
    expect(t.getCenter(tab).dy * 3, closeTo(2232, .01));
    expect(t.getSize(dial), const Size.square(274));
    expect(t.getCenter(dial).dy, closeTo(259.17, .5));
    expect(t.getSize(_control('시작')), const Size.square(98));
    expect(t.getCenter(_control('구간 기록')).dx, closeTo(77.67, .5));
    expect(t.widget<OneUiTappable>(_control('구간 기록')).onTap, isNull);
    expect(t.getCenter(_control('시작')).dx, closeTo(282.33, .5));
    expect(t.getCenter(_control('시작')).dy, closeTo(643, 1));
    expect(t.getCenter(find.text('00:00.00')).dy, closeTo(223, 1));
    await t.tap(_control('시작'));
    await t.pump();
    final stopFill = _actionFill(t, _control('중지'));
    expect(
      t.getCenter(_control('스톱워치')).dy - t.getCenter(_control('중지')).dy,
      closeTo(101, 2),
    );
    // StopwatchButtonsKt uses the opaque stopwatch_stop_button_circle_bg.
    expect(stopFill, const Color(0xFFF7D8D7));
    expect(stopFill, isNot(_actionFill(t, _control('랩'))));
    await t.pump(const Duration(milliseconds: 800));
    await t.tap(_control('랩'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 2310));
    await t.tap(_control('랩'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 340));
    await _tap(t, _control('중지'));
    final latest = find.byKey(const ValueKey('lap-2'));
    expect(_actionFill(t, _control('계속')), const Color(0xFFC8C8F6));
    expect(_actionFill(t, _control('초기화')).toARGB32(), 0xD6FFFFFF);
    expect(find.bySemanticsLabel(RegExp('랩 2, 최장 구간')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('랩 1, 최단 구간')), findsOneWidget);
    final fields = find.descendant(of: latest, matching: find.byType(Text));
    final rowColors = t
        .widgetList<Text>(fields)
        .map((text) => text.style!.color);
    expect(rowColors.toSet(), hasLength(1));
    expect(rowColors.first!.r, greaterThan(rowColors.first!.b));
    final shortLabel = find.descendant(
      of: find.byKey(const ValueKey('lap-1')),
      matching: find.text('01'),
    );
    final shortColor = t.widget<Text>(shortLabel).style!.color!;
    expect(shortColor.b, greaterThan(shortColor.r));
    for (final (i, x) in [96, 176, 256].indexed) {
      expect(t.getCenter(fields.at(i)).dx, closeTo(x, 1));
    }
    expect(t.getCenter(latest).dy, closeTo(445, 2));
    expect(
      t.getTopLeft(latest).dy,
      lessThan(t.getTopLeft(find.byKey(const ValueKey('lap-1'))).dy),
    );
    expect(
      find.descendant(of: latest, matching: find.text('00:02.31')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: latest, matching: find.text('00:03.11')),
      findsOneWidget,
    );
    await t.drag(dial, const Offset(-260, 0));
    await t.pumpAndSettle();
    expect(dial, findsNothing);
    expect(find.text('00:03.45'), findsOneWidget);
    expect(find.text('00:02.31'), findsOneWidget);
    await _tap(t, _control('초기화'));
    expect(latest, findsNothing);
    expect(find.text('00:00.00'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('laps with equal displayed splits share a neutral rank', (
    t,
  ) async {
    await _open(t);
    await _tap(t, _control('스톱워치'));
    await t.tap(_control('시작'));
    await t.pump();
    for (final microseconds in [801000, 807000]) {
      await t.pump(Duration(microseconds: microseconds));
      await t.tap(_control('랩'));
      await t.pump();
    }
    expect(find.bySemanticsLabel(RegExp('최[단장] 구간')), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp('랩 2, 구간 기록 00:00.80')),
      findsOneWidget,
    );
    await t.tap(_control('중지'));
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('older laps scroll into view on a small screen with large text', (
    t,
  ) async {
    await _open(t, size: const Size(280, 600), scale: 1.6);
    await _tap(t, _control('스톱워치'));
    await t.ensureVisible(_control('시작'));
    await t.tap(_control('시작'));
    await t.pump();
    for (var i = 1; i <= 8; i++) {
      await t.pump(Duration(milliseconds: 800 + 10 * i));
      await t.tap(_control('랩'));
      await t.pump();
    }
    await _tap(t, _control('중지'));
    final latest = find.byKey(const ValueKey('lap-8'));
    final oldest = find.byKey(const ValueKey('lap-1'));
    expect(t.getSize(latest).height, closeTo(44.8, 1));
    final list = find.byWidget(
      find
          .ancestor(of: latest, matching: find.byType(ListView))
          .evaluate()
          .single
          .widget,
    );
    await t.dragUntilVisible(oldest, list, const Offset(0, -64));
    await t.pumpAndSettle();
    expect(oldest.hitTestable(), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a long-hidden expired timer accepts a full extra minute', (
    t,
  ) async {
    await _open(t);
    await _tap(t, _control('타이머'));
    expect(_control('초기화'), findsNothing);
    final firstWheel = find.byWidgetPredicate(
      (w) => w is OneUiWheelPicker && w.semanticLabel == '시간',
    );
    final firstWheelWidget = t.widget<OneUiWheelPicker>(firstWheel);
    expect(firstWheelWidget.initialIndex, 1);
    expect(firstWheelWidget.style, OneUiWheelPickerStyle.flat);
    expect(firstWheelWidget.selectedTextStyle!.fontFamily, 'sec-num-fixed');
    expect(firstWheelWidget.selectedTextStyle!.fontSize, 40);
    expect(firstWheelWidget.unselectedTextStyle!.fontSize, 40);
    expect(firstWheelWidget.unselectedTextStyle!.color!.a, closeTo(.20, .001));
    expect(firstWheelWidget.selectedTextStyle!.fontVariations, const [
      FontVariation('wght', 600),
    ]);
    final wheelSlot = find.byKey(const ValueKey('timer-wheel-시간'));
    expect(t.getTopLeft(wheelSlot).dx, closeTo(41.33, .4));
    expect(t.getTopLeft(wheelSlot).dy, closeTo(143, .5));
    expect(t.getSize(firstWheel).height, 222);
    final separators = find.byKey(const ValueKey('timer-time-separator'));
    expect(separators, findsNWidgets(2));
    final separatorDots = find.descendant(
      of: separators.first,
      matching: find.byType(DecoratedBox),
    );
    expect(t.getSize(separatorDots.first), const Size.square(7));
    expect(
      t.getCenter(separatorDots.last).dy - t.getCenter(separatorDots.first).dy,
      closeTo(18.17, .02),
    );
    expect(t.getCenter(_control('시작')).dx, 180);
    expect(t.getCenter(_control('시작')).dy, closeTo(642, 1));
    final preset = _control('10분');
    expect(t.getSize(preset), const Size(92, 52));
    expect(t.getCenter(preset).dx, closeTo(70, .5));
    expect(t.getCenter(preset).dy, closeTo(453, .5));
    await _tap(t, find.text('00:10:00'));
    await _tap(t, _control('시작'));
    final dial = find.byType(OneUiClockDial);
    expect(t.getSize(dial), const Size.square(272));
    expect(t.getCenter(dial).dy, closeTo(258.33, .5));
    final pause = _control('일시정지');
    expect(t.getSize(pause), const Size.square(98));
    // TimerBtnView centers a 90dp spacer between two 98dp circles.
    expect(t.getCenter(pause).dx, 274);
    expect(_actionFill(t, pause), isNot(_actionFill(t, _control('취소'))));
    await _tap(t, _control('알람'));
    await t.pump(const Duration(minutes: 15));
    await _tap(t, _control('타이머'));
    expect(find.text('0:00'), findsOneWidget);
    await _tap(t, _control('1분 추가'));
    expect(find.text('1:00'), findsOneWidget);
    await _tap(t, _control('계속'));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('0:58'), findsOneWidget);
    await _tap(t, _control('다시 시작'));
    expect(find.text('11:00'), findsOneWidget);
    await _tap(t, _control('취소'));
    expect(find.byType(OneUiWheelPicker), findsNWidgets(3));
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('timer presets can be created and removed from the menu', (
    t,
  ) async {
    await _open(t);
    await _tap(t, _control('타이머'));
    await _tap(t, _control('타이머 더보기'));
    await _tap(t, find.text('자주 쓰는 시간 추가'));
    expect(find.text('01:00:00'), findsOneWidget);
    await _tap(t, _control('10분'));
    expect(t.widget<OneUiTappable>(_control('10분')).semanticsSelected, isTrue);
    expect(t.widget<OneUiTappable>(_control('1시간')).semanticsSelected, isFalse);
    await _tap(t, _control('타이머 더보기'));
    await _tap(t, find.text('자주 쓰는 시간 삭제'));
    await _tap(t, find.text('1시간'));
    await _tap(t, find.text('삭제'));
    expect(find.text('01:00:00'), findsNothing);
    expect(_control('10분'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });

  for (final size in [const Size(280, 600), const Size(780, 360)]) {
    testWidgets('clock controls remain reachable with large text at $size', (
      t,
    ) async {
      await _open(t, size: size, scale: 2);
      for (final label in ['스톱워치', '타이머']) {
        await _tap(t, _control(label));
        if (label == '타이머') {
          final caption = t.getRect(find.text('시간'));
          final hours = t.getRect(find.byKey(const ValueKey('timer-wheel-시간')));
          expect(caption.width, lessThanOrEqualTo(hours.width));
          expect(caption.height, lessThanOrEqualTo(20));
        }
        final start = _control('시작');
        final view = find
            .ancestor(of: start, matching: find.byType(SingleChildScrollView))
            .first;
        final scroll = find
            .descendant(of: view, matching: find.byType(Scrollable))
            .first;
        final position = t.state<ScrollableState>(scroll).position;
        if (size.height == 360) {
          expect(position.maxScrollExtent, greaterThan(0));
          expect(position.physics.shouldAcceptUserOffset(position), isTrue);
        }
        await t.ensureVisible(start);
        await t.tap(start);
        await t.pump();
        await t.pump(const Duration(milliseconds: 700));
        await _tap(t, _control(label == '스톱워치' ? '중지' : '일시정지'));
        expect(find.text('계속'), findsOneWidget);
        expect(t.takeException(), isNull);
      }
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
}
