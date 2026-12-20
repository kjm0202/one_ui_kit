import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _destination = ValueKey('destination');
const _previousPage = ValueKey('previous page');

Widget _shell(
  GlobalKey<NavigatorState> navigator, {
  ValueNotifier<bool>? reduced,
}) => OneUiApp(
  navigatorKey: navigator,
  home: const Text('Home'),
  builder: reduced == null
      ? null
      : (context, child) => ValueListenableBuilder<bool>(
          valueListenable: reduced,
          child: child,
          builder: (context, value, page) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: value),
            child: page!,
          ),
        ),
);

OneUiPageRoute<int> _route() => OneUiPageRoute<int>(
  builder: (_) => const SizedBox.expand(key: _destination),
);

class _TranslucentRoute extends OneUiPageRoute<void> {
  _TranslucentRoute()
    : super(builder: (_) => const SizedBox.expand(key: _destination));

  @override
  bool get opaque => false;
}

double _pageOpacity(WidgetTester tester, Finder page) => tester
    .widgetList<FadeTransition>(
      find.ancestor(of: page, matching: find.byType(FadeTransition)),
    )
    .fold(1.0, (value, fade) => value * fade.opacity.value);

class _RouteProbe extends StatefulWidget {
  const _RouteProbe({required this.onDeactivate});

  final VoidCallback onDeactivate;

  @override
  State<_RouteProbe> createState() => _RouteProbeState();
}

class _RouteProbeState extends State<_RouteProbe> {
  @override
  void deactivate() {
    widget.onDeactivate();
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: OneUiTheme.of(context).colorScheme.background,
    child: const SizedBox.expand(),
  );
}

