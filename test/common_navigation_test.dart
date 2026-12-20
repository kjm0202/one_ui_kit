import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _host(Widget child, {TextDirection direction = TextDirection.ltr}) =>
    OneUiApp(
      home: Directionality(
        textDirection: direction,
        child: OneUiScaffold(body: child),
      ),
    );

void main() {
  testWidgets('pull to refresh ignores a short drag and coalesces refreshes', (
    tester,
  ) async {
    final refresh = Completer<void>();
    final key = GlobalKey<OneUiRefreshIndicatorState>();
    var calls = 0;
    await tester.pumpWidget(
      _host(
        OneUiRefreshIndicator(
          key: key,
          onRefresh: () {
            calls++;
            return refresh.future;
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: ClampingScrollPhysics(),
            ),
            children: const [SizedBox(height: 100, child: Text('Items'))],
          ),
        ),
      ),
    );
    final list = find.byType(ListView);
    await tester.drag(list, const Offset(0, 32));
    await tester.pumpAndSettle();
    expect(calls, 0);
    final interrupted = await tester.startGesture(tester.getCenter(list));
    await interrupted.moveBy(const Offset(0, 20));
    await interrupted.moveBy(const Offset(0, 150));
    await tester.pump();
    await interrupted.cancel();
    await tester.pumpAndSettle();
    expect(calls, 0);
    await tester.drag(list, const Offset(0, 190));
    await tester.pump();
    expect(calls, 1);
    expect(find.byType(OneUiCircularProgressIndicator), findsOneWidget);
    expect(key.currentState!.show(), same(key.currentState!.show()));
    expect(calls, 1);
    refresh.complete();
    await tester.pumpAndSettle();
    expect(find.byType(OneUiCircularProgressIndicator), findsNothing);
  });

  testWidgets('a partial refresh pull returns continuously and can be caught', (
    tester,
  ) async {
    var calls = 0;
    final stretch = <bool>[];
    await tester.pumpWidget(
      _host(
        NotificationListener<OverscrollIndicatorNotification>(
          onNotification: (notification) {
            if (notification.leading) stretch.add(notification.accepted);
            return false;
          },
          child: OneUiRefreshIndicator(
            onRefresh: () async {
              calls++;
            },
            child: ListView(children: const [SizedBox(height: 1200)]),
          ),
        ),
      ),
    );
    final arrow = find.byWidgetPredicate(
      (w) => w is OneUiIcon && w.icon == OneUiIcons.refresh,
    );
    final center = tester.getCenter(find.byType(ListView));
    final gesture = await tester.startGesture(center);
    await gesture.moveBy(const Offset(0, 20));
    await gesture.moveBy(const Offset(0, 40));
    await tester.pump();
    final pulled = tester.getCenter(arrow).dy;
    await gesture.up();
    await tester.pump();
    expect(tester.getCenter(arrow).dy, closeTo(pulled, .01));
    await tester.pump(const Duration(milliseconds: 32));
    final returning = tester.getCenter(arrow).dy;
    expect(returning, lessThan(pulled));
    final next = await tester.startGesture(center);
    await next.moveBy(const Offset(0, 22));
    await next.moveBy(const Offset(0, 24));
    await tester.pump();
    expect(tester.getCenter(arrow).dy, greaterThan(returning));
    await next.up();
    await tester.pumpAndSettle();
    expect(arrow, findsNothing);
    expect(calls, 0);
    expect(stretch, isNotEmpty);
    expect(stretch, everyElement(isFalse));
  });

  testWidgets('overpull settles to refresh and retreats on completion', (
    tester,
  ) async {
    final refresh = Completer<void>();
    await tester.pumpWidget(
      _host(
        OneUiRefreshIndicator(
          onRefresh: () => refresh.future,
          child: ListView(
            reverse: true,
            children: const [SizedBox(height: 1200)],
          ),
        ),
      ),
    );
    final list = find.byType(ListView);
    final bottom = tester.getBottomLeft(list).dy;
    final arrow = find.byWidgetPredicate(
      (w) => w is OneUiIcon && w.icon == OneUiIcons.refresh,
    );
    final spinner = find.byType(OneUiCircularProgressIndicator);
    final gesture = await tester.startGesture(tester.getCenter(list));
    await gesture.moveBy(const Offset(0, -22));
    await gesture.moveBy(const Offset(0, -165));
    await tester.pump();
    final overpull = bottom - tester.getCenter(arrow).dy;
    expect(overpull, greaterThan(40));
    await gesture.up();
    await tester.pump();
    expect(bottom - tester.getCenter(spinner).dy, closeTo(overpull, .01));
    await tester.pump(const Duration(milliseconds: 32));
    expect(
      bottom - tester.getCenter(spinner).dy,
      inExclusiveRange(40, overpull),
    );
    await tester.pump(OneUiMotion.fast);
    expect(bottom - tester.getCenter(spinner).dy, closeTo(40, .01));
    refresh.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
    expect(spinner, findsOneWidget);
    expect(bottom - tester.getCenter(spinner).dy, lessThan(40));
    await tester.pumpAndSettle();
    expect(spinner, findsNothing);
  });

  testWidgets(
    'drags inside the list and pulls reversed off the edge cannot refresh',
    (tester) async {
      var calls = 0;
      await tester.pumpWidget(
        _host(
          OneUiRefreshIndicator(
            onRefresh: () async {
              calls++;
            },
            child: ListView(children: const [SizedBox(height: 1500)]),
          ),
        ),
      );
      final center = tester.getCenter(find.byType(ListView));
      final gesture = await tester.startGesture(center);
      await gesture.moveBy(const Offset(0, -260));
      await gesture.moveBy(const Offset(0, 112));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(calls, 0);
      tester.state<ScrollableState>(find.byType(Scrollable)).position.jumpTo(0);
      final pull = await tester.startGesture(center);
      await pull.moveBy(const Offset(0, 22));
      await pull.moveBy(const Offset(0, 120));
      await pull.moveBy(const Offset(0, -16));
      await tester.pump();
      await pull.up();
      await tester.pumpAndSettle();
      expect(calls, 0);
    },
  );

  testWidgets('bouncing pull refreshes once with reduced motion', (
    tester,
  ) async {
    final refresh = Completer<void>();
    var calls = 0;
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: OneUiRefreshIndicator(
              onRefresh: () {
                calls++;
                return refresh.future;
              },
              child: ListView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                children: const [SizedBox(height: 100)],
              ),
            ),
          ),
        ),
      ),
    );
    final list = find.byType(ListView);
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    final center = tester.getCenter(list);
    final first = await tester.startGesture(center);
    await first.moveBy(const Offset(0, 20));
    await first.moveBy(const Offset(0, 65));
    await tester.pump();
    expect(scroll.position.pixels, inExclusiveRange(-72, 0));
    await first.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 8));
    final regrab = await tester.startGesture(center);
    await regrab.moveBy(const Offset(0, 20));
    await regrab.moveBy(const Offset(0, 35));
    await tester.pump();
    expect(scroll.position.pixels, lessThan(-72));
    await regrab.up();
    await tester.pumpAndSettle();
    expect(calls, 0);
    await tester.drag(list, const Offset(0, 250));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump();
    final spinner = find.byType(OneUiCircularProgressIndicator);
    expect(calls, 1);
    expect(
      tester.getCenter(spinner).dy - tester.getTopLeft(list).dy,
      closeTo(40, .01),
    );
    refresh.complete();
    await tester.pump();
    await tester.pump();
    expect(spinner, findsNothing);
    await tester.pumpAndSettle();
    expect(calls, 1);
  });

  testWidgets('expandable rows can keep child state through collapse', (
    tester,
  ) async {
    final changed = <bool>[];
    await tester.pumpWidget(
      _host(
        ListView(
          children: [
            OneUiExpansionTile(
              title: const Text('Advanced'),
              maintainState: true,
              onExpansionChanged: changed.add,
              children: const [OneUiTextField(hintText: 'A note')],
            ),
          ],
        ),
      ),
    );
    final title = find.text('Advanced');
    final field = find.byType(EditableText);
    expect(field, findsNothing);
    await tester.tap(title);
    await tester.pumpAndSettle();
    await tester.enterText(field, 'Kept');
    await tester.tap(title);
    await tester.pumpAndSettle();
    expect(field, findsNothing);
    await tester.tap(title);
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(field).controller.text, 'Kept');
    expect(changed, [true, false, true]);
  });

  testWidgets('drawer opens from the edge and closes on back or selection', (
    tester,
  ) async {
    final key = GlobalKey<OneUiDrawerState>();
    final states = <bool>[];
    final semantics = tester.ensureSemantics();
    final selections = <int>[];
    await tester.pumpWidget(
      _host(
        OneUiDrawer(
          key: key,
          onChanged: states.add,
          drawer: OneUiNavigationDrawer(
            destinations: const [
              OneUiNavigationDestination(
                icon: OneUiIcons.home,
                label: 'Drawer home',
              ),
              OneUiNavigationDestination(
                icon: OneUiIcons.settings,
                label: 'Drawer settings',
              ),
            ],
            selectedIndex: 0,
            onDestinationSelected: selections.add,
          ),
          child: const Center(child: Text('Main content')),
        ),
      ),
    );
    expect(find.text('Drawer home'), findsNothing);
    final host = tester.getRect(find.byType(OneUiDrawer));
    await tester.dragFrom(
      Offset(host.left + 4, host.center.dy),
      const Offset(190, 0),
    );
    await tester.pumpAndSettle();
    expect(key.currentState!.isOpen, isTrue);
    expect(find.text('Drawer home'), findsOneWidget);
    expect(
      tester.semantics.simulatedAccessibilityTraversal().map(
        (node) => node.label,
      ),
      isNot(contains('Main content')),
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(key.currentState!.isOpen, isFalse);
    expect(find.text('Main content'), findsOneWidget);

    key.currentState!.open();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Drawer settings'));
    await tester.pumpAndSettle();
    expect(key.currentState!.isOpen, isFalse);
    expect(states, [true, false, true, false]);
    expect(selections, [1]);
    semantics.dispose();
  });

  testWidgets('RTL drawer opens from the right and dismisses with Escape', (
    tester,
  ) async {
    final key = GlobalKey<OneUiDrawerState>();
    await tester.pumpWidget(
      _host(
        OneUiDrawer(
          key: key,
          drawer: const Center(child: Text('Navigation panel')),
          child: const Center(child: Text('Main')),
        ),
        direction: TextDirection.rtl,
      ),
    );
    final host = tester.getRect(find.byType(OneUiDrawer));
    await tester.dragFrom(
      Offset(host.right - 4, host.center.dy),
      const Offset(-190, 0),
    );
    await tester.pumpAndSettle();
    expect(key.currentState!.isOpen, isTrue);
    expect(
      tester.getCenter(find.text('Navigation panel')).dx,
      greaterThan(host.center.dx),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(key.currentState!.isOpen, isFalse);
  });

  testWidgets(
    'tab indicator follows fractional swipes and taps sync the view',
    (tester) async {
      final controller = PageController();
      addTearDown(controller.dispose);
      var selected = 0;
      final swipeSelections = <int>[];
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (context, update) => Column(
              children: [
                OneUiTopNavBar(
                  tabs: const ['One', 'Two', 'Three'],
                  selectedIndex: selected,
                  scrollable: false,
                  design: OneUiTopNavDesign.underline,
                  pageController: controller,
                  onSelected: (index) => update(() => selected = index),
                ),
                Expanded(
                  child: OneUiTabView(
                    controller: controller,
                    selectedIndex: selected,
                    onSelected: (index) {
                      swipeSelections.add(index);
                      update(() => selected = index);
                    },
                    children: const [
                      Center(child: Text('Page one')),
                      Center(child: Text('Page two')),
                      Center(child: Text('Page three')),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final nav = find.byType(OneUiTopNavBar);
      final indicator = find.descendant(
        of: nav,
        matching: find.byWidgetPredicate(
          (widget) => widget is PositionedDirectional && widget.height == 2,
        ),
      );
      final start = tester.getTopLeft(indicator).dx;
      final viewport = tester.getRect(find.byType(OneUiTabView));
      final gesture = await tester.startGesture(viewport.center);
      await gesture.moveBy(Offset(-viewport.width * .25, 0));
      await tester.pump();
      expect(controller.page, inExclusiveRange(0, .5));
      expect(tester.getTopLeft(indicator).dx, greaterThan(start));
      expect(selected, 0);
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(indicator).dx, closeTo(start, 1));
      expect(swipeSelections, isEmpty);

      await tester.tap(find.text('Three'));
      await tester.pumpAndSettle();
      expect(controller.page, closeTo(2, .01));
      expect(find.text('Page three').hitTestable(), findsOneWidget);
      expect(swipeSelections, isEmpty);

      await tester.drag(
        find.byType(OneUiTabView),
        Offset(viewport.width * .65, 0),
      );
      await tester.pumpAndSettle();
      expect(selected, 1);
      expect(controller.page, closeTo(1, .01));
      expect(swipeSelections, [1]);
    },
  );

  testWidgets('replacing a shared page controller preserves selection', (
    tester,
  ) async {
    final first = PageController(initialPage: 1);
    final second = PageController();
    final selections = <int>[];
    PageController? active = first;
    late StateSetter update;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return OneUiTabView(
              controller: active,
              selectedIndex: 1,
              onSelected: selections.add,
              children: const [
                Center(child: Text('First page')),
                Center(child: Text('Second page')),
              ],
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(first.page, 1);
    update(() => active = second);
    await tester.pumpAndSettle();
    expect(first.hasClients, isFalse);
    expect(second.page, 1);
    expect(find.text('Second page').hitTestable(), findsOneWidget);
    update(() => active = null);
    await tester.pumpAndSettle();
    expect(second.hasClients, isFalse);
    expect(find.text('Second page').hitTestable(), findsOneWidget);
    update(() => active = first);
    await tester.pumpAndSettle();
    expect(first.page, 1);
    expect(selections, isEmpty);
    await tester.pumpWidget(const SizedBox());
    first.dispose();
    second.dispose();
  });
}
