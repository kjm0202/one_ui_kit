import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _thread({
  required List<Widget> children,
  double width = 360,
  double scale = 1,
  bool dark = false,
  TextDirection direction = TextDirection.ltr,
}) => Directionality(
  textDirection: direction,
  child: MediaQuery(
    data: MediaQueryData(
      platformBrightness: dark ? Brightness.dark : Brightness.light,
      textScaler: TextScaler.linear(scale),
    ),
    child: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: width,
        child: ListView(children: children),
      ),
    ),
  ),
);

Finder _bubble(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(DecoratedBox));

void main() {
  testWidgets('places timestamps on the inside of both message rows', (
    tester,
  ) async {
    await tester.pumpWidget(
      _thread(
        children: const [
          OneUiMessageDateSeparator(label: 'Friday'),
          OneUiMessageBubble(text: 'Hi', outgoing: false, time: '10:10'),
          OneUiMessageBubble(text: 'Hello', outgoing: true, time: '10:11'),
        ],
      ),
    );
    final incoming = tester.getRect(_bubble('Hi'));
    final outgoing = tester.getRect(_bubble('Hello'));
    expect(tester.getCenter(find.text('Friday')).dx, 180);
    expect(incoming.left, 24);
    expect(incoming.top, 57);
    expect(tester.getBottomLeft(find.text('10:10')).dy, incoming.bottom);
    expect(outgoing.right, 340);
    expect(tester.getTopLeft(find.text('10:10')).dx, incoming.right + 4);
    expect(tester.getTopRight(find.text('10:11')).dx, outgoing.left - 6);
  });

  testWidgets(
    'same-day rows are 18 dp apart and date groups stay 57 dp apart',
    (tester) async {
      await tester.pumpWidget(
        _thread(
          children: const [
            OneUiMessageDateSeparator(label: 'Monday', first: true),
            OneUiMessageBubble(
              text: 'One\ntwo',
              outgoing: false,
              time: '09:10',
            ),
            OneUiMessageBubble(
              text: 'Three\nfour',
              outgoing: false,
              time: '09:11',
            ),
            OneUiMessageBubble(text: 'OK', outgoing: true, time: '09:13'),
            OneUiMessageDateSeparator(label: 'Tuesday'),
            OneUiMessageBubble(text: 'Next', outgoing: false, time: '08:01'),
          ],
        ),
      );
      final first = tester.getRect(_bubble('One\ntwo'));
      final second = tester.getRect(_bubble('Three\nfour'));
      final reply = tester.getRect(_bubble('OK'));
      final date = tester.getRect(find.text('Tuesday'));
      final next = tester.getRect(_bubble('Next'));
      expect(first.top, 53);
      expect(first.height, 48);
      expect(second.height, 48);
      expect(reply.height, 32);
      expect(tester.getCenter(find.text('OK')).dy, reply.center.dy);
      expect(second.top - first.bottom, 18);
      expect(reply.top - second.bottom, 18);
      expect(date.top - reply.bottom, 20);
      expect(next.top - date.bottom, 20);
      expect(next.top - reply.bottom, 57);
    },
  );

  testWidgets('multiline text has 4 dp padding above and below', (
    tester,
  ) async {
    for (final lines in [2, 3, 4, 5]) {
      final message = List.filled(lines, 'Test').join('\n');
      await tester.pumpWidget(
        _thread(children: [OneUiMessageBubble(text: message, outgoing: true)]),
      );
      final bubble = tester.getRect(_bubble(message));
      final text = tester.getRect(find.text(message));
      expect(text.top - bubble.top, 4);
      expect(bubble.bottom - text.bottom, 4);
      expect(bubble.height, 20 * lines + 8);
      // The S25 two-line reference is 144 px. Two earlier longer
      // samples included two additional pixels of font metrics.
      if (lines == 2) expect(bubble.height * 3, 144);
      if (lines == 4) expect(bubble.height * 3, closeTo(266, 2));
      if (lines == 5) expect(bubble.height * 3, closeTo(326, 2));
    }
  });

  testWidgets('groups continuations and mirrors alignment in RTL', (
    tester,
  ) async {
    await tester.pumpWidget(
      _thread(
        dark: true,
        direction: TextDirection.rtl,
        children: const [
          OneUiMessageBubble(text: 'A', outgoing: false, continues: true),
          OneUiMessageBubble(text: 'B', outgoing: false, grouped: true),
        ],
      ),
    );
    final first = tester.getRect(_bubble('A'));
    final second = tester.getRect(_bubble('B'));
    expect(first.right, 336);
    expect(second.right, first.right);
    expect(second.top - first.bottom, 2);
    final decoration =
        tester.widget<DecoratedBox>(_bubble('B')).decoration as BoxDecoration;
    expect(decoration.color, const Color(0xFF454545));
    expect(
      decoration.borderRadius,
      const BorderRadius.vertical(
        top: Radius.circular(3),
        bottom: Radius.circular(16),
      ),
    );
    final firstDecoration =
        tester.widget<DecoratedBox>(_bubble('A')).decoration as BoxDecoration;
    expect(
      firstDecoration.borderRadius,
      const BorderRadius.vertical(
        top: Radius.circular(16),
        bottom: Radius.circular(3),
      ),
    );
    final press = await tester.startGesture(second.center);
    await tester.pump();
    expect(
      (tester.widget<DecoratedBox>(_bubble('B')).decoration as BoxDecoration)
          .color,
      Color.alphaBlend(const Color(0x29000000), const Color(0xFF454545)),
    );
    await press.up();
    await tester.pump();
    expect(
      (tester.widget<DecoratedBox>(_bubble('B')).decoration as BoxDecoration)
          .color,
      const Color(0xFF454545),
    );
  });

  testWidgets('caps text bubbles at the phone layout widths', (tester) async {
    const message = 'A long message that has to wrap across several lines.';
    for (final (width, limit) in [
      (320.0, 218.0),
      (360.0, 258.0),
      (411.0, 309.0),
    ]) {
      await tester.pumpWidget(
        _thread(
          width: width,
          children: const [OneUiMessageBubble(text: message, outgoing: true)],
        ),
      );
      expect(tester.getSize(_bubble(message)).width, lessThanOrEqualTo(limit));
    }
  });

  testWidgets('wraps long messages and scaled time within a narrow row', (
    tester,
  ) async {
    await tester.pumpWidget(
      _thread(
        width: 280,
        scale: 2,
        children: const [
          OneUiMessageBubble(
            text: 'See you tomorrow',
            outgoing: true,
            time: '10:15 AM',
          ),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
    final message = tester.getRect(_bubble('See you tomorrow'));
    final time = tester.getRect(find.text('10:15 AM'));
    expect(message.height, greaterThan(60));
    expect(time.left, greaterThanOrEqualTo(20));
    expect(time.right, lessThan(message.left));
  });
}
