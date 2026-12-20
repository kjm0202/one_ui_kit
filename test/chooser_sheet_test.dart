import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

final _sheet = find.byType(OneUiBottomSheet);
final _surface = find.descendant(
  of: _sheet,
  matching: find.byType(OneUiBlurSurface),
);
const _handle = ValueKey('one_ui_sheet_drag_handle');

Future<BuildContext> _host(
  WidgetTester tester, {
  bool contrast = false,
  ValueNotifier<bool>? reduced,
}) async {
  addTearDown(tester.view.reset);
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.padding = const FakeViewPadding(bottom: 24);
  Widget preferences(BuildContext context, Widget page, bool reduce) =>
      MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(highContrast: contrast, disableAnimations: reduce),
        child: page,
      );
  await tester.pumpWidget(
    OneUiApp(
      themeMode: OneUiThemeMode.light,
      home: const Text('Home'),
      builder: (context, child) => reduced == null
          ? preferences(context, child!, false)
          : ValueListenableBuilder<bool>(
              valueListenable: reduced,
              child: child,
              builder: (context, value, page) =>
                  preferences(context, page!, value),
            ),
    ),
  );
  await tester.pumpAndSettle();
  return tester.element(find.text('Home'));
}

Future<void> _show(
  BuildContext context, {
  bool? blur,
  bool? handle,
  bool dismissible = true,
}) => showOneUiBottomSheet<void>(
  context: context,
  style: OneUiBottomSheetStyle.chooser,
  useBlur: blur,
  isDismissible: dismissible,
  builder: (context) => OneUiBottomSheet(
    title: 'Select option',
    showDragHandle: handle,
    child: const SizedBox(height: 119),
  ),
);

