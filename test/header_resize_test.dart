import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _list(
  ScrollController controller, {
  double height = 550,
  double extent = 189.3,
  double? physicsExtent,
  ScrollPhysics? parent,
  bool headerPhysics = true,
  bool reduceMotion = false,
  int rows = 48,
  bool secondHeader = false,
}) {
  return OneUiApp(
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 360,
            height: height,
            child: CustomScrollView(
              controller: controller,
              physics: headerPhysics
                  ? OneUiHeaderScrollPhysics(
                      collapseExtent: physicsExtent ?? extent,
                      parent: parent,
                    )
                  : null,
              slivers: [
                OneUiSliverAppBar(
                  title: 'Settings',
                  collapsedHeight: 60,
                  expandedHeight: 60 + extent,
                ),
                if (secondHeader)
                  OneUiSliverAppBar(
                    title: 'Secondary',
                    collapsedHeight: 60,
                    expandedHeight: 60 + extent,
                  ),
                SliverFixedExtentList(
                  itemExtent: 50,
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => Text('row $i'),
                    childCount: rows,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'collapsed header preserves its first row across both resize directions',
    (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_list(controller));
      for (final distanceIntoRows in [0.0, 140.0]) {
        controller.jumpTo(189.3 + distanceIntoRows);
        await tester.pump();
        final row = find.text('row 4');
        final y = tester.getTopLeft(row).dy;
        await tester.pumpWidget(_list(controller, height: 360, extent: 88));
        expect(controller.offset, closeTo(88 + distanceIntoRows, .001));
        expect(tester.getTopLeft(row).dy, closeTo(y, .001));
        await tester.pumpWidget(_list(controller));
        expect(tester.getTopLeft(row).dy, closeTo(y, .001));
      }
    },
  );

  testWidgets(
    'partial header preserves its fraction and explicit jumps take priority',
    (tester) async {
      final controller = ScrollController(initialScrollOffset: 189.3 / 2);
      addTearDown(controller.dispose);
      await tester.pumpWidget(_list(controller));
      await tester.pumpWidget(_list(controller, height: 360, extent: 88));
      expect(controller.offset, closeTo(44, .001));
      controller.jumpTo(32);
      await tester.pumpWidget(_list(controller));
      expect(controller.offset, 32);
      await tester.pumpWidget(_list(controller, height: 360, extent: 0));
      expect(controller.offset, 32);
      await tester.pumpWidget(_list(controller));
      expect(controller.offset, 32);
      await tester.pumpWidget(_list(controller, extent: 110));
      expect(controller.offset, 32);
    },
  );

  testWidgets('ordinary and mismatched physics preserve absolute offsets', (
    tester,
  ) async {
    final controller = ScrollController(initialScrollOffset: 220);
    addTearDown(controller.dispose);
    for (final usePhysics in [false, true]) {
      await tester.pumpWidget(
        _list(controller, headerPhysics: usePhysics, physicsExtent: 100),
      );
      await tester.pumpWidget(
        _list(
          controller,
          height: 360,
          extent: 88,
          headerPhysics: usePhysics,
          physicsExtent: 100,
        ),
      );
      expect(controller.offset, 220);
    }
  });

  testWidgets('only the leading header corrects a resized scroll view', (
    tester,
  ) async {
    final controller = ScrollController(initialScrollOffset: 550);
    addTearDown(controller.dispose);
    await tester.pumpWidget(_list(controller, secondHeader: true));
    await tester.pumpWidget(
      _list(controller, height: 360, extent: 88, secondHeader: true),
    );
    expect(controller.offset, closeTo(550 + 88 - 189.3, .001));
  });

  testWidgets('resizing in the same frame as a drag preserves collapse', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_list(controller));
    final drag = await tester.startGesture(
      tester.getCenter(find.byType(CustomScrollView)),
    );
    await drag.moveBy(const Offset(0, -120));
    await tester.pump(const Duration(milliseconds: 160));
    await drag.moveBy(const Offset(0, -12));
    final offsetBeforeResize = controller.offset;
    expect(offsetBeforeResize, inExclusiveRange(88, 189.3));
    await tester.pumpWidget(_list(controller, height: 360, extent: 88));
    expect(controller.offset, closeTo(offsetBeforeResize * 88 / 189.3, .001));
    final offsetAfterResize = controller.offset;
    await drag.moveBy(const Offset(0, 10));
    expect(controller.offset, closeTo(offsetAfterResize - 10, .001));
    await tester.pump(const Duration(milliseconds: 160));
    await drag.up();
    await tester.pumpAndSettle();
    expect(controller.offset, 88);
  });

  testWidgets('a resized header keeps settling toward its chosen endpoint', (
    tester,
  ) async {
    final controller = OneUiHeaderScrollController();
    addTearDown(controller.dispose);
    for (final expand in [false, true]) {
      await tester.pumpWidget(_list(controller, extent: 300));
      controller.jumpTo(expand ? 300 : 0);
      await tester.pump();
      final drag = await tester.startGesture(
        tester.getCenter(find.byType(CustomScrollView)),
      );
      await drag.moveBy(Offset(0, expand ? 210 : -210));
      await tester.pump(const Duration(milliseconds: 160));
      await drag.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      expect(controller.offset, inExclusiveRange(0, 300));

      await tester.pumpWidget(_list(controller, height: 370, extent: 75));
      for (var frame = 0; frame < 10; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(controller.offset, inInclusiveRange(0, 75));
      }
      await tester.pumpAndSettle();
      expect(controller.offset, closeTo(expand ? 0 : 75, .01));
    }
  });

  testWidgets('a resize preserves parent fling motion beyond the header', (
    tester,
  ) async {
    Future<List<double>> flingOffsets(bool headerPhysics) async {
      final controller = OneUiHeaderScrollController(initialScrollOffset: 500);
      addTearDown(controller.dispose);
      await tester.pumpWidget(_list(controller, headerPhysics: headerPhysics));
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -90),
        1300,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      await tester.pumpWidget(
        _list(controller, height: 400, headerPhysics: headerPhysics),
      );
      final offsets = [controller.offset];
      for (var frame = 0; frame < 10; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        offsets.add(controller.offset);
      }
      await tester.pumpAndSettle();
      offsets.add(controller.offset);
      await tester.pumpWidget(const SizedBox.shrink());
      return offsets;
    }

    final parent = await flingOffsets(false);
    expect(parent.last, greaterThan(parent.first));
    expect(await flingOffsets(true), orderedEquals(parent));
  });

  testWidgets('short content stays in bounds after the viewport grows', (
    tester,
  ) async {
    final controller = ScrollController(initialScrollOffset: 20);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _list(controller, height: 360, extent: 88, rows: 5),
    );
    expect(controller.position.outOfRange, isFalse);
    await tester.pumpWidget(_list(controller, height: 590, rows: 5));
    expect(controller.offset, lessThanOrEqualTo(20));
    await tester.pumpAndSettle();
    expect(controller.position.maxScrollExtent, 0);
    expect(controller.offset, 0);
  });

  testWidgets('short content preserves collapse when it gains room to scroll', (
    tester,
  ) async {
    final controller = OneUiHeaderScrollController(initialScrollOffset: 60);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _list(controller, height: 460, extent: 200, rows: 6),
    );
    expect(controller.position.maxScrollExtent, 100);
    await tester.pumpWidget(
      _list(controller, height: 304, extent: 100, rows: 6),
    );
    expect(controller.position.maxScrollExtent, 156);
    expect(controller.offset, closeTo(30, .001));
  });

  testWidgets('a fling can interrupt an Android stretch and enter the rows', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_list(controller));
    expect(find.byType(StretchEffect), findsOneWidget);
    final scroll = find.byType(CustomScrollView);
    final drag = await tester.startGesture(tester.getCenter(scroll));
    await drag.moveBy(const Offset(0, 100));
    await tester.pump(const Duration(milliseconds: 64));
    expect(controller.offset, 0);
    await drag.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.fling(scroll, const Offset(0, -85), 2000);
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(189.3));
  });

  testWidgets(
    'resizing during a bouncing edge pull leaves the drag in control',
    (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      const bouncing = BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      );
      await tester.pumpWidget(_list(controller, parent: bouncing));
      final drag = await tester.startGesture(
        tester.getCenter(find.byType(CustomScrollView)),
      );
      await drag.moveBy(const Offset(0, 88));
      await tester.pump();
      final pulled = controller.offset;
      expect(pulled, lessThan(0));
      await tester.pumpWidget(
        _list(controller, height: 360, extent: 88, parent: bouncing),
      );
      expect(controller.offset, closeTo(pulled, .001));
      await drag.up();
      await tester.pumpAndSettle();
      expect(controller.offset, 0);
    },
  );

  testWidgets('reduced motion leaves a slow drag at its release position', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_list(controller, reduceMotion: true));
    expect(find.byType(StretchEffect), findsNothing);
    final drag = await tester.startGesture(
      tester.getCenter(find.byType(CustomScrollView)),
    );
    await drag.moveBy(const Offset(0, -72));
    await tester.pump(const Duration(milliseconds: 140));
    final released = controller.offset;
    await drag.up();
    await tester.pumpAndSettle();
    expect(controller.offset, released);
  });
}
