import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void main() {
  for (final direction in TextDirection.values) {
    testWidgets(
      'the tab pager commits completed gestures in ${direction.name}',
      (tester) async {
        final controller = PageController();
        final selected = ValueNotifier(0);
        addTearDown(controller.dispose);
        addTearDown(selected.dispose);
        final changes = <int>[];
        await tester.pumpWidget(
          OneUiApp(
            home: Directionality(
              textDirection: direction,
              child: ValueListenableBuilder<int>(
                valueListenable: selected,
                builder: (_, index, _) => OneUiTabView(
                  controller: controller,
                  selectedIndex: index,
                  onSelected: (index) {
                    changes.add(index);
                    selected.value = index;
                  },
                  children: const [
                    Center(child: Text('One')),
                    Center(child: Text('Two')),
                  ],
                ),
              ),
            ),
          ),
        );
        final tabs = find.byType(OneUiTabView);
        final center = tester.getCenter(tabs);
        final width = tester.getSize(tabs).width;
        final sign = direction == TextDirection.ltr ? -1.0 : 1.0;
        final drag = await tester.startGesture(center);
        await drag.moveBy(Offset(sign * 24, 0));
        await tester.pump();
        final dragStartPage = controller.page!;
        await drag.moveBy(Offset(sign * width * .70, 0));
        await tester.pump();
        expect(controller.page, closeTo(dragStartPage + .70, .01));
        expect(changes, isEmpty);
        await drag.moveBy(Offset(-sign * width * .36, 0));
        await tester.pump();
        expect(controller.page, closeTo(dragStartPage + .34, .01));
        await drag.up();
        await tester.pumpAndSettle();
        expect(controller.page, 0);
        expect(changes, isEmpty);

        final canceled = await tester.startGesture(center);
        await canceled.moveBy(Offset(sign * 24, 0));
        await tester.pump();
        final cancelStartPage = controller.page!;
        await canceled.moveBy(Offset(sign * width * .64, 0));
        await tester.pump();
        expect(controller.page, closeTo(cancelStartPage + .64, .01));
        await canceled.cancel();
        await tester.pump();
        expect(controller.page, closeTo(cancelStartPage + .64, .01));
        await tester.pumpAndSettle();
        expect(controller.page, 0);
        expect(changes, isEmpty);

        Focus.of(tester.element(find.byType(PageView))).requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(
          direction == TextDirection.ltr
              ? LogicalKeyboardKey.arrowRight
              : LogicalKeyboardKey.arrowLeft,
        );
        await tester.pumpAndSettle();
        expect(controller.page, 1);
        expect(changes, [1]);
      },
    );

    testWidgets(
      'a moving drawer can be held and swiped back in ${direction.name}',
      (tester) async {
        final drawer = GlobalKey<OneUiDrawerState>();
        final changes = <bool>[];
        final sign = direction == TextDirection.ltr ? 1.0 : -1.0;
        await tester.pumpWidget(
          OneUiApp(
            home: Directionality(
              textDirection: direction,
              child: OneUiDrawer(
                key: drawer,
                onChanged: changes.add,
                drawer: const Center(child: Text('Panel')),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );
        final host = tester.getRect(find.byKey(drawer));
        final panel = find.byType(OneUiBlurSurface);
        double exposure() {
          final rect = tester.getRect(panel);
          return sign > 0 ? rect.right - host.left : host.right - rect.left;
        }

        drawer.currentState!.open();
        await tester.pump();
        expect(exposure(), closeTo(0, .01));
        await tester.pump(const Duration(milliseconds: 48));
        final moving = exposure();
        expect(moving, closeTo(111.88, 2));
        final gesture = await tester.startGesture(
          Offset(sign > 0 ? host.left + 70 : host.right - 70, host.center.dy),
        );
        await tester.pump(const Duration(milliseconds: 80));
        expect(exposure(), closeTo(moving, .01));
        await gesture.moveBy(Offset(-sign * 12, 0));
        await tester.pump();
        expect(exposure(), closeTo(moving, .01));
        await gesture.moveBy(Offset(-sign * 48, 0));
        await tester.pump();
        expect(exposure(), closeTo(moving - 48, .01));
        final other = await tester.startGesture(host.center);
        await other.cancel();
        await gesture.moveBy(Offset(-sign * 12, 0));
        await tester.pump();
        expect(exposure(), closeTo(moving - 60, .01));
        await gesture.up();
        await tester.pump();
        expect(exposure(), closeTo(moving - 60, .01));
        await tester.pump(const Duration(milliseconds: 32));
        expect(exposure(), inExclusiveRange(0, moving - 60));
        await tester.pumpAndSettle();
        expect(panel, findsNothing);
        expect(changes, [true, false]);
      },
    );
  }

  testWidgets(
    'drawer width is continuous in small hosts and tracks safe insets',
    (tester) async {
      final drawer = GlobalKey<OneUiDrawerState>();
      Widget app(double width, double safeLeft) => OneUiApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: EdgeInsets.only(left: safeLeft),
              disableAnimations: true,
            ),
            child: Center(
              child: SizedBox(
                width: width,
                height: 160,
                child: OneUiDrawer(
                  key: drawer,
                  drawer: const Center(child: Text('Panel')),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpWidget(app(48, 0));
      drawer.currentState!.open();
      await tester.pump();
      final panel = find.byType(OneUiBlurSurface);
      final small = tester.getSize(panel).width;
      await tester.pumpWidget(app(49, 0));
      expect(tester.getSize(panel).width, closeTo(small + .85, .01));
      await tester.pumpWidget(app(360, 30));
      final host = tester.getRect(find.byKey(drawer));
      final visible = tester.getRect(panel);
      expect(visible.left - host.left, 30);
      expect(visible.right - host.left, 310);
    },
  );

  testWidgets('Calendar drawer geometry and unshaded modal barrier', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.padding = const FakeViewPadding(top: 103, bottom: 48);
    addTearDown(tester.view.reset);
    final drawer = GlobalKey<OneUiDrawerState>();
    final changes = <bool>[];
    await tester.pumpWidget(
      OneUiApp(
        home: OneUiDrawer(
          key: drawer,
          onChanged: changes.add,
          drawer: const Center(child: Text('Panel')),
          child: const SizedBox.expand(),
        ),
      ),
    );
    final panel = find.byType(OneUiBlurSurface);
    drawer.currentState!.open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 64));
    expect(tester.getRect(panel).right, closeTo(141.33, 2));
    await tester.pump(const Duration(milliseconds: 64));
    expect(tester.getRect(panel).right, closeTo(227.41, 2));
    await tester.pump(const Duration(milliseconds: 106));
    expect(tester.getRect(panel).right, closeTo(292.53, 2));
    await tester.pumpAndSettle();
    final rect = tester.getRect(panel);
    expect(rect.left * 3, closeTo(0, .01));
    expect(rect.top * 3, closeTo(127, .01));
    expect(rect.right * 3, closeTo(930, .01));
    expect(rect.bottom * 3, closeTo(2292, .01));
    final barrier = tester.widget<ModalBarrier>(
      find.byWidgetPredicate(
        (widget) =>
            widget is ModalBarrier &&
            widget.semanticsLabel == 'Close navigation menu',
      ),
    );
    expect(barrier.color!.a, 0);
    expect(barrier.dismissible, isTrue);
    final drag = await tester.startGesture(const Offset(910 / 3, 807 / 3));
    await drag.moveBy(const Offset(-35 / 3, 0));
    await tester.pump();
    expect(tester.getRect(panel).right * 3, closeTo(930, .01));
    await drag.moveBy(const Offset(-25 / 3, 0));
    await tester.pump();
    expect(tester.getRect(panel).right * 3, closeTo(903, 4));
    await drag.moveBy(const Offset(30 / 3, 0));
    await tester.pump();
    expect(tester.getRect(panel).right * 3, closeTo(930, .01));
    await drag.cancel();
    await tester.pumpAndSettle();
    expect(tester.getRect(panel).right * 3, closeTo(930, .01));
    await tester.tapAt(const Offset(344, 250));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 64));
    expect(tester.getRect(panel).right, closeTo(310 - 141.33, 2));
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
    expect(changes, [true, false]);
  });

  testWidgets('an external selection waits for all held fingers to lift', (
    tester,
  ) async {
    final controller = PageController();
    addTearDown(controller.dispose);
    final selected = ValueNotifier(0);
    addTearDown(selected.dispose);
    final reported = <int>[];
    await tester.pumpWidget(
      OneUiApp(
        home: ValueListenableBuilder<int>(
          valueListenable: selected,
          builder: (_, index, _) => OneUiTabView(
            controller: controller,
            selectedIndex: index,
            onSelected: reported.add,
            children: const [Text('One'), Text('Two'), Text('Three')],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final center = tester.getCenter(find.byType(OneUiTabView));
    final first = await tester.startGesture(center);
    final second = await tester.startGesture(center + const Offset(40, 0));
    selected.value = 1;
    await tester.pumpAndSettle();
    expect(controller.page, 0);
    selected.value = 2;
    await tester.pump();
    await first.up();
    await tester.pumpAndSettle();
    expect(controller.page, 0);
    await second.cancel();
    await tester.pumpAndSettle();
    expect(controller.page, 2);
    expect(reported, isEmpty);
  });

  testWidgets('releasing a stationary touch resumes the requested tab', (
    tester,
  ) async {
    final controller = PageController();
    addTearDown(controller.dispose);
    final selected = ValueNotifier(0);
    addTearDown(selected.dispose);
    final reports = <int>[];
    await tester.pumpWidget(
      OneUiApp(
        home: ValueListenableBuilder<int>(
          valueListenable: selected,
          builder: (_, index, _) => OneUiTabView(
            controller: controller,
            selectedIndex: index,
            onSelected: (page) {
              reports.add(page);
              selected.value = page;
            },
            children: const [
              Text('First'),
              Text('Second'),
              Text('Third'),
              Text('Fourth'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    selected.value = 3;
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final caught = controller.page!;
    expect(caught, inExclusiveRange(.5, 2.5));
    final hold = await tester.startGesture(
      tester.getCenter(find.byType(OneUiTabView)),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(controller.page, closeTo(caught, .001));
    await hold.up();
    await tester.pumpAndSettle();
    expect(reports, isEmpty);
    expect(controller.page, closeTo(3, .001));

    selected.value = 0;
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final viewport = tester.getRect(find.byType(OneUiTabView));
    final swipe = await tester.startGesture(viewport.center);
    await swipe.moveBy(const Offset(-24, 0));
    await swipe.moveBy(Offset(-viewport.width * .7, 0));
    await tester.pump();
    await swipe.up();
    await tester.pumpAndSettle();
    expect(reports, isNotEmpty);
    expect(selected.value, greaterThan(0));
    expect(controller.page, closeTo(selected.value, .001));
  });
  testWidgets(
    'resizing during a selected tab transition keeps its destination',
    (tester) async {
      final controller = PageController();
      addTearDown(controller.dispose);
      late StateSetter update;
      var width = 240.0;
      var selected = 0;
      final reports = <int>[];
      await tester.pumpWidget(
        OneUiApp(
          home: StatefulBuilder(
            builder: (_, setState) {
              update = setState;
              return Center(
                child: SizedBox(
                  width: width,
                  height: 180,
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: OneUiTabView(
                      controller: controller,
                      selectedIndex: selected,
                      onSelected: reports.add,
                      children: [
                        for (var i = 0; i < 4; i++)
                          Center(child: Text('Page $i')),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      update(() => selected = 3);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 36));
      final before = controller.page!;
      expect(before, inExclusiveRange(0, 3));
      update(() => width = 360);
      await tester.pump();
      expect(controller.page, closeTo(before, .001));
      await tester.pumpAndSettle();
      expect(controller.page, closeTo(3, .001));
      expect(reports, isEmpty);
    },
  );

  testWidgets(
    'a rejected swipe returns to the controlled tab and can be retried',
    (tester) async {
      final controller = PageController();
      addTearDown(controller.dispose);
      final requested = <int>[];
      await tester.pumpWidget(
        OneUiApp(
          home: OneUiTabView(
            controller: controller,
            selectedIndex: 0,
            onSelected: requested.add,
            children: const [
              Center(child: Text('First')),
              Center(child: Text('Second')),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final tabs = find.byType(OneUiTabView);
      for (var i = 1; i <= 2; i++) {
        await tester.drag(tabs, Offset(-tester.getSize(tabs).width * .75, 0));
        await tester.pumpAndSettle();
        expect(requested, List.filled(i, 1));
        expect(controller.page, closeTo(0, .001));
      }
    },
  );

  for (final rtl in [false, true]) {
    testWidgets(
      'cancelled drawer drags restore the committed state (rtl=$rtl)',
      (tester) async {
        final drawer = GlobalKey<OneUiDrawerState>();
        final changes = <bool>[];
        await tester.pumpWidget(
          OneUiApp(
            home: Directionality(
              textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
              child: OneUiDrawer(
                key: drawer,
                onChanged: changes.add,
                drawer: const Center(child: Text('Drawer')),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );
        final host = tester.getRect(find.byKey(drawer));
        final direction = rtl ? -1.0 : 1.0;
        final edge = Offset(
          rtl ? host.right - 4 : host.left + 4,
          host.center.dy,
        );
        final opening = await tester.startGesture(edge);
        await opening.moveBy(Offset(direction * 26, 0));
        await opening.moveBy(Offset(direction * 180, 0));
        await tester.pump();
        expect(find.text('Drawer'), findsOneWidget);
        await opening.cancel();
        await tester.pumpAndSettle();
        expect(drawer.currentState!.isOpen, isFalse);
        expect(changes, isEmpty);

        drawer.currentState!.open();
        await tester.pumpAndSettle();
        final closing = await tester.startGesture(
          tester.getCenter(find.text('Drawer')),
        );
        await closing.moveBy(Offset(-direction * 26, 0));
        await closing.moveBy(Offset(-direction * 180, 0));
        await tester.pump();
        await closing.cancel();
        await tester.pumpAndSettle();
        expect(drawer.currentState!.isOpen, isTrue);
        expect(changes, [true]);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(changes, [true, false]);
      },
    );
  }

  testWidgets(
    'a programmatic drawer change takes over an active drag with reduced motion',
    (tester) async {
      final drawer = GlobalKey<OneUiDrawerState>();
      final changes = <bool>[];
      await tester.pumpWidget(
        OneUiApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: OneUiDrawer(
              key: drawer,
              onChanged: changes.add,
              drawer: const Center(child: Text('Drawer')),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
      final host = tester.getRect(find.byKey(drawer));
      final pull = await tester.startGesture(
        Offset(host.left + 4, host.center.dy),
      );
      await pull.moveBy(const Offset(26, 0));
      await pull.moveBy(const Offset(100, 0));
      await tester.pump();
      drawer.currentState!.open();
      await tester.pump();
      final openCenter = tester.getCenter(find.text('Drawer'));
      await pull.moveBy(const Offset(-240, 0));
      await pull.up();
      await tester.pumpAndSettle();
      expect(drawer.currentState!.isOpen, isTrue);
      expect(tester.getCenter(find.text('Drawer')), openCenter);
      expect(changes, [true]);
    },
  );

  testWidgets('a moving drawer settles when reduced motion is enabled', (
    tester,
  ) async {
    final drawer = GlobalKey<OneUiDrawerState>();
    final changes = <bool>[];
    final reduced = ValueNotifier(false);
    addTearDown(reduced.dispose);
    await tester.pumpWidget(
      OneUiApp(
        home: ValueListenableBuilder<bool>(
          valueListenable: reduced,
          builder: (context, value, _) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: value),
            child: OneUiDrawer(
              key: drawer,
              onChanged: changes.add,
              drawer: const Center(child: Text('Drawer')),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
    drawer.currentState!.open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    final partial = tester.getCenter(find.text('Drawer')).dx;
    reduced.value = true;
    await tester.pump();
    final open = tester.getCenter(find.text('Drawer')).dx;
    expect(open, greaterThan(partial));
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.getCenter(find.text('Drawer')).dx, open);

    reduced.value = false;
    await tester.pump();
    drawer.currentState!.close();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(find.text('Drawer'), findsOneWidget);
    reduced.value = true;
    await tester.pump();
    expect(find.text('Drawer'), findsNothing);
    expect(changes, [true, false]);
  });
}
