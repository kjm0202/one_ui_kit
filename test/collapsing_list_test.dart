import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void _phone(WidgetTester t) {
  t.view.devicePixelRatio = 3;
  t.view.physicalSize = const Size(1080, 2340);
  t.view.padding = const FakeViewPadding(top: 103);
  addTearDown(t.view.resetDevicePixelRatio);
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetPadding);
}

Widget _app({
  OneUiHeaderScrollController? controller,
  bool collapsed = false,
  int rows = 1,
  double bottomPadding = 24,
  bool showScrollbar = true,
}) => OneUiApp(
  home: OneUiScaffold(
    body: OneUiCollapsingList(
      controller: controller,
      startCollapsed: collapsed,
      showScrollbar: showScrollbar,
      title: 'Display',
      expandedTitle: const Text('Display settings'),
      bottomPadding: bottomPadding,
      children: List.generate(
        rows,
        (i) => SizedBox(height: 56, child: Text('Row $i')),
      ),
    ),
  ),
);

void main() {
  const travel = 568 / 3;
  for (final rtl in [false, true]) {
    testWidgets('Settings back target, glass and recoil at 3x (rtl=$rtl)', (
      t,
    ) async {
      _phone(t);
      t.view.viewPadding = const FakeViewPadding(top: 103);
      addTearDown(t.view.resetViewPadding);
      final nav = GlobalKey<NavigatorState>();
      await t.pumpWidget(
        OneUiApp(
          navigatorKey: nav,
          themeMode: rtl ? OneUiThemeMode.dark : OneUiThemeMode.light,
          home: const SizedBox.shrink(),
        ),
      );
      nav.currentState!.push<void>(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: OneUiScaffold(
              body: OneUiCollapsingList(
                title: 'Display',
                showBack: true,
                adaptiveHeader: true,
                startCollapsed: true,
                children: const [SizedBox(height: 1600)],
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final button = find.byType(OneUiTappable);
      final icon = find.descendant(
        of: button,
        matching: find.byType(OneUiIcon),
      );
      final position = t
          .state<ScrollableState>(find.byType(Scrollable))
          .position;
      // nat_disp.xml ImageButton [0,115][180,295]. Toolbar.onMeasure
      // sets pivotX to (width + paddingLeft - paddingRight) / 2.
      void check(Finder finder, double left, double top, double size) {
        final rect = t.getRect(finder);
        expect(rect.left * 3, closeTo(rtl ? 1080 - left - size : left, .01));
        expect(rect.top * 3, closeTo(top, .01));
        expect(rect.width * 3, closeTo(size, .01));
        expect(rect.height * 3, closeTo(size, .01));
      }

      check(button, 0, 115, 180);
      check(icon, 72, 169, 72);
      position.jumpTo(0);
      await t.pumpAndSettle();
      check(button, 0, 683, 180);
      check(icon, 72, 737, 72);
      position.jumpTo(travel + 32);
      await t.pumpAndSettle();
      check(button, 0, 115, 180);
      check(find.byType(OneUiBlurSurface), 36, 133, 144);
      final edge = Offset(rtl ? 359 : 1, 40);
      final gesture = await t.startGesture(edge);
      await t.pump(const Duration(milliseconds: 150));
      await t.pump(const Duration(milliseconds: 110));
      final ink = find.descendant(
        of: button,
        matching: find.byType(AnimatedContainer),
      );
      final decoration =
          t.widget<AnimatedContainer>(ink).decoration! as ShapeDecoration;
      expect(decoration.shape, isA<CircleBorder>());
      expect(
        decoration.color,
        rtl ? const Color(0x33ffffff) : const Color(0x1a000000),
      );
      final box = t.renderObject<RenderBox>(ink);
      expect(box.size, const Size.square(48));
      final center = box.localToGlobal(box.size.center(Offset.zero));
      expect(center.dx * 3, closeTo(rtl ? 972 : 108, .01));
      expect(center.dy * 3, closeTo(205, .01));
      expect(
        center.dx - box.localToGlobal(Offset.zero).dx,
        closeTo(.96 * 24, .01),
      );
      await gesture.up();
      await t.pumpAndSettle();
      expect(nav.currentState!.canPop(), isFalse);
    });
  }
  testWidgets('toolbar tabs remain interactive after the header collapses', (
    tester,
  ) async {
    _phone(tester);
    final controller = OneUiHeaderScrollController();
    addTearDown(controller.dispose);
    var selection = 0;
    await tester.pumpWidget(
      OneUiApp(
        home: OneUiScaffold(
          useSafeArea: false,
          body: OneUiCollapsingList(
            controller: controller,
            title: 'Messages',
            toolbarContent: StatefulBuilder(
              builder: (context, setState) => OneUiTopNavBar(
                tabs: const ['All', 'Unread'],
                design: OneUiTopNavDesign.category,
                selectedIndex: selection,
                onSelected: (value) => setState(() => selection = value),
              ),
            ),
            actions: const [Text('Search')],
            children: const [SizedBox(height: 1200)],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final all = find.text('All');
    final before = tester.getCenter(all);
    controller.jumpTo(travel + 60);
    await tester.pumpAndSettle();
    final after = tester.getCenter(all);
    expect(after.dx, before.dx);
    expect(before.dy - after.dy, closeTo(travel, 1));
    expect(
      tester.getRect(find.text('Unread')).right,
      lessThan(tester.getRect(find.text('Search')).left),
    );
    await tester.tap(find.text('Unread'));
    await tester.pumpAndSettle();
    expect(selection, 1);
    await tester.tap(all);
    await tester.pumpAndSettle();
    expect(selection, 0);
  });

  const leadKey = ValueKey('back control');
  Widget edgeToEdge({bool keepTitle = false, bool reduced = false}) => OneUiApp(
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: OneUiScaffold(
          useSafeArea: false,
          body: OneUiCollapsingList(
            title: 'Display',
            expandedTitle: const Text('Large title'),
            startCollapsed: true,
            hideTitleWhenScrolled: !keepTitle,
            leading: const SizedBox.square(key: leadKey, dimension: 24),
            children: List.generate(
              29,
              (i) => SizedBox(height: 56, child: Text('Row $i')),
            ),
          ),
        ),
      ),
    ),
  );
  double compactInk(WidgetTester t) => t
      .widget<Opacity>(
        find
            .ancestor(of: find.text('Display'), matching: find.byType(Opacity))
            .first,
      )
      .opacity;
  final scrollThumb = find.byWidgetPredicate(
    (widget) =>
        widget is CustomPaint && widget.foregroundPainter is ScrollbarPainter,
  );
  ScrollbarPainter thumb(WidgetTester t) =>
      t.widget<CustomPaint>(scrollThumb).foregroundPainter! as ScrollbarPainter;

  testWidgets('Settings thumb is immediate, noninteractive and fades on idle', (
    t,
  ) async {
    _phone(t);
    await t.pumpWidget(_app(rows: 40, collapsed: true));
    final indicator = thumb(t);
    expect(indicator.ignorePointer, isTrue);
    expect(indicator.thickness, 3);
    expect(indicator.crossAxisMargin, 10);
    final opacity = indicator.fadeoutOpacityAnimation;
    expect(opacity.value, 0);
    final position = t.state<ScrollableState>(find.byType(Scrollable)).position;
    position.jumpTo(travel + 35);
    await t.pump();
    expect(opacity.value, 1);
    await t.pump(const Duration(milliseconds: 1499));
    expect(opacity.value, 1);
    await t.pump(const Duration(milliseconds: 1));
    await t.pump(const Duration(milliseconds: 125));
    expect(opacity.value, closeTo(.5, .01));
    position.jumpTo(travel + 10);
    await t.pump();
    expect(opacity.value, 1);
    await t.pump(const Duration(milliseconds: 1500));
    await t.pump(const Duration(milliseconds: 250));
    expect(opacity.value, 0);
  });

  testWidgets('thumb follows content changes and an opt-out preserves offset', (
    t,
  ) async {
    _phone(t);
    await t.pumpWidget(_app(rows: 40));
    final position = t.state<ScrollableState>(find.byType(Scrollable)).position;
    position.jumpTo(travel + 20);
    await t.pump();
    expect(thumb(t).fadeoutOpacityAnimation.value, 1);
    await t.pumpWidget(_app(rows: 40, showScrollbar: false));
    expect(scrollThumb, findsNothing);
    expect(position.pixels, closeTo(travel + 20, .01));
    await t.pumpWidget(_app(rows: 40));
    expect(thumb(t).fadeoutOpacityAnimation.value, 0);
    position.jumpTo(travel);
    await t.pump();
    expect(thumb(t).fadeoutOpacityAnimation.value, 1);
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    expect(thumb(t).fadeoutOpacityAnimation.value, 0);
    position.jumpTo(0);
    await t.pump();
    expect(thumb(t).fadeoutOpacityAnimation.value, 0);
  });

  testWidgets('reduced motion skips the fade when the delay ends', (t) async {
    _phone(t);
    await t.pumpWidget(edgeToEdge(reduced: true));
    final position = t.state<ScrollableState>(find.byType(Scrollable)).position;
    position.jumpTo(travel + 23);
    await t.pump();
    expect(thumb(t).fadeoutOpacityAnimation.value, 1);
    await t.pump(const Duration(milliseconds: 1500));
    expect(thumb(t).fadeoutOpacityAnimation.value, 0);
  });

  testWidgets('the mobile thumb follows text direction and system insets', (
    t,
  ) async {
    _phone(t);
    t.view.padding = const FakeViewPadding(top: 103, bottom: 48);
    await t.pumpWidget(
      OneUiApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: OneUiScaffold(
            useSafeArea: false,
            body: OneUiCollapsingList(
              title: 'Settings',
              children: List.generate(40, (_) => const SizedBox(height: 48)),
            ),
          ),
        ),
      ),
    );
    expect(thumb(t).textDirection, TextDirection.rtl);
    expect(
      thumb(t).padding,
      const EdgeInsets.only(top: 103 / 3 + 28, bottom: 24),
    );
    expect(find.byType(RawScrollbar), findsNothing);
  });

  testWidgets(
    'desktop platforms retain one interactive scrollbar unless disabled',
    (t) async {
      final controller = OneUiHeaderScrollController();
      addTearDown(controller.dispose);
      Widget example(bool show) =>
          _app(rows: 40, controller: controller, showScrollbar: show);
      await t.pumpWidget(example(true));
      expect(find.byType(RawScrollbar), findsOneWidget);
      expect(scrollThumb, findsOneWidget);
      controller.jumpTo(300);
      await t.pumpAndSettle();
      await t.pumpWidget(example(false));
      expect(find.byType(RawScrollbar), findsNothing);
      expect(scrollThumb, findsNothing);
      expect(controller.offset, 300);
      await t.pumpWidget(example(true));
      expect(find.byType(RawScrollbar), findsOneWidget);
      expect(controller.offset, 300);
    },
    variant: TargetPlatformVariant.desktop(),
  );

  testWidgets('underlap fades on time and keeps the back button centered', (
    t,
  ) async {
    _phone(t);
    t.view.padding = const FakeViewPadding(top: 103, bottom: 48);
    await t.pumpWidget(edgeToEdge());
    final control = find.byKey(leadKey);
    final center = t.getCenter(control);
    expect(center.dx * 3, closeTo(105, .01));
    expect(center.dy * 3, closeTo(199, .01));
    expect(t.getTopLeft(find.text('Row 0')).dy * 3, closeTo(283, .01));
    final position = t.state<ScrollableState>(find.byType(Scrollable)).position;
    expect(compactInk(t), 1);
    position.jumpTo(travel + 1);
    await t.pump();
    await t.pump(const Duration(milliseconds: 25));
    expect(compactInk(t), closeTo(.85, .015));
    position.jumpTo(travel + 31);
    await t.pump(const Duration(milliseconds: 25));
    expect(compactInk(t), closeTo(.5, .015));
    expect(t.getCenter(control), center);
    await t.pump(const Duration(milliseconds: 50));
    expect(compactInk(t), 0);
    expect(t.getCenter(control), center);
    expect(t.getSize(find.byType(OneUiBlurSurface)), const Size.square(48));
    final button = t.widget<OneUiBlurSurface>(find.byType(OneUiBlurSurface));
    expect(button.color!.a, 1);
    expect(button.sigma, 0);
    expect(find.byType(BackdropFilter), findsNothing);
    position.jumpTo(travel);
    await t.pumpAndSettle();
    expect(compactInk(t), 1);
    position.jumpTo(position.maxScrollExtent);
    await t.pumpAndSettle();
    expect(
      t.getBottomLeft(find.text('Row 28')).dy,
      closeTo(780 - 16 - 24, .01),
    );
  });

  testWidgets(
    'title can stay visible and reduced motion stops a running fade',
    (t) async {
      _phone(t);
      await t.pumpWidget(edgeToEdge());
      final position = t
          .state<ScrollableState>(find.byType(Scrollable))
          .position;
      position.jumpTo(travel + 2);
      await t.pump();
      await t.pump(const Duration(milliseconds: 30));
      expect(compactInk(t), inExclusiveRange(0, 1));
      await t.pumpWidget(edgeToEdge(reduced: true));
      expect(compactInk(t), 0);
      await t.pumpWidget(edgeToEdge(keepTitle: true));
      expect(compactInk(t), 1);
      expect(position.pixels, closeTo(travel + 2, .01));
    },
  );
  testWidgets('a single card reaches both S25 endpoints with no extra scroll', (
    t,
  ) async {
    _phone(t);
    await t.pumpWidget(_app());
    final row = find.text('Row 0');
    final scroll = find.byType(CustomScrollView);
    final position = t.state<ScrollableState>(find.byType(Scrollable)).position;
    expect(position.maxScrollExtent, closeTo(travel, .001));
    expect(t.getRect(row).width, 340);
    expect(t.getTopLeft(row).dx, 10);
    expect(t.getTopLeft(row).dy * 3, closeTo(851, .01));
    await t.drag(scroll, const Offset(0, -144));
    await t.pumpAndSettle();
    expect(position.pixels, closeTo(travel, .001));
    expect(t.getTopLeft(row).dy * 3, closeTo(283, .01));
    await t.drag(scroll, const Offset(0, 144));
    await t.pumpAndSettle();
    expect(position.pixels, 0);
    expect(t.getTopLeft(row).dy * 3, closeTo(851, .01));
  });
  testWidgets(
    'start collapsed is applied once and survives a viewport change',
    (t) async {
      _phone(t);
      await t.pumpWidget(_app(collapsed: true, rows: 40));
      final row = find.text('Row 0');
      expect(t.getTopLeft(row).dy * 3, closeTo(283, .01));
      final position = t
          .state<ScrollableState>(find.byType(Scrollable))
          .position;
      position.jumpTo(travel + 50);
      await t.pumpAndSettle();
      final previous = t.getTopLeft(find.text('Row 2')).dy;
      t.view.physicalSize = const Size(2340, 1080);
      await t.pumpWidget(_app(rows: 40));
      await t.pumpAndSettle();
      final resized = t
          .state<ScrollableState>(find.byType(Scrollable))
          .position;
      expect(resized.pixels, closeTo(88 + 50, .01));
      expect(t.getTopLeft(find.text('Row 2')).dy, closeTo(previous, .01));
    },
  );
  testWidgets(
    'caller owns the controller, explicit scroll and bottom clearance',
    (t) async {
      _phone(t);
      final controller = OneUiHeaderScrollController(initialScrollOffset: 40);
      addTearDown(controller.dispose);
      await t.pumpWidget(
        _app(
          controller: controller,
          collapsed: true,
          rows: 28,
          bottomPadding: 88,
        ),
      );
      expect(controller.offset, 40);
      final move = controller.animateTo(
        117,
        duration: const Duration(milliseconds: 120),
        curve: Curves.linear,
      );
      await t.pumpAndSettle();
      await move;
      expect(controller.offset, closeTo(117, .01));
      controller.jumpTo(controller.position.maxScrollExtent);
      await t.pumpAndSettle();
      expect(t.getBottomLeft(find.text('Row 27')).dy, closeTo(780 - 88, .01));
      await t.pumpWidget(const SizedBox());
      expect(controller.hasClients, isFalse);
      // Reusing a controller after removing the list must remain valid.
      await t.pumpWidget(_app(controller: controller));
      expect(controller.hasClients, isTrue);
    },
  );

  testWidgets('the S25 viewing title travels at two thirds of the card speed', (
    t,
  ) async {
    _phone(t);
    final controller = OneUiHeaderScrollController();
    addTearDown(controller.dispose);
    await t.pumpWidget(_app(controller: controller, rows: 20));
    final large = find.text('Display settings');
    final small = find.text('Display');
    double alpha(Finder title) => t
        .widget<Opacity>(
          find.ancestor(of: title, matching: find.byType(Opacity)).first,
        )
        .opacity;
    final initial = t.getCenter(large).dy;
    // Ink measurements at evenly spaced card positions on the S25.
    for (final (collapsed, largeInk, smallInk) in [
      (.10, .81, .00),
      (.30, .45, .00),
      (.45, .17, .00),
      (.54, .00, .00),
      (.65, .00, .31),
      (.80, .00, .72),
      (.90, .00, .99),
    ]) {
      controller.jumpTo(travel * collapsed);
      await t.pump();
      expect(alpha(large), closeTo(largeInk, .012));
      expect(alpha(small), closeTo(smallInk, .012));
      if (largeInk > .1) {
        expect(
          t.getCenter(large).dy,
          closeTo(initial - travel * collapsed * 2 / 3, .4),
        );
      }
    }
  });
}
