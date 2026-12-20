import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _handle = ValueKey('one_ui_sheet_drag_handle');

Future<BuildContext> _host(
  WidgetTester tester, {
  bool reduced = false,
  TextDirection direction = TextDirection.ltr,
}) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: reduced);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  late BuildContext context;
  await tester.pumpWidget(
    OneUiApp(
      home: Directionality(
        textDirection: direction,
        child: Builder(
          builder: (c) {
            context = c;
            return const SizedBox.expand();
          },
        ),
      ),
    ),
  );
  return context;
}

Widget _scrollingContent(ScrollController controller, {bool reverse = false}) =>
    SizedBox(
      height: 260,
      child: ListView.builder(
        controller: controller,
        reverse: reverse,
        itemCount: 40,
        itemExtent: 36,
        itemBuilder: (_, index) => Text('Row $index'),
      ),
    );

void main() {
  testWidgets('sheet and list share the remaining drag at their top edges', (
    tester,
  ) async {
    final context = await _host(tester, reduced: true);
    final scroll = ScrollController(initialScrollOffset: 84);
    addTearDown(scroll.dispose);
    final closed = showOneUiBottomSheet<void>(
      context: context,
      builder: (_) => _scrollingContent(scroll),
    );
    await tester.pumpAndSettle();
    final handle = find.byKey(_handle);
    final origin = tester.getCenter(handle);
    final drag = await tester.startGesture(
      tester.getCenter(find.byType(ListView)),
    );
    await drag.moveBy(const Offset(0, 32));
    await tester.pump();
    expect(tester.getCenter(handle), origin);
    expect(scroll.offset, greaterThan(0));

    await drag.moveBy(Offset(0, scroll.offset + 28));
    await tester.pump();
    expect(scroll.offset, closeTo(scroll.position.minScrollExtent, .001));
    expect(tester.getCenter(handle).dy, closeTo(origin.dy + 28, .01));

    await drag.moveBy(const Offset(0, -40));
    await tester.pump();
    expect(tester.getCenter(handle), origin);
    expect(scroll.offset, closeTo(scroll.position.minScrollExtent + 12, .01));
    await drag.cancel();
    await tester.pumpAndSettle();
    expect(tester.getCenter(handle), origin);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await closed;
  });

  testWidgets('downward drag from the top of a reverse list can be cancelled', (
    tester,
  ) async {
    final context = await _host(tester, direction: TextDirection.rtl);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final closed = showOneUiBottomSheet<void>(
      context: context,
      builder: (_) => _scrollingContent(scroll, reverse: true),
    );
    await tester.pumpAndSettle();
    final edge = scroll.position.maxScrollExtent;
    scroll.jumpTo(edge);
    await tester.pump();
    expect(
      Directionality.of(tester.element(find.byType(ListView))),
      TextDirection.rtl,
    );
    final handle = find.byKey(_handle);
    final origin = tester.getCenter(handle);
    final drag = await tester.startGesture(
      tester.getCenter(find.byType(ListView)),
    );
    await drag.moveBy(const Offset(0, 24));
    await drag.moveBy(const Offset(0, 42));
    await tester.pump();
    final dragged = tester.getCenter(handle);
    expect(dragged.dy, inInclusiveRange(origin.dy + 42, origin.dy + 66));
    expect(scroll.offset, edge);
    await drag.cancel();
    await tester.pump();
    expect(tester.getCenter(handle), dragged);
    await tester.pump(const Duration(milliseconds: 16));
    expect(
      tester.getCenter(handle).dy,
      inExclusiveRange(origin.dy, dragged.dy),
    );
    await tester.pumpAndSettle();
    expect(tester.getCenter(handle), origin);
    expect(scroll.offset, edge);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await closed;
  });

  testWidgets('a large drag from the list top dismisses the sheet', (
    tester,
  ) async {
    final context = await _host(tester, reduced: true);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final closed = showOneUiBottomSheet<void>(
      context: context,
      builder: (_) => _scrollingContent(scroll),
    );
    await tester.pumpAndSettle();
    final drag = await tester.startGesture(
      tester.getCenter(find.byType(ListView)),
    );
    await drag.moveBy(const Offset(0, 24));
    await drag.moveBy(const Offset(0, 120));
    await tester.pump();
    expect(scroll.offset, 0);
    await drag.up();
    await tester.pumpAndSettle();
    expect(find.byType(OneUiBottomSheet), findsNothing);
    await closed;
  });

  testWidgets('a value wheel retains its gesture at its boundary', (
    tester,
  ) async {
    final context = await _host(tester, reduced: true);
    final wheel = FixedExtentScrollController();
    addTearDown(wheel.dispose);
    final closed = showOneUiBottomSheet<void>(
      context: context,
      builder: (_) => SizedBox(
        height: 180,
        child: ListWheelScrollView.useDelegate(
          controller: wheel,
          physics: const FixedExtentScrollPhysics(),
          itemExtent: 36,
          childDelegate: ListWheelChildBuilderDelegate(
            childCount: 8,
            builder: (_, index) => Text('Value $index'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final center = tester.getCenter(find.byKey(_handle));
    await tester.drag(find.byType(ListWheelScrollView), const Offset(0, 96));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.byKey(_handle)), center);
    expect(wheel.selectedItem, 0);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await closed;
  });
}
