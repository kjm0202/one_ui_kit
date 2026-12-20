import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void main() {
  for (final withButton in [false, true]) {
    testWidgets('short flicks on a page with button = $withButton', (
      tester,
    ) async {
      final selected = ValueNotifier(0);
      final controller = PageController();
      addTearDown(selected.dispose);
      addTearDown(controller.dispose);
      var taps = 0;
      await tester.pumpWidget(
        OneUiApp(
          home: Center(
            child: SizedBox(
              width: 360,
              child: ValueListenableBuilder<int>(
                valueListenable: selected,
                builder: (_, index, _) => OneUiTabView(
                  controller: controller,
                  selectedIndex: index,
                  onSelected: (page) => selected.value = page,
                  children: [
                    if (withButton)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => taps++,
                      )
                    else
                      const SizedBox.expand(),
                    const Text('next'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final pager = find.byType(PageView);
      final finger = await tester.startGesture(tester.getCenter(pager));
      await finger.moveBy(const Offset(-5, 0));
      await tester.pump();
      expect(controller.page, 0);
      await finger.cancel();
      await tester.pumpAndSettle();
      // On the phone, the same 320 px drag at 3x density returned at
      // 285 ms and advanced at 255 ms.
      for (final duration in [285, 255]) {
        await tester.timedDrag(
          pager,
          const Offset(-320 / 3, 0),
          Duration(milliseconds: duration),
          frequency: 120,
        );
        await tester.pumpAndSettle();
        expect(selected.value, duration == 285 ? 0 : 1);
        expect(controller.page, selected.value);
      }
      expect(taps, 0);
    });
  }

  for (final direction in TextDirection.values) {
    testWidgets('page preview follows a reversal in ${direction.name}', (
      tester,
    ) async {
      final controller = PageController();
      addTearDown(controller.dispose);
      final previews = <int>[];
      final selections = <int>[];
      await tester.pumpWidget(
        OneUiApp(
          home: Directionality(
            textDirection: direction,
            child: OneUiTabView(
              controller: controller,
              selectedIndex: 0,
              onSelected: selections.add,
              onPageChanged: previews.add,
              transitionDuration: Duration.zero,
              children: const [Text('one'), Text('two')],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final pager = find.byType(OneUiTabView);
      final width = tester.getSize(pager).width;
      final sign = direction == TextDirection.ltr ? -1 : 1;
      final touch = await tester.startGesture(tester.getCenter(pager));
      await touch.moveBy(Offset(sign * 24, 0));
      await tester.pump();
      await touch.moveBy(Offset(sign * width * .60, 0));
      await tester.pump();
      expect(previews, [1]);
      expect(selections, isEmpty);
      await touch.moveBy(Offset(-sign * width * .40, 0));
      await tester.pump();
      expect(previews, [1, 0]);
      final release = controller.page!;
      await touch.up();
      await tester.pump();
      // The S25 short drag returned through approximately 74%, 41%, 20%
      // and 9% of its remaining distance at successive 50 ms intervals.
      for (final fraction in [.74, .41, .20, .09]) {
        await tester.pump(const Duration(milliseconds: 50));
        expect(controller.page! / release, closeTo(fraction, .035));
      }
      await tester.pumpAndSettle();
      expect(controller.page, 0);
      expect(previews, [1, 0]);
      expect(selections, isEmpty);
    });
  }

  testWidgets('instant selection interrupts a running transition once', (
    tester,
  ) async {
    final controller = PageController();
    addTearDown(controller.dispose);
    final previews = <int>[];
    final reports = <int>[];
    Future<void> show(int index, Duration duration) => tester.pumpWidget(
      OneUiApp(
        home: OneUiTabView(
          controller: controller,
          selectedIndex: index,
          onSelected: reports.add,
          onPageChanged: previews.add,
          transitionDuration: duration,
          children: const [Text('one'), Text('two'), Text('three')],
        ),
      ),
    );
    await show(0, const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await show(2, const Duration(seconds: 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(controller.page, inExclusiveRange(0, 1));
    await show(2, Duration.zero);
    await tester.pump();
    expect(controller.page, 2);
    await show(0, Duration.zero);
    await tester.pump();
    expect(controller.page, 0);
    await tester.pumpAndSettle();
    expect(previews.where((page) => page == 2), hasLength(1));
    expect(previews.last, 0);
    expect(reports, isEmpty);
  });

  testWidgets('explicit physics still controls keyboard and pointer paging', (
    tester,
  ) async {
    final controller = PageController();
    addTearDown(controller.dispose);
    final reports = <int>[];
    await tester.pumpWidget(
      OneUiApp(
        home: OneUiTabView(
          controller: controller,
          selectedIndex: 0,
          onSelected: reports.add,
          physics: const NeverScrollableScrollPhysics(),
          children: const [Text('one'), Text('two')],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.fling(find.byType(PageView), const Offset(-460, 0), 1400);
    Focus.of(tester.element(find.byType(PageView))).requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(reports, isEmpty);
    expect(controller.page, 0);
  });
}
