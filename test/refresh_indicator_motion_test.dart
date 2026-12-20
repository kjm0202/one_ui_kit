import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _clamping = AlwaysScrollableScrollPhysics(
  parent: ClampingScrollPhysics(),
);

Finder get _spinner => find.byType(OneUiCircularProgressIndicator);
Finder get _arrow => find.byWidgetPredicate(
  (widget) => widget is OneUiIcon && widget.icon == OneUiIcons.refresh,
);

Widget _host(Widget child, {bool reduced = false}) => OneUiApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: OneUiScaffold(body: child),
    ),
  ),
);

void main() {
  testWidgets(
    'an accessibility refresh starts four stationary dots at the leading edge',
    (tester) async {
      final accessibility = tester.ensureSemantics();
      const boundary = ValueKey('refresh snapshot');
      const refreshAction = CustomSemanticsAction(label: 'Reload feed');
      final finish = Completer<void>();
      var calls = 0;
      await tester.pumpWidget(
        _host(
          RepaintBoundary(
            key: boundary,
            child: OneUiRefreshIndicator(
              refreshActionLabel: 'Reload feed',
              semanticsLabel: 'Loading feed',
              onRefresh: () {
                calls++;
                return finish.future;
              },
              child: ListView(
                reverse: true,
                physics: _clamping,
                children: const [SizedBox(height: 1000)],
              ),
            ),
          ),
          reduced: true,
        ),
      );
      await tester.pumpAndSettle();
      final actionNode = tester.getSemantics(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              (widget.properties.customSemanticsActions?.containsKey(
                    refreshAction,
                  ) ??
                  false),
        ),
      );
      final id = CustomSemanticsAction.getIdentifier(refreshAction);
      expect(
        actionNode.getSemanticsData().customSemanticsActionIds,
        contains(id),
      );
      actionNode.owner!.performAction(
        actionNode.id,
        ui.SemanticsAction.customAction,
        id,
      );
      await tester.pump();
      expect(calls, 1);
      expect(find.bySemanticsLabel('Loading feed'), findsOneWidget);
      final spinner = tester.widget<OneUiCircularProgressIndicator>(_spinner);
      expect(spinner.value, isNull);
      expect(spinner.size, 22);
      final viewport = tester.getRect(find.byType(ListView));
      final center = tester.getCenter(_spinner);
      expect(viewport.bottom - center.dy, 40);
      final snapshot = find.byKey(boundary);
      final local = center - tester.getTopLeft(snapshot);
      final image = (await tester.runAsync(() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(snapshot);
        final image = await boundary.toImage();
        final pixels = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        return (width: image.width, pixels: pixels, image: image);
      }))!;
      addTearDown(image.image.dispose);
      // The S25 gradients vary across each dot. These 1x samples are
      // slightly off-center on the 22dp refresh indicator.
      for (final (offset, rgb) in [
        (const Offset(7, 0), 0x66A9E5),
        (const Offset(-7, 0), 0x4C93ED),
        (const Offset(0, -7), 0x89CED0),
        (const Offset(0, 7), 0x50CF97),
      ]) {
        final point = local + offset;
        final pixel = (point.dy.round() * image.width + point.dx.round()) * 4;
        for (var channel = 0; channel < 3; channel++) {
          final expected = (rgb >> ((2 - channel) * 8)) & 0xff;
          expect(image.pixels.getUint8(pixel + channel), closeTo(expected, 2));
        }
      }
      finish.complete();
      await tester.pumpAndSettle();
      expect(_spinner, findsNothing);
      expect(find.bySemanticsLabel('Loading feed'), findsNothing);
      accessibility.dispose();
    },
  );

  testWidgets('a scroll jump cannot commit or undo the content offset', (
    tester,
  ) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    var calls = 0;
    await tester.pumpWidget(
      _host(
        OneUiRefreshIndicator(
          onRefresh: () async => calls++,
          child: ListView(
            controller: scroll,
            physics: _clamping,
            children: const [SizedBox(height: 1200)],
          ),
        ),
      ),
    );
    final list = find.byType(ListView);
    final gesture = await tester.startGesture(tester.getCenter(list));
    await gesture.moveBy(const Offset(0, 24));
    await gesture.moveBy(const Offset(0, 115));
    await tester.pump();
    expect(_arrow, findsOneWidget);
    final edge = tester.getTopLeft(list).dy;
    final before = tester.getCenter(_arrow).dy - edge;
    expect(before, greaterThan(40));
    expect(scroll.offset, 0);
    scroll.jumpTo(180);
    await tester.pump();
    expect(tester.getCenter(_arrow).dy - edge, closeTo(before, .01));
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.getCenter(_arrow).dy - edge, lessThan(before));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(scroll.offset, 180);
    expect(calls, 0);
    expect(_arrow, findsNothing);
  });

  testWidgets('nested refresh follows the requested viewport depth', (
    tester,
  ) async {
    const nested = ValueKey('nested list');
    final complete = Completer<void>();
    var calls = 0;
    Widget app(bool includeNested) => _host(
      OneUiRefreshIndicator(
        notificationPredicate: (event) =>
            event.depth == (includeNested ? 1 : 0),
        onRefresh: () {
          calls++;
          return complete.future;
        },
        child: ListView(
          physics: _clamping,
          children: [
            SizedBox(
              height: 320,
              child: ListView(
                key: nested,
                primary: false,
                physics: _clamping,
                children: const [SizedBox(height: 700)],
              ),
            ),
            const SizedBox(height: 700),
          ],
        ),
      ),
      reduced: true,
    );
    await tester.pumpWidget(app(false));
    await tester.drag(find.byKey(nested), const Offset(0, 125));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(_spinner, findsNothing);
    await tester.pumpWidget(app(true));
    await tester.drag(find.byKey(nested), const Offset(0, 125));
    await tester.pump();
    expect(calls, 1);
    expect(_spinner, findsOneWidget);
    complete.complete();
    await tester.pumpAndSettle();
  });

  testWidgets(
    'an unrelated same-depth scroll or pointer cancel leaves the pull intact',
    (tester) async {
      final left = ScrollController();
      final right = ScrollController();
      addTearDown(left.dispose);
      addTearDown(right.dispose);
      final completed = Completer<void>();
      var calls = 0;
      await tester.pumpWidget(
        _host(
          OneUiRefreshIndicator(
            onRefresh: () {
              calls++;
              return completed.future;
            },
            child: Row(
              children: [
                for (final controller in [left, right])
                  Expanded(
                    child: ListView(
                      controller: controller,
                      physics: _clamping,
                      children: const [SizedBox(height: 1200)],
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      final lists = find.byType(ListView);
      final first = await tester.startGesture(tester.getCenter(lists.first));
      await first.moveBy(const Offset(0, 24));
      await first.moveBy(const Offset(0, 92));
      await tester.pump();
      final armed = tester.getCenter(_arrow);
      final second = await tester.startGesture(tester.getCenter(lists.last));
      await second.moveBy(const Offset(0, 24));
      await second.moveBy(const Offset(0, 53));
      await tester.pump();
      expect(tester.getCenter(_arrow), armed);
      await second.cancel();
      await tester.pump();
      expect(tester.getCenter(_arrow), armed);
      right.jumpTo(130);
      await tester.pump();
      expect(tester.getCenter(_arrow), armed);
      expect(left.offset, 0);
      expect(right.offset, 130);
      await first.up();
      await tester.pump();
      expect(calls, 1);
      expect(tester.getCenter(_spinner), armed);
      completed.complete();
      await tester.pumpAndSettle();
      expect(left.offset, 0);
      expect(right.offset, 130);
    },
  );
}