void main() {
  testWidgets('legacy sheet stays attached with 28dp top corners', (
    tester,
  ) async {
    final context = await _host(tester);
    final future = showOneUiBottomSheet<void>(
      context: context,
      builder: (_) => const SizedBox(height: 119),
    );
    await tester.pumpAndSettle();
    final surface = tester.widget<OneUiBlurSurface>(_surface);
    expect(
      surface.borderRadius,
      const BorderRadius.vertical(top: Radius.circular(28)),
    );
    expect(surface.enableBlur, isFalse);
    expect(tester.getBottomLeft(_surface), const Offset(0, 780));
    expect(find.byKey(_handle), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await future;
  });
  testWidgets('chooser matches the S25 safe edge and title insets', (
    tester,
  ) async {
    final context = await _host(tester);
    final future = _show(context);
    await tester.pumpAndSettle();
    expect(tester.getRect(_surface), const Rect.fromLTWH(10, 587, 340, 185));
    final title = find.text('Select option');
    expect(tester.getTopLeft(title), const Offset(34, 615 + 1 / 3));
    final style = tester.widget<Text>(title).style!;
    expect(style.fontSize, 19);
    expect(style.fontWeight, FontWeight.w600);
    expect(find.byKey(_handle), findsNothing);
    final glass = tester.widget<OneUiBlurSurface>(_surface);
    expect(glass.enableBlur, isTrue);
    expect(glass.color, const Color(0xccffffff));
    expect(glass.shape, isA<RoundedRectangleBorder>());
    expect(glass.borderRadius, BorderRadius.circular(26));
    expect(
      tester.widgetList<ModalBarrier>(find.byType(ModalBarrier)).last.color,
      const Color(0x2e000000),
    );
    tester.view.padding = const FakeViewPadding(bottom: 144);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(_surface).dy, 732);
    Navigator.of(context).pop();
    await tester.pumpAndSettle();
    await future;
  });
  testWidgets(
    'chooser respects high contrast and explicit presentation flags',
    (tester) async {
      for (final contrast in [true, false]) {
        final context = await _host(tester, contrast: contrast);
        final future = _show(
          context,
          blur: contrast,
          handle: true,
          dismissible: false,
        );
        await tester.pumpAndSettle();
        expect(find.byKey(_handle), findsOneWidget);
        expect(
          find.descendant(of: _sheet, matching: find.byType(BackdropFilter)),
          findsNothing,
        );
        await tester.tapAt(const Offset(50, 50));
        await tester.pumpAndSettle();
        expect(_surface, findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await future;
      }
    },
  );
  testWidgets('chooser uses delayed SESL entry and independent scrim fade', (
    tester,
  ) async {
    final context = await _host(tester);
    const enter = Cubic(.22, .25, 0, 1);
    const fade = Cubic(.33, 0, .1, 1);
    for (final back in [true, false]) {
      final future = _show(context);
      await tester.pump();
      final route = ModalRoute.of(tester.element(_sheet))!;
      expect(route.transitionDuration, const Duration(milliseconds: 550));
      double dim() => tester
          .widgetList<ModalBarrier>(find.byType(ModalBarrier))
          .last
          .color!
          .a;
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.getTopLeft(_surface).dy, 780);
      expect(dim(), closeTo(46 / 255 * fade.transform(150 / 250), .005));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.getTopLeft(_surface).dy,
        closeTo(780 - 193 * enter.transform(.25), .01),
      );
      expect(dim(), closeTo(46 / 255, .005));
      final filters = find.descendant(
        of: _sheet,
        matching: find.byType(BackdropFilter),
      );
      expect(filters, findsNothing);
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.getTopLeft(_surface).dy, 587);
      await tester.pumpAndSettle();
      expect(filters, findsOneWidget);
      if (back) {
        await tester.binding.handlePopRoute();
      } else {
        await tester.tapAt(const Offset(34, 200));
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.getTopLeft(_surface).dy,
        closeTo(587 + 193 * Curves.easeIn.transform(.5), .01),
      );
      expect(dim(), closeTo(46 / 255 * (1 - fade.transform(.4)), .005));
      expect(filters, findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getTopLeft(_surface).dy, 780);
      expect(dim(), closeTo(46 / 255 * (1 - fade.transform(.8)), .005));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      await future;
    }
  });
  testWidgets('chooser fades from its current scrim during entry delay', (
    tester,
  ) async {
    final context = await _host(tester);
    final future = _show(context);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    double dim() => tester
        .widgetList<ModalBarrier>(find.byType(ModalBarrier))
        .last
        .color!
        .a;
    final initialDim = dim();
    expect(initialDim, greaterThan(0));
    expect(tester.getTopLeft(_surface).dy, 780);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(dim(), closeTo(initialDim, .005));
    await tester.pump(const Duration(milliseconds: 125));
    const fade = Cubic(.33, 0, .1, 1);
    expect(dim(), closeTo(initialDim * (1 - fade.transform(.5)), .005));
    expect(tester.getTopLeft(_surface).dy, 780);
    await tester.pumpAndSettle();
    expect(_sheet, findsNothing);
    await future;
  });
  testWidgets(
    'chooser outside tap observes a pop veto and preserves the body',
    (tester) async {
      final context = await _host(tester);
      final allow = ValueNotifier(false);
      addTearDown(allow.dispose);
      final controller = TextEditingController(text: 'Selection');
      addTearDown(controller.dispose);
      var attempts = 0;
      final future = showOneUiBottomSheet<void>(
        context: context,
        style: OneUiBottomSheetStyle.chooser,
        builder: (_) => ValueListenableBuilder<bool>(
          valueListenable: allow,
          builder: (_, value, child) => PopScope<void>(
            canPop: value,
            onPopInvokedWithResult: (didPop, result) => attempts++,
            child: child!,
          ),
          child: OneUiTextField(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      final home = tester.getRect(_surface);
      final editor = tester.state(find.byType(EditableText));
      await tester.tapAt(const Offset(20, 160));
      await tester.pumpAndSettle();
      expect(attempts, 1);
      expect(tester.getRect(_surface), home);
      expect(tester.state(find.byType(EditableText)), same(editor));
      allow.value = true;
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(_sheet, findsNothing);
      await future;
    },
  );
  testWidgets(
    'synthesized release movement does not turn a slow pull into a fling',
    (tester) async {
      final context = await _host(tester);
      final future = _show(context);
      await tester.pumpAndSettle();
      const start = Offset(180, 597);
      const pointer = 91;
      await tester.sendEventToBinding(
        const PointerDownEvent(pointer: pointer, position: start),
      );
      // 50dp/s up to the last real motion event. As on S25, the engine
      // inserts a move at exactly the pointer-up timestamp.
      for (var i = 1; i <= 60; i++) {
        await tester.sendEventToBinding(
          PointerMoveEvent(
            pointer: pointer,
            position: start + Offset(0, i * .5),
            delta: const Offset(0, .5),
            timeStamp: Duration(milliseconds: i * 10),
          ),
        );
        await tester.pump(const Duration(milliseconds: 10));
      }
      const end = Offset(180, 627.2);
      const upTime = Duration(milliseconds: 601);
      await tester.sendEventToBinding(
        const PointerMoveEvent(
          pointer: pointer,
          position: end,
          delta: Offset(0, .2),
          synthesized: true,
          timeStamp: upTime,
        ),
      );
      await tester.pump();
      expect(tester.getTopLeft(_surface).dy, closeTo(617.2, .01));
      await tester.sendEventToBinding(
        const PointerUpEvent(
          pointer: pointer,
          position: end,
          timeStamp: upTime,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(_surface).dy, 587);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await future;
    },
  );
  testWidgets(
    'slow pulls return on release and a short fling closes the chooser',
    (tester) async {
      final context = await _host(tester);
      final future = _show(context);
      await tester.pumpAndSettle();
      const start = Offset(180, 597);
      final gesture = await tester.startGesture(start);
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 36));
        await gesture.moveBy(const Offset(0, 1.4));
      }
      await tester.pump();
      expect(tester.getTopLeft(_surface).dy, closeTo(608, .5));
      await gesture.up();
      await tester.pump();
      expect(tester.getTopLeft(_surface).dy, 587);
      await tester.flingFrom(start, const Offset(0, 36), 170);
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      await future;
    },
  );
  testWidgets('changing motion preference settles chooser and removes scrim', (
    tester,
  ) async {
    final reduced = ValueNotifier(false);
    addTearDown(reduced.dispose);
    final context = await _host(tester, reduced: reduced);
    final future = _show(context);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 130));
    reduced.value = true;
    await tester.pump();
    await tester.pump();
    expect(tester.getTopLeft(_surface).dy, 587);
    await tester.tapAt(const Offset(24, 200));
    await tester.pump();
    await tester.pump();
    expect(_sheet, findsNothing);
    await future;
  });
}
