import 'dart:ui' show Scene, SemanticsUpdate;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

// A second framework view sharing the test engine but no render target.
class _OtherWindow extends TestFlutterView {
  _OtherWindow(TestFlutterView first)
    : super(
        view: first,
        display: first.display,
        platformDispatcher: first.platformDispatcher,
      );
  @override
  int get viewId => 102;
  @override
  void render(Scene scene, {Size? size}) {}
  @override
  void updateSemantics(SemanticsUpdate update) {}
}

const _start = Offset(150, 310);
const _behavior = OneUiScrollBehavior();

Widget _wrap(
  Widget child, {
  ScrollBehavior behavior = _behavior,
  double slop = 8,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: MediaQuery(
    data: MediaQueryData(
      gestureSettings: DeviceGestureSettings(touchSlop: slop),
    ),
    child: ScrollConfiguration(behavior: behavior, child: child),
  ),
);

Widget _list(ScrollController c, {VoidCallback? tap}) => ListView(
  controller: c,
  children: [
    if (tap != null)
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: const SizedBox(height: 8000),
      )
    else
      const SizedBox(height: 8000),
  ],
);

ScrollController _controller() {
  final c = ScrollController(initialScrollOffset: 1000);
  addTearDown(c.dispose);
  return c;
}

Future<TestGesture> _drag(
  WidgetTester t, {
  TestFlutterView? view,
  Offset start = _start,
  Offset step = const Offset(0, -4),
  int frames = 15,
}) async {
  final gesture = await t.startGesture(start, view: view);
  await t.pump();
  for (var i = 1; i <= frames; i++) {
    await gesture.moveBy(
      step,
      view: view,
      timeStamp: Duration(milliseconds: i * 10),
    );
  }
  return gesture;
}

void main() {
  testWidgets('only the part of a large first move beyond slop scrolls', (
    t,
  ) async {
    final c = _controller();
    await t.pumpWidget(_wrap(_list(c)));
    final g = await _drag(t, step: const Offset(0, -120), frames: 1);
    expect(c.offset, 1112);
    await g.up();
    await t.pumpAndSettle();
    expect(c.offset, 1112);
  });
  testWidgets('a tap stays a tap, a competing drag pays slop only once', (
    t,
  ) async {
    final c = _controller();
    var taps = 0;
    await t.pumpWidget(_wrap(_list(c, tap: () => taps++)));
    final tap = await _drag(t, step: const Offset(0, -2), frames: 3);
    await tap.up();
    expect(taps, 1);
    expect(c.offset, 1000);
    final g = await _drag(t, step: const Offset(0, -5));
    expect(c.offset, 1065); // tap lost the contest on the second 5dp move
    await g.cancel();
    await t.pumpAndSettle();
    expect(c.offset, 1065);
    expect(taps, 1);
  });
  testWidgets('retouching a running fling immediately takes over', (t) async {
    final c = _controller();
    await t.pumpWidget(_wrap(_list(c)));
    final fling = await _drag(t);
    await fling.up(timeStamp: const Duration(milliseconds: 155));
    await t.pump();
    await t.pump(const Duration(milliseconds: 20));
    expect(c.position.isScrollingNotifier.value, isTrue);
    final at = c.offset;
    final g = await _drag(t, step: const Offset(0, 3), frames: 1);
    expect(c.offset, closeTo(at - 3, .01));
    await g.cancel();
    await t.pumpAndSettle();
    expect(c.offset, closeTo(at - 3, .01));
  });
  testWidgets('a shared controller does not couple touch sequences', (t) async {
    final c = _controller();
    await t.pumpWidget(
      _wrap(
        Row(
          children: [
            Expanded(child: _list(c)),
            Expanded(child: _list(c)),
          ],
        ),
      ),
    );
    final positions = c.positions.toList();
    final a = await _drag(t);
    final b = await _drag(t, start: const Offset(620, 310));
    await a.cancel();
    await b.up(timeStamp: const Duration(milliseconds: 155));
    await t.pumpAndSettle();
    expect(positions.first.pixels, 1052);
    expect(positions.last.pixels, greaterThan(1052));
    c.jumpTo(500);
    expect(c.positions.map((p) => p.pixels), [500, 500]);
  });
  testWidgets(
    'two Flutter views can observe different slop and cancellations',
    (t) async {
      final a = _controller(), b = _controller();
      final other = _OtherWindow(t.view);
      await t.pumpWidget(
        ViewCollection(
          views: [
            View(view: t.view, child: _wrap(_list(a))),
            View(view: other, child: _wrap(_list(b), slop: 12)),
          ],
        ),
        wrapWithView: false,
      );
      final first = await _drag(t);
      final second = await _drag(t, view: other);
      expect(a.offset, 1052);
      expect(b.offset, 1048);
      await first.cancel();
      await second.up(
        view: other,
        timeStamp: const Duration(milliseconds: 155),
      );
      await t.pumpAndSettle();
      expect(a.offset, 1052);
      expect(b.offset, greaterThan(1048));
    },
  );
  testWidgets('a second finger can carry on after the first cancels', (
    t,
  ) async {
    final c = _controller();
    await t.pumpWidget(_wrap(_list(c)));
    final first = await _drag(t);
    final second = await t.startGesture(const Offset(220, 400));
    await first.cancel();
    final at = c.offset;
    await second.moveBy(
      const Offset(0, -4),
      timeStamp: const Duration(milliseconds: 10),
    );
    expect(c.offset, at + 4);
    await second.cancel();
    await t.pumpAndSettle();
    expect(c.offset, at + 4);
  });
  testWidgets('a child list does not change horizontal paging', (t) async {
    final c = _controller();
    final page = PageController();
    addTearDown(page.dispose);
    await t.pumpWidget(
      _wrap(
        PageView(
          controller: page,
          children: [_list(c), const SizedBox.expand()],
        ),
      ),
    );
    final g = await _drag(
      t,
      start: const Offset(740, 320),
      step: const Offset(-40, 0),
    );
    await g.up(timeStamp: const Duration(milliseconds: 155));
    await t.pumpAndSettle();
    expect(page.page, 1);
    page.jumpToPage(0);
    await t.pumpAndSettle();
    expect(c.offset, 1000);
  });
  testWidgets('a nested vertical list uses only the winning scrollable', (
    t,
  ) async {
    final outer = ScrollController();
    addTearDown(outer.dispose);
    final inner = _controller();
    await t.pumpWidget(
      _wrap(
        ListView(
          controller: outer,
          children: [SizedBox(height: 2000, child: _list(inner))],
        ),
      ),
    );
    final g = await _drag(t, step: const Offset(0, -5));
    await g.cancel();
    await t.pumpAndSettle();
    expect(outer.offset, 0);
    expect(inner.offset, 1065);
  });
  testWidgets(
    'when both decorations are disabled the framework sees the raw drag',
    (t) async {
      final c = _controller();
      await t.pumpWidget(
        _wrap(
          _list(c),
          behavior: _behavior.copyWith(scrollbars: false, overscroll: false),
        ),
      );
      final g = await _drag(t);
      expect(c.offset, 1060);
      await g.up(timeStamp: const Duration(milliseconds: 155));
      await t.pumpAndSettle();
      expect(c.offset, greaterThan(1060));
    },
  );
}