void main() {
  testWidgets('a page slide never reparents the underlying page', (t) async {
    final nav = GlobalKey<NavigatorState>();
    var deactivations = 0;
    await t.pumpWidget(
      OneUiApp(
        navigatorKey: nav,
        themeMode: OneUiThemeMode.light,
        home: _RouteProbe(onDeactivate: () => deactivations++),
      ),
    );
    for (final interrupt in [false, true]) {
      nav.currentState!.push(_route());
      await t.pump();
      await t.pump(const Duration(milliseconds: 64));
      if (!interrupt) await t.pumpAndSettle();
      nav.currentState!.pop(7);
      await t.pumpAndSettle();
      expect(deactivations, 0);
    }
  });

  testWidgets(
    'dark pages stay opaque with both glass surfaces live during a slide',
    (t) async {
      final nav = GlobalKey<NavigatorState>();
      final theme = OneUiThemeData.dark();
      Widget page(Key key) => SizedBox.expand(
        key: key,
        child: const OneUiBlurSurface(child: Text('Glass')),
      );
      await t.pumpWidget(
        OneUiApp(
          navigatorKey: nav,
          themeMode: OneUiThemeMode.dark,
          home: page(_previousPage),
        ),
      );
      final filters = find.byType(BackdropFilter);
      final target = find.byKey(_destination);
      final previous = find.byKey(_previousPage);
      void expectSlide() {
        expect(filters, findsNWidgets(2));
        expect(_pageOpacity(t, previous), 1);
        expect(_pageOpacity(t, target), 1);
        expect(t.getTopLeft(target).dx, greaterThan(0));
        expect(t.getTopLeft(previous).dx, lessThan(0));
        // No screen-sized overlay may obscure the incoming page.
        final scrim = theme.colorScheme.scrim;
        final fills = t.widgetList<ColoredBox>(find.byType(ColoredBox));
        expect(
          fills.where(
            (w) =>
                w.color.withValues(alpha: 1) == scrim.withValues(alpha: 1) &&
                w.color.a > scrim.a * .35 + .001 &&
                w.color.a < 1,
          ),
          isEmpty,
        );
      }

      expect(filters, findsOneWidget);
      nav.currentState!.push(
        OneUiPageRoute<void>(builder: (_) => page(_destination)),
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 70));
      expectSlide();
      await t.pump(const Duration(milliseconds: 22));
      expectSlide();
      await t.pumpAndSettle();
      expect(filters, findsOneWidget);
      expect(t.getTopLeft(target), Offset.zero);
      nav.currentState!.pop();
      await t.pump();
      await t.pump(const Duration(milliseconds: 55));
      expectSlide();
      await t.pump(const Duration(milliseconds: 22));
      expectSlide();
      await t.pumpAndSettle();
      expect(filters, findsOneWidget);
      expect(target, findsNothing);
      expect(t.getTopLeft(previous), Offset.zero);

      // Reverse in the middle of a push without losing either surface.
      nav.currentState!.push(
        OneUiPageRoute<void>(builder: (_) => page(_destination)),
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 105));
      expectSlide();
      nav.currentState!.pop();
      await t.pump();
      await t.pump(const Duration(milliseconds: 30));
      expectSlide();
      await t.pumpAndSettle();
      expect(filters, findsOneWidget);
      expect(target, findsNothing);
    },
  );

  testWidgets('a translucent route never hides the content behind it', (
    tester,
  ) async {
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      OneUiApp(
        navigatorKey: nav,
        home: const SizedBox.expand(key: _previousPage),
      ),
    );
    final previous = find.byKey(_previousPage);
    final atRest = tester.getTopLeft(previous);
    nav.currentState!.push(_TranslucentRoute());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_pageOpacity(tester, previous), 1);
    expect(tester.getTopLeft(previous), atRest);
    expect(_pageOpacity(tester, find.byKey(_destination)), 1);
    expect(tester.getTopLeft(find.byKey(_destination)).dx, greaterThan(0));
    await tester.pumpAndSettle();
    expect(_pageOpacity(tester, previous), 1);
    expect(tester.getTopLeft(previous), atRest);
    nav.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.byKey(_destination), findsNothing);
  });

  for (final direction in TextDirection.values) {
    testWidgets(
      'My Files search expands around the center in ${direction.name}',
      (tester) async {
        final navigator = GlobalKey<NavigatorState>();
        final reduced = ValueNotifier(false);
        addTearDown(reduced.dispose);
        addTearDown(tester.view.reset);
        tester.view.devicePixelRatio = 3;
        tester.view.physicalSize = const Size(1080, 2340);
        await tester.pumpWidget(_shell(navigator, reduced: reduced));
        final home = tester.getCenter(find.text('Home'));
        const more = ValueKey('search more');
        final route = OneUiPageRoute<void>.search(
          builder: (_) => Directionality(
            textDirection: direction,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: Center(
                child: OneUiSearchBar(
                  compact: true,
                  autofocus: true,
                  trailing: SizedBox.square(key: more, dimension: 36),
                ),
              ),
            ),
          ),
        );
        navigator.currentState!.push(route);
        await tester.pump();
        double x() {
          final px = 3 * tester.getCenter(find.byKey(more)).dx;
          return direction == TextDirection.ltr ? px : 1080 - px;
        }

        expect(x(), closeTo(847.5, 1));
        await tester.pump(const Duration(milliseconds: 42));
        expect(tester.getCenter(find.text('Home')), home);
        expect(x(), closeTo(947, 6));
        await tester.pump(const Duration(milliseconds: 50));
        expect(x(), closeTo(978, 4));
        final editor = find.byType(EditableText);
        final state = tester.state<EditableTextState>(editor);
        await tester.enterText(editor, 'Photos');
        reduced.value = true;
        await tester.pumpAndSettle();
        expect(x(), closeTo(990, .01));
        expect(tester.state<EditableTextState>(editor), same(state));
        expect(state.widget.focusNode.hasFocus, isTrue);
        expect(state.widget.controller.text, 'Photos');
        tester.view.physicalSize = const Size(630, 1500);
        await tester.pumpAndSettle();
        expect(tester.state<EditableTextState>(editor), same(state));
        expect(tester.takeException(), isNull);
        navigator.currentState!.pop();
        await tester.pumpAndSettle();
        expect(find.byKey(more), findsNothing);
      },
    );
  }

  for (final direction in TextDirection.values) {
    testWidgets('Settings route trajectory in ${direction.name}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(1080, 2340);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        OneUiApp(
          navigatorKey: navigator,
          themeMode: OneUiThemeMode.light,
          builder: (_, child) =>
              Directionality(textDirection: direction, child: child!),
          home: const SizedBox.expand(key: _previousPage),
        ),
      );
      final previous = find.byKey(_previousPage);
      final sign = direction == TextDirection.ltr ? 1 : -1;
      final route = _route();
      expect(route.transitionDuration, const Duration(milliseconds: 450));
      expect(
        route.reverseTransitionDuration,
        const Duration(milliseconds: 400),
      );
      navigator.currentState!.push(route);
      await tester.pump();
      final destination = find.byKey(_destination);
      final width = tester.getSize(previous).width;
      void expectSlide(double progress, double dim) {
        for (final page in [destination, previous]) {
          final x = tester.getTopLeft(page).dx * tester.view.devicePixelRatio;
          expect(x, closeTo(x.roundToDouble(), .0001));
          expect(_pageOpacity(tester, page), 1);
        }
        final dx = tester.getTopLeft(destination).dx * sign;
        expect(dx / width, closeTo(1 - progress, .008));
        expect(
          tester.getTopLeft(previous).dx * sign,
          closeTo(-120 * progress, 1),
        );
        // The bottom page ends at the exact moving edge, even in RTL.
        final clip = tester
            .widgetList<ClipRect>(
              find.ancestor(of: previous, matching: find.byType(ClipRect)),
            )
            .firstWhere((clip) => clip.clipper != null);
        final visible = clip.clipper!.getClip(tester.getSize(previous));
        expect(visible.width, closeTo(dx, .001));
        expect(visible.left, closeTo(sign > 0 ? 0 : width - dx, .001));
        final tints = tester
            .widgetList<ColoredBox>(find.byType(ColoredBox))
            .where((box) => box.color.a > 0 && box.color.a < 1);
        expect(
          tints.isEmpty ? 0 : tints.single.color.a,
          closeTo(.18 * dim, .001),
        );
      }

      // Samples of the independently fitted Galaxy Settings curves.
      await tester.pump(const Duration(milliseconds: 32));
      expectSlide(.209, 32 / 150);
      await tester.pump(const Duration(milliseconds: 32));
      expectSlide(.510, 64 / 150);
      await tester.pump(const Duration(milliseconds: 86));
      expectSlide(.843, 1);
      await tester.pump(const Duration(milliseconds: 170));
      // At 320ms the incoming surface is still about 19px from rest.
      expectSlide(.982, 1);
      expect(tester.getTopLeft(destination).dx.abs() * 3, closeTo(19, 1));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(destination), Offset.zero);

      navigator.currentState!.pop(7);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      expectSlide(1 - .158, 1 - 32 / 150);
      await tester.pump(const Duration(milliseconds: 32));
      expectSlide(1 - .463, 1 - 64 / 150);
      await tester.pump(const Duration(milliseconds: 86));
      expectSlide(1 - .823, 0);
      await tester.pumpAndSettle();
      expect(destination, findsNothing);
      expect(tester.getTopLeft(previous), Offset.zero);
    });
  }

  for (final direction in TextDirection.values) {
    for (final localWidth in [95.0, 127.0]) {
      testWidgets(
        'no background flash or seam in ${direction.name} slides at $localWidth',
        (t) async {
          const surface = ValueKey('viewport');
          const oldColor = Color(0xff00ff00);
          const newColor = Color(0xff0000ff);
          final nav = GlobalKey<NavigatorState>();
          t.view.devicePixelRatio = 2.625;
          addTearDown(t.view.resetDevicePixelRatio);
          await t.pumpWidget(
            OneUiApp(
              navigatorKey: nav,
              themeMode: direction == TextDirection.ltr
                  ? OneUiThemeMode.light
                  : OneUiThemeMode.dark,
              // The route width differs from the MediaQuery width.
              builder: (_, child) => Center(
                child: SizedBox(
                  width: localWidth,
                  height: 48,
                  child: RepaintBoundary(
                    key: surface,
                    child: Directionality(
                      textDirection: direction,
                      child: child!,
                    ),
                  ),
                ),
              ),
              home: const ColoredBox(color: oldColor),
            ),
          );
          final screen = t.renderObject<RenderRepaintBoundary>(
            find.byKey(surface),
          );
          Future<void> expectCovered() async {
            final row = (await t.runAsync(() async {
              final frame = await screen.toImage(
                pixelRatio: t.view.devicePixelRatio,
              );
              try {
                final rgba = (await frame.toByteData(
                  format: ui.ImageByteFormat.rawRgba,
                ))!;
                // Exclude only the partially covered pixel at the viewport edge.
                return [
                  for (var i = 0; i < frame.width - 1; i++)
                    rgba.getUint32((frame.width * (frame.height ~/ 2) + i) * 4),
                ];
              } finally {
                frame.dispose();
              }
            }))!;
            for (final pixel in row) {
              final red = pixel >> 24;
              final green = (pixel >> 16) & 255;
              final blue = (pixel >> 8) & 255;
              // A gap shows up as either a transparent pixel, the root background
              // or an edge without the original blue or dimmed green content.
              if ((pixel & 255) != 255 || red != 0 || green + blue < 205) {
                fail(
                  'Lost content at pixel ${row.indexOf(pixel)}: ${pixel.toRadixString(16)}',
                );
              }
            }
            expect(row.any((pixel) => pixel == 0x0000ffff), isTrue);
            expect(row.any((pixel) => (pixel & 0x00ff0000) != 0), isTrue);
          }

          Future<void> push() async {
            nav.currentState!.push(
              OneUiPageRoute<void>(
                builder: (_) => const ColoredBox(color: newColor),
              ),
            );
            await t.pump();
            await t.pump(const Duration(milliseconds: 91));
            await expectCovered();
          }

          await push();
          await t.pumpAndSettle();
          nav.currentState!.pop();
          await t.pump();
          await t.pump(const Duration(milliseconds: 77));
          await expectCovered();
          await t.pumpAndSettle();
          await push();
          nav.currentState!.pop();
          await t.pump();
          await t.pump(const Duration(milliseconds: 41));
          await expectCovered();
          await t.pumpAndSettle();
        },
      );
    }
  }

  testWidgets('a pop during a push reverses from the current position', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      OneUiApp(
        navigatorKey: navigator,
        home: const SizedBox.expand(key: _previousPage),
      ),
    );
    final route = _route();
    final result = navigator.currentState!.push(route);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 64));
    final page = find.byKey(_destination);
    final previous = find.byKey(_previousPage);
    final before = tester.getTopLeft(page).dx;
    final previousBefore = tester.getTopLeft(previous).dx;
    navigator.currentState!.pop(6);
    await tester.pump();
    expect(tester.getTopLeft(page).dx, closeTo(before, .01));
    expect(tester.getTopLeft(previous).dx, closeTo(previousBefore, .01));
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.getTopLeft(page).dx, greaterThan(before));
    expect(tester.getTopLeft(previous).dx, greaterThan(previousBefore));
    await tester.pumpAndSettle();
    expect(page, findsNothing);
    expect(await result, 6);
  });

  testWidgets(
    'system motion changes finish a push and preserve the next pop setting',
    (tester) async {
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(_shell(navigator));
      final route = _route();
      final result = navigator.currentState!.push(route);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 48));
      final page = find.byKey(_destination);
      expect(tester.getTopLeft(page).dx, greaterThan(0));

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pump();
      expect(tester.getTopLeft(page), Offset.zero);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: false);
      await tester.pump();
      expect(tester.getTopLeft(page), Offset.zero);
      expect(route.animation!.isCompleted, isTrue);

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pump();
      navigator.currentState!.pop(7);
      await tester.pump();
      await tester.pump();
      expect(page, findsNothing);
      expect(await result, 7);
    },
  );

  testWidgets(
    'restoring motion enables a pop that can be interrupted without flashing',
    (tester) async {
      final reduced = ValueNotifier(true);
      addTearDown(reduced.dispose);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(_shell(navigator, reduced: reduced));
      final route = _route();
      final result = navigator.currentState!.push(route);
      await tester.pumpAndSettle();
      reduced.value = false;
      await tester.pump();

      navigator.currentState!.pop(9);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      final page = find.byKey(_destination);
      expect(tester.getTopLeft(page).dx, greaterThan(0));
      expect(route.animation!.status, AnimationStatus.reverse);
      reduced.value = true;
      await tester.pump();
      expect(page, findsNothing);
      expect(find.text('Home'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(await result, 9);
    },
  );

  testWidgets(
    'a focused editor and an active list drag survive changing motion and size',
    (tester) async {
      final reduced = ValueNotifier(false);
      final controller = ScrollController();
      addTearDown(reduced.dispose);
      addTearDown(controller.dispose);
      addTearDown(tester.view.reset);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(_shell(navigator, reduced: reduced));
      navigator.currentState!.push(
        OneUiPageRoute<void>(
          // A browser unfocuses the editor on a press outside its tap
          // region. Keep this drag inside the region on every platform.
          builder: (_) => TextFieldTapRegion(
            child: ListView(
              controller: controller,
              children: const [
                SizedBox(height: 210),
                OneUiTextField(hintText: 'Notes'),
                SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final editor = find.byType(EditableText);
      await tester.enterText(editor, 'Keep this note');
      await tester.pump();
      final state = tester.state<EditableTextState>(editor);
      final focus = state.widget.focusNode;
      controller.jumpTo(130);
      await tester.pump();
      final drag = await tester.startGesture(const Offset(250, 400));
      await drag.moveBy(const Offset(0, -24));
      await drag.moveBy(const Offset(0, -36));
      await tester.pump();
      final held = controller.offset;
      expect(focus.hasFocus, isTrue);

      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(640, 390);
      reduced.value = true;
      await tester.pump();
      expect(controller.offset, held);
      expect(tester.state<EditableTextState>(editor), same(state));
      expect(focus.hasFocus, isTrue);
      expect(state.widget.controller.text, 'Keep this note');
      await drag.moveBy(const Offset(0, 22));
      await tester.pump();
      expect(controller.offset, closeTo(held - 22, .01));
      await drag.up();
      await tester.pumpAndSettle();
    },
  );
}
