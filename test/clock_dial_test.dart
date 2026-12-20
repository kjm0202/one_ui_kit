import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _accent = Color(0xFF2468AC);

class _Marks extends TestRecordingCanvas {
  final strokes = <({Offset start, Offset end, Color color, double width})>[];
  final circles = <({Offset center, double radius, Color color})>[];

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) {
    strokes.add((
      start: p1,
      end: p2,
      color: Color(paint.color.toARGB32()),
      width: paint.strokeWidth,
    ));
  }

  @override
  void drawCircle(Offset center, double radius, Paint paint) {
    circles.add((
      center: center,
      radius: radius,
      color: Color(paint.color.toARGB32()),
    ));
  }
}

List<CustomPainter> _painters(WidgetTester tester) => tester
    .widgetList<CustomPaint>(
      find.descendant(
        of: find.byType(OneUiClockDial),
        matching: find.byType(CustomPaint),
      ),
    )
    .map((w) => w.painter!)
    .toList();

Widget _wrap(Widget child) => Directionality(
  textDirection: TextDirection.rtl,
  child: Center(child: child),
);

void main() {
  testWidgets('stopwatch wraps at one minute, preserves the face and lap', (
    tester,
  ) async {
    Future<void> sample(Duration elapsed) => tester.pumpWidget(
      _wrap(
        OneUiClockDial.stopwatch(
          elapsed: elapsed,
          lastLap: const Duration(seconds: 45),
          color: _accent,
          child: const Text('Elapsed'),
        ),
      ),
    );
    await sample(const Duration(minutes: 1, seconds: 15));
    final initial = _painters(tester);
    final size = tester.getSize(find.byType(OneUiClockDial));
    expect(size, const Size.square(258));
    final face = _Marks();
    initial.first.paint(face, size);
    expect(face.strokes, hasLength(60));
    expect(face.strokes.where((s) => s.color.a > .5), hasLength(12));

    final hands = _Marks();
    initial.last.paint(hands, size);
    final lap = hands.strokes[1];
    expect(lap.end.dx, lessThan(6));
    expect(lap.end.dy, closeTo(129, .001));
    expect(hands.strokes.last.end.dx, greaterThan(252));
    expect(hands.strokes.last.end.dy, closeTo(129, .001));
    expect(hands.strokes.last.color, _accent);

    await sample(const Duration(minutes: 1, seconds: 15, milliseconds: 50));
    final updated = _painters(tester);
    expect(updated.first.shouldRepaint(initial.first), isFalse);
    expect(updated.last.shouldRepaint(initial.last), isTrue);
    final moved = _Marks();
    updated.last.paint(moved, size);
    expect(moved.strokes[1], lap);
    expect(moved.strokes.last.end.dy, greaterThan(129));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('stopwatch face and hand match the stationary S25 proportions', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const OneUiClockDial.stopwatch(elapsed: Duration.zero, diameter: 274),
      ),
    );
    final painters = _painters(tester);
    const size = Size.square(274);
    const center = Offset(137, 137);
    final face = _Marks();
    painters.first.paint(face, size);
    expect(face.strokes, hasLength(60));
    for (var i = 0; i < face.strokes.length; i++) {
      final tick = face.strokes[i];
      final major = i % 5 == 0;
      final origin =
          center +
          (major ? const Offset(.50, 0) : const Offset(-1.39, -1.88)) / 3;
      expect((tick.start - origin).distance * 3, closeTo(385, .25));
      expect(
        (tick.end - origin).distance * 3,
        closeTo(major ? 410.5 : 410.4, .25),
      );
      expect(tick.width * 3, closeTo(7, .1));
      expect(tick.color.a, closeTo(major ? .865 : .104, .003));
    }

    final hand = _Marks();
    painters.last.paint(hand, size);
    final tail = hand.strokes[1];
    final shaft = hand.strokes[2];
    expect(tail.end, shaft.start);
    expect(tail.width * 3, closeTo(10, .2));
    expect(shaft.width * 3, closeTo(6.6, .1));
    expect(shaft.end.dy * 3, closeTo(13.15, .1));
    expect((hand.circles.last.center.dy - center.dy) * 3, closeTo(5, .1));
  });

  testWidgets(
    'built-in readout uses the same sample and retains custom child',
    (tester) async {
      final semantics = tester.ensureSemantics();
      const time = Duration(minutes: 1, seconds: 23, milliseconds: 456);
      await tester.pumpWidget(
        _wrap(const OneUiClockDial.stopwatch(elapsed: time, diameter: 274)),
      );
      final label = find.text('01:23.45');
      expect(label, findsOneWidget);
      expect(find.bySemanticsLabel('01:23.45'), findsOneWidget);
      expect(tester.widget<Text>(label).textDirection, TextDirection.ltr);
      final dial = find.byType(OneUiClockDial);
      expect(
        tester.getCenter(dial).dy - tester.getCenter(label).dy,
        closeTo(35.6, .1),
      );
      final defaultStyle = DefaultTextStyle.of(tester.element(label)).style;
      expect(defaultStyle.fontSize, 32);
      expect(defaultStyle.fontWeight, FontWeight.w500);
      expect(defaultStyle.fontFamily, 'sec-num-fixed');
      expect(defaultStyle.fontVariations, const [FontVariation('wght', 600)]);
      expect(tester.binding.hasScheduledFrame, isFalse);

      const custom = Text('Custom');
      await tester.pumpWidget(
        _wrap(const OneUiClockDial.stopwatch(elapsed: time, child: custom)),
      );
      final customLabel = find.byWidget(custom);
      expect(tester.getCenter(dial), tester.getCenter(customLabel));
      expect(
        DefaultTextStyle.of(tester.element(customLabel)).style.fontSize,
        30,
      );
      expect(find.text('01:23.45'), findsNothing);
      semantics.dispose();
    },
  );

  testWidgets(
    'countdown removes marks clockwise and keeps partial seconds visible',
    (tester) async {
      Future<_Marks> sample(double progress) async {
        await tester.pumpWidget(
          _wrap(
            OneUiClockDial.timer(
              progress: progress,
              color: _accent,
              child: const Text('3:00'),
            ),
          ),
        );
        final size = tester.getSize(find.byType(OneUiClockDial));
        expect(size, const Size.square(272));
        final ticks = _Marks();
        _painters(tester).single.paint(ticks, size);
        expect(ticks.strokes, hasLength(60));
        return ticks;
      }

      final half = await sample(.5);
      expect(half.strokes.first.end.dy, closeTo(0, .001));
      expect(half.strokes.first.color, isNot(_accent));
      expect(half.strokes[30].color, _accent);
      expect(half.strokes[30].end.dy, closeTo(272, .001));
      expect(
        half.strokes.where((line) => line.color == _accent),
        hasLength(30),
      );

      for (final (progress, count) in [
        (1.0, 60),
        (31 / 60, 31),
        (.0001, 1),
        (0.0, 0),
      ]) {
        final ticks = await sample(progress);
        expect(
          ticks.strokes.where((line) => line.color == _accent),
          hasLength(count),
        );
        expect(tester.binding.hasScheduledFrame, isFalse);
      }
    },
  );

  testWidgets('large readout stays accessible in a constrained dark dial', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        OneUiTheme(
          data: OneUiThemeData.dark(),
          child: MediaQuery(
            data: const MediaQueryData(
              textScaler: TextScaler.linear(2.5),
              disableAnimations: true,
            ),
            child: const SizedBox(
              width: 180,
              child: OneUiClockDial.timer(
                progress: .7,
                child: Text('11:59:59'),
              ),
            ),
          ),
        ),
      ),
    );
    final dial = tester.getRect(find.byType(OneUiClockDial));
    final readout = tester.getRect(find.text('11:59:59'));
    expect(dial.center, readout.center);
    expect(readout.width, lessThanOrEqualTo(180 * .71));
    expect(find.bySemanticsLabel('11:59:59'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
