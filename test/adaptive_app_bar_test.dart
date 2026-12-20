import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void main() {
  test(
    'every height boundary uses the full window, then floors usable pixels',
    () {
      const bands = [
        (441, 59),
        (545, 51),
        (580, 48),
        (616, 44),
        (655, 41),
        (700, 38),
        (750, 36),
        (780, 34),
        (830, 32),
        (960, 29),
        (1200, 25),
        (1400, 22),
        (1690, 20),
      ];
      var previous = 0;
      for (final (boundary, percent) in bands) {
        for (final delta in [-1, 0, 1]) {
          final height = boundary + delta;
          final factor = delta < 0 ? previous : percent;
          final metrics = OneUiAppBarMetrics.fromWindow(
            height: height.toDouble(),
            devicePixelRatio: 3,
            viewPadding: const EdgeInsets.only(top: 103 / 3, bottom: 16),
          );
          expect(metrics.topPadding, height < 442 ? 0 : 4);
          expect(metrics.toolbarHeight, height < 442 ? 56 : 60);
          final px = (height * 3 - 151) * factor ~/ 100;
          expect(
            (metrics.expandedHeight + metrics.topPadding) * 3,
            closeTo(factor == 0 ? 168 : px, 1e-6),
            reason: 'height $height',
          );
        }
        previous = percent;
      }
      final small = OneUiAppBarMetrics.fromWindow(
        height: 550,
        devicePixelRatio: 2.625,
        viewPadding: const EdgeInsets.only(top: 380, bottom: 172),
      );
      expect(small.collapseExtent, 0);
      expect(small.expandedHeight, small.toolbarHeight);
    },
  );

  const portrait = Size(360, 780);
  const landscape = Size(780, 360);
  const bars = EdgeInsets.only(top: 34, bottom: 16);
  // (2340 - 102 - 48) × 34% = 744.6 physical px, truncated to 744.
  const extent = 744 / 3 - 64;
  testWidgets('the scrolled title stays on solid color above the fade', (
    t,
  ) async {
    final controller = ScrollController(initialScrollOffset: 280);
    addTearDown(controller.dispose);
    for (final overflow in [true, false]) {
      await t.pumpWidget(
        OneUiApp(
          home: CustomScrollView(
            controller: controller,
            slivers: [
              OneUiSliverAppBar(
                title: 'Styles',
                controlsBelowHeader: true,
                hideTitleWhenScrolled: false,
                topInset: 34,
                collapsedHeight: 60,
                expandedHeight: 248,
                showGradientOverflow: overflow,
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 2000)),
            ],
          ),
        ),
      );
      await t.pumpAndSettle();
      final bar = find.byType(OneUiSliverAppBar);
      final background = OneUiTheme.of(t.element(bar)).colorScheme.background;
      final gradients = t
          .widgetList<DecoratedBox>(
            find.descendant(of: bar, matching: find.byType(DecoratedBox)),
          )
          .map((widget) => widget.decoration)
          .whereType<BoxDecoration>()
          .map((decoration) => decoration.gradient)
          .whereType<LinearGradient>();
      if (overflow) {
        final fade = gradients.single;
        expect(fade.colors.take(2), [background, background]);
        expect(fade.stops, [0, 94 / 104, 1]);
        expect(fade.colors.last.a, 0);
      } else {
        expect(gradients, isEmpty);
        expect(
          find.descendant(
            of: bar,
            matching: find.byWidgetPredicate(
              (w) => w is ColoredBox && w.color == background,
            ),
          ),
          findsOneWidget,
        );
      }
    }
  });

  Future<void> show(
    WidgetTester t,
    OneUiHeaderScrollController controller,
    Size size, {
    double ime = 0,
    int rows = 40,
    bool safe = true,
    bool adaptive = true,
  }) async {
    t.view.devicePixelRatio = 3;
    t.view.physicalSize = size * 3;
    await t.pumpWidget(
      OneUiApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            devicePixelRatio: 3,
            viewPadding: bars,
            padding: bars.copyWith(bottom: ime > 0 ? 0 : bars.bottom),
            viewInsets: EdgeInsets.only(bottom: ime),
          ),
          child: OneUiScaffold(
            useSafeArea: safe,
            body: OneUiCollapsingList(
              title: 'Settings',
              controller: controller,
              adaptiveHeader: adaptive,
              children: List.generate(
                rows,
                (i) => SizedBox(height: 60, child: Text('Row $i')),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  }

  for (final safe in [true, false]) {
    testWidgets('short content, stable insets and IME, safe=$safe', (t) async {
      addTearDown(t.view.reset);
      final controller = OneUiHeaderScrollController();
      addTearDown(controller.dispose);
      for (final ime in [0.0, 280.0, 0.0]) {
        await show(t, controller, portrait, rows: 1, ime: ime, safe: safe);
        final header = t.widget<OneUiSliverAppBar>(
          find.byType(OneUiSliverAppBar),
        );
        final scroll = t.widget<CustomScrollView>(
          find.byType(CustomScrollView),
        );
        expect(
          (scroll.physics! as OneUiHeaderScrollPhysics).collapseExtent,
          extent,
        );
        expect(header.expandedHeight - header.collapsedHeight, extent);
        expect(header.collapsedHeight, 60);
        expect(header.topInset, safe ? 4 : 38);
        expect(t.getTopLeft(find.text('Row 0')).dy, 34 + 248);
        expect(controller.position.maxScrollExtent, closeTo(extent, .001));
        final context = t.element(find.byType(OneUiCollapsingList));
        expect(
          OneUiCollapsingList.collapseExtentOf(context, adaptiveHeader: true),
          extent,
        );
      }
      await show(t, controller, landscape, rows: 1, safe: safe);
      expect(controller.position.maxScrollExtent, 0);
      expect(t.getTopLeft(find.text('Row 0')).dy, 34 + 56);
    });
  }

  testWidgets('rotating through a fixed bar retains partial and body offsets', (
    t,
  ) async {
    addTearDown(t.view.reset);
    final controller = OneUiHeaderScrollController();
    addTearDown(controller.dispose);
    await show(t, controller, portrait);
    for (final target in [extent / 2, extent, extent + 115]) {
      controller.jumpTo(target);
      await t.pumpAndSettle();
      await show(t, controller, landscape);
      expect(controller.offset, closeTo(target > extent ? 115 : 0, .001));
      await show(t, controller, portrait);
      expect(controller.offset, closeTo(target, .001));
    }
    await show(t, controller, landscape);
    controller.jumpTo(50);
    await t.pumpAndSettle();
    await show(t, controller, portrait);
    expect(controller.offset, closeTo(extent + 50, .001));
  });

  testWidgets(
    'nested safe areas keep real insets and apply startCollapsed once',
    (t) async {
      addTearDown(t.view.reset);
      t.view.devicePixelRatio = 3;
      t.view.physicalSize = portrait * 3;
      final focus = FocusNode();
      final editor = TextEditingController(text: 'Settings');
      addTearDown(focus.dispose);
      addTearDown(editor.dispose);
      Future<void> frame({double ime = 0, int rows = 20}) async {
        await t.pumpWidget(
          OneUiApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: portrait,
                devicePixelRatio: 3,
                viewPadding: bars,
                padding: bars.copyWith(bottom: ime == 0 ? bars.bottom : 0),
                viewInsets: EdgeInsets.only(bottom: ime),
              ),
              child: OneUiScaffold(
                body: SafeArea(
                  child: OneUiScaffold(
                    body: OneUiCollapsingList(
                      title: 'Network',
                      adaptiveHeader: true,
                      startCollapsed: true,
                      children: [
                        SizedBox(
                          height: 44,
                          child: EditableText(
                            controller: editor,
                            focusNode: focus,
                            showCursor: false,
                            style: const TextStyle(fontSize: 17),
                            cursorColor: const Color(0xff111111),
                            backgroundCursorColor: const Color(0xffcccccc),
                          ),
                        ),
                        for (var i = 0; i < rows; i++)
                          const SizedBox(height: 60),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final metrics = OneUiAppBarMetrics.of(
          t.element(find.byType(OneUiCollapsingList)),
        );
        expect(metrics.collapseExtent, extent);
        expect(metrics.topPadding, 4);
        expect(t.takeException(), isNull);
      }

      await frame();
      final view = t.widget<CustomScrollView>(find.byType(CustomScrollView));
      final controller = view.controller!;
      expect(controller.offset, extent);
      expect(t.getTopLeft(find.byType(EditableText)).dy, 34 + 64);
      controller.jumpTo(0);
      await t.pumpAndSettle();
      await t.showKeyboard(find.byType(EditableText));
      await t.pumpAndSettle();
      final initial = controller.position.maxScrollExtent;
      for (final ime in [260.0, 200.0, 0.0]) {
        await frame(ime: ime, rows: 30);
        expect(controller.offset, 0);
        expect(controller.position.maxScrollExtent, greaterThan(initial));
        expect(focus.hasPrimaryFocus, isTrue);
        expect(t.getTopLeft(find.byType(EditableText)).dy, 34 + 248);
      }
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets('default still uses measured Settings travel', (t) async {
    addTearDown(t.view.reset);
    final controller = OneUiHeaderScrollController();
    addTearDown(controller.dispose);
    await show(t, controller, portrait, rows: 1, adaptive: false);
    expect(controller.position.maxScrollExtent, closeTo(568 / 3, .001));
  });
}
