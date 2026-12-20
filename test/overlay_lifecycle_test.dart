import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Future<BuildContext> _host(WidgetTester tester) async {
  await tester.pumpWidget(
    OneUiApp(
      home: Builder(
        builder: (context) => Directionality(
          textDirection: TextDirection.rtl,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: const Text('Host'),
          ),
        ),
      ),
    ),
  );
  return tester.element(find.text('Host'));
}

void main() {
  testWidgets('toolbar menu inherits local direction and motion preference', (
    tester,
  ) async {
    final context = await _host(tester);
    showOneUiDropdownMenu<int>(
      context: context,
      items: const [OneUiMenuItem(value: 1, label: 'Edit')],
    );
    await tester.pump();
    final menu = find.byType(OneUiDropdownMenu<int>);
    expect(tester.getTopLeft(menu).dx, 10);
    expect(
      Directionality.of(tester.element(find.text('Edit'))),
      TextDirection.rtl,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  });

  testWidgets('an open menu keeps its scroll position across motion changes', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(const OneUiApp(home: Text('Host')));
    final context = tester.element(find.text('Host'));
    showOneUiDropdownMenu<int>(
      context: context,
      items: List.generate(
        32,
        (i) => OneUiMenuItem(value: i, label: 'Item $i'),
      ),
    );
    await tester.pumpAndSettle();
    final list = find.descendant(
      of: find.byType(OneUiDropdownMenu<int>),
      matching: find.byType(Scrollable),
    );
    ScrollPosition position() => tester.state<ScrollableState>(list).position;
    position().jumpTo(220);
    await tester.pump();
    for (final reduced in [true, false]) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: reduced);
      await tester.pumpAndSettle();
      expect(position().pixels, 220);
    }
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  });

  testWidgets(
    'local motion is captured on each opening while system changes remain live',
    (tester) async {
      final local = ValueNotifier(true);
      addTearDown(local.dispose);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(
        OneUiApp(
          home: ValueListenableBuilder<bool>(
            valueListenable: local,
            builder: (context, reduced, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
              child: const Text('Host'),
            ),
          ),
        ),
      );
      Future<void> open() async {
        showOneUiBottomSheet<void>(
          context: tester.element(find.text('Host')),
          builder: (_) => const Text('Sheet'),
        );
        await tester.pumpAndSettle();
      }

      BuildContext sheet() => tester.element(find.text('Sheet'));
      await open();
      expect(OneUiMotion.reduceMotionOf(sheet()), isTrue);
      local.value = false;
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await open();
      for (final reduced in [false, true, false]) {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: reduced);
        await tester.pumpAndSettle();
        expect(OneUiMotion.reduceMotionOf(sheet()), reduced);
        expect(
          ModalRoute.of(sheet())!.reverseTransitionDuration == Duration.zero,
          reduced,
        );
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    },
  );

  testWidgets('a system toast honors caller motion and direction', (
    tester,
  ) async {
    final context = await _host(tester);
    final handle = showOneUiToast(
      context: context,
      message: 'Saved',
      style: OneUiToastStyle.system,
    );
    await tester.pump();
    expect(tester.getRect(find.byType(OneUiToast)).height, 44);
    expect(
      Directionality.of(tester.element(find.text('Saved'))),
      TextDirection.rtl,
    );
    await tester.pump(const Duration(milliseconds: 2001));
    await tester.pump();
    expect(handle.isDismissed, isTrue);
  });

  testWidgets(
    'feedback from a sheet keeps local settings and follows keyboard changes after dismissal',
    (tester) async {
      final context = await _host(tester);
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 780);
      await tester.pumpAndSettle();
      showOneUiBottomSheet<void>(
        context: context,
        builder: (_) => const Text('Sheet'),
      );
      await tester.pumpAndSettle();
      final sheet = tester.element(find.text('Sheet'));
      final toast = showOneUiToast(
        context: sheet,
        message: 'Saved',
        style: OneUiToastStyle.system,
      );
      await tester.pump();
      expect(tester.getRect(find.byType(OneUiToast)).height, 44);
      var undoCount = 0;
      final snackbar = showOneUiSnackbar(
        context: sheet,
        message: 'Saved',
        actionLabel: 'Undo',
        onActionPressed: () => undoCount++,
      );
      Navigator.of(sheet).pop();
      await tester.pump();
      expect(toast.isDismissed, isTrue);
      expect(
        Directionality.of(tester.element(find.text('Undo'))),
        TextDirection.rtl,
      );
      tester.view.physicalSize = const Size(780, 360);
      tester.view.viewInsets = const FakeViewPadding(bottom: 160);
      await tester.pump();
      expect(tester.getRect(find.byType(OneUiSnackbar)).bottom, 197);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(undoCount, 1);
      expect(snackbar.isDismissed, isTrue);
    },
  );

  testWidgets('a vetoed sheet dismissal restores its position', (tester) async {
    final context = await _host(tester);
    var vetoes = 0;
    showOneUiBottomSheet<void>(
      context: context,
      builder: (_) => PopScope<void>(
        canPop: false,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) vetoes++;
        },
        child: const SizedBox(height: 220),
      ),
    );
    await tester.pumpAndSettle();
    final handle = find.byKey(const ValueKey('one_ui_sheet_drag_handle'));
    final origin = tester.getCenter(handle);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(vetoes, 1);
    await tester.drag(handle, const Offset(0, 150));
    await tester.pumpAndSettle();
    expect(vetoes, 2);
    expect(tester.getCenter(handle), origin);
    Navigator.of(context).pop();
    await tester.pumpAndSettle();
  });

  testWidgets(
    'a second selection before repaint leaves the underlying sheet open',
    (tester) async {
      final context = await _host(tester);
      showOneUiBottomSheet<void>(
        context: context,
        builder: (_) => const Text('Sheet'),
      );
      await tester.pumpAndSettle();
      final result = showOneUiSelectionDialog<int>(
        context: tester.element(find.text('Sheet')),
        options: const [
          OneUiSelectionOption(value: 1, label: 'One'),
          OneUiSelectionOption(value: 2, label: 'Two'),
        ],
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('One'));
      await tester.tap(find.text('Two'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(await result, 1);
      expect(find.text('Sheet'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    },
  );

  testWidgets('a sheet restores after a modal interrupts an active drag', (
    tester,
  ) async {
    final context = await _host(tester);
    showOneUiBottomSheet<void>(
      context: context,
      builder: (_) => const SizedBox(height: 240),
    );
    await tester.pumpAndSettle();
    final handle = find.byKey(const ValueKey('one_ui_sheet_drag_handle'));
    final origin = tester.getCenter(handle);
    final drag = await tester.startGesture(origin);
    await drag.moveBy(const Offset(0, 24));
    await drag.moveBy(const Offset(0, 60));
    await tester.pump();
    expect(tester.getCenter(handle).dy, greaterThan(origin.dy));
    showOneUiDialog<void>(
      context: context,
      builder: (_) => const Text('Question'),
    );
    await tester.pumpAndSettle();
    await drag.up();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.getCenter(handle), origin);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  });
}
