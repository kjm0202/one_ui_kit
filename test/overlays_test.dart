import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/src/app/app.dart';
import 'package:one_ui_kit/src/foundation/foundation.dart';
import 'package:one_ui_kit/src/icons/icons.dart';
import 'package:one_ui_kit/src/navigation/one_ui_slide_nav.dart';
import 'package:one_ui_kit/src/overlays/overlays.dart';

Future<BuildContext> _host(
  WidgetTester tester, {
  Widget? child,
  bool reducedMotion = false,
  double bottomBar = 0,
  OneUiThemeMode mode = OneUiThemeMode.light,
}) async {
  late BuildContext page;
  await tester.pumpWidget(
    OneUiApp(
      themeMode: mode,
      home: MediaQuery(
        data: MediaQueryData.fromView(tester.view)
            .copyWith(disableAnimations: reducedMotion),
        child: OneUiScaffold(
          bottomNavigationBar: SizedBox(height: bottomBar),
          body: Builder(
            builder: (context) {
              page = context;
              return Center(child: child ?? const Text('Home'));
            },
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return page;
}

class _ProgressCanvas implements Canvas {
  final circles = <(Offset, double)>[];
  final rects = <RRect>[];
  double rotation = 0;

  @override
  void drawRRect(RRect rect, Paint paint) => rects.add(rect);

  @override
  void rotate(double radians) => rotation = radians;

  @override
  void drawCircle(Offset c, double radius, Paint paint) =>
      circles.add((c, radius));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  testWidgets(
    'modern dialog displays content and horizontal actions at bottom',
    (tester) async {
      final context = await _host(tester);
      final result = showOneUiDialog<int>(
        context: context,
        builder: (context) => OneUiDialog(
          icon: const OneUiIcon(OneUiIcons.settings),
          title: 'Title',
          description: 'Description',
          extraContent: const Text('Extra'),
          actions: [
            OneUiDialogAction(
              label: 'Cancel',
              onPressed: () => Navigator.of(context).pop(),
            ),
            OneUiDialogAction(
              label: 'Apply',
              isPrimary: true,
              onPressed: () => Navigator.of(context).pop(7),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Title'), findsOneWidget);
      expect(find.text('Description'), findsOneWidget);
      expect(find.text('Extra'), findsOneWidget);
      expect(find.byType(OneUiIcon), findsOneWidget);
      final surface = find.descendant(
        of: find.byType(OneUiDialog),
        matching: find.byType(OneUiBlurSurface),
      );
      final glass = tester.widget<OneUiBlurSurface>(surface);
      expect(glass.enableBlur, isTrue);
      expect(glass.shadows, isNotEmpty);
      final shape = glass.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(26));
      final rect = tester.getRect(surface);
      expect(rect.width, 420);
      expect(rect.bottom, closeTo(592, 0.1));
      final colors = OneUiTheme.of(tester.element(surface)).colorScheme;
      final divider = find.descendant(
        of: surface,
        matching: find.byWidgetPredicate(
          (w) =>
              w is ColoredBox &&
              w.color == const Color(0xFF848487).withValues(alpha: .23),
        ),
      );
      expect(tester.getSize(divider), const Size(1, 16));
      expect(
        tester.widget<Text>(find.text('Cancel')).style!.color,
        colors.onSurface,
      );
      expect(
        tester.widget<Text>(find.text('Apply')).style!.color,
        colors.primary,
      );
      final action = find.ancestor(
        of: find.text('Apply'),
        matching: find.byType(OneUiTappable),
      );
      expect(tester.getSize(action).height, closeTo(36, 1));
      expect(
        tester.getCenter(find.text('Cancel')).dy,
        tester.getCenter(find.text('Apply')).dy,
      );
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(await result, 7);
    },
  );

  testWidgets('legacy dialog vertical actions, centered and barrier disabled', (
    tester,
  ) async {
    final context = await _host(tester, mode: OneUiThemeMode.dark);
    final result = showOneUiDialog<int>(
      context: context,
      alignment: Alignment.center,
      barrierDismissible: false,
      builder: (context) => OneUiDialog(
        style: OneUiDialogStyle.legacy,
        titleWidget: const Text('Custom title'),
        descriptionWidget: const Text('Custom description'),
        actionsAxis: OneUiDialogActionsAxis.vertical,
        actions: [
          const OneUiDialogAction(label: 'Disabled'),
          OneUiDialogAction(
            label: 'Delete',
            isDestructive: true,
            onPressed: () => Navigator.of(context).pop(9),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final surface = find.descendant(
      of: find.byType(OneUiDialog),
      matching: find.byType(OneUiBlurSurface),
    );
    expect(tester.widget<OneUiBlurSurface>(surface).enableBlur, isFalse);
    expect(tester.widget<OneUiBlurSurface>(surface).shadows, isNull);
    expect(tester.getCenter(surface), tester.getCenter(find.byType(OneUiApp)));
    final disabled = find.ancestor(
      of: find.text('Disabled'),
      matching: find.byType(OneUiTappable),
    );
    final delete = find.ancestor(
      of: find.text('Delete'),
      matching: find.byType(OneUiTappable),
    );
    expect(tester.getRect(delete).top - tester.getRect(disabled).bottom, 16);
    expect(
      tester.widget<Text>(find.text('Delete')).style!.color,
      OneUiTheme.of(tester.element(surface)).colorScheme.error,
    );
    expect(
      tester.getCenter(find.text('Delete')).dy,
      greaterThan(tester.getCenter(find.text('Disabled')).dy),
    );
    expect(find.text('Custom description'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Disabled'));
    await tester.pumpAndSettle();
    expect(find.text('Custom title'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(await result, 9);
  });

  testWidgets('dialog dismissible barrier and reduced motion', (tester) async {
    final context = await _host(tester, reducedMotion: true);
    final future = showOneUiDialog<void>(
      context: context,
      builder: (_) => const OneUiDialog(title: 'Reduced'),
    );
    await tester.pump();
    final route =
        ModalRoute.of(tester.element(find.byType(OneUiDialog)))!
            as TransitionRoute;
    expect(route.transitionDuration, Duration.zero);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Reduced'), findsNothing);
    await future;
  });

  testWidgets('dialog autofocus activates the action on Enter', (tester) async {
    final context = await _host(tester);
    final future = showOneUiDialog<int>(
      context: context,
      builder: (context) => OneUiDialog(
        title: 'Keyboard',
        actions: [
          OneUiDialogAction(
            label: 'OK',
            autofocus: true,
            onPressed: () => Navigator.of(context).pop(5),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Keyboard'), findsNothing);
    expect(await future, 5);
  });

  testWidgets(
    'selection dialog ignores disabled option and returns selected value',
    (tester) async {
      final context = await _host(tester);
      final future = showOneUiSelectionDialog<int>(
        context: context,
        title: 'Choose',
        selectedValue: 1,
        options: const [
          OneUiSelectionOption(value: 1, label: 'First', subtitle: 'Current'),
          OneUiSelectionOption(value: 2, label: 'Unavailable', enabled: false),
          OneUiSelectionOption(
            value: 3,
            label: 'Third',
            leading: OneUiIcon(OneUiIcons.check),
          ),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text('Current'), findsOneWidget);
      await tester.tap(find.text('Unavailable'));
      await tester.pumpAndSettle();
      expect(find.text('Choose'), findsOneWidget);
      await tester.tap(find.text('Third'));
      await tester.pumpAndSettle();
      expect(await future, 3);
    },
  );

  testWidgets('selection dialog cancel returns null', (tester) async {
    final context = await _host(tester);
    final future = showOneUiSelectionDialog<int>(
      context: context,
      options: const [OneUiSelectionOption(value: 1, label: 'Item')],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await future, isNull);
  });

  testWidgets('selection dialog indicator and divider flags are independent', (
    tester,
  ) async {
    final context = await _host(tester);
    final future = showOneUiSelectionDialog<int>(
      context: context,
      showRadioIndicators: false,
      showDividers: false,
      selectedValue: 1,
      options: const [
        OneUiSelectionOption(value: 1, label: 'First'),
        OneUiSelectionOption(value: 2, label: 'Second'),
      ],
    );
    await tester.pumpAndSettle();
    final first = find.ancestor(
      of: find.text('First'),
      matching: find.byType(OneUiTappable),
    );
    final second = find.ancestor(
      of: find.text('Second'),
      matching: find.byType(OneUiTappable),
    );
    expect(tester.widget<OneUiTappable>(first).semanticsChecked, isNull);
    expect(tester.widget<OneUiTappable>(first).semanticsSelected, isTrue);
    expect(tester.getRect(second).top - tester.getRect(first).bottom, 0);
    expect(find.text('Cancel'), findsOneWidget);
    await tester.tap(find.text('Second'));
    await tester.pumpAndSettle();
    expect(await future, 2);
  });

  for (final mode in [OneUiThemeMode.light, OneUiThemeMode.dark]) {
    testWidgets('selection menu uses compact glass in ${mode.name}', (
      tester,
    ) async {
      final context = await _host(tester, mode: mode);
      final future = showOneUiSelectionMenu<int>(
        context: context,
        title: 'Choose action',
        selectedValue: 1,
        options: const [
          OneUiSelectionOption(value: 1, label: 'First'),
          OneUiSelectionOption(value: 2, label: 'Disabled', enabled: false),
          OneUiSelectionOption(value: 3, label: 'Third'),
        ],
      );
      await tester.pumpAndSettle();
      final menu = find.byType(OneUiSelectionDialog<int>);
      final surface = find.descendant(
        of: menu,
        matching: find.byType(OneUiBlurSurface),
      );
      final glass = tester.widget<OneUiBlurSurface>(surface);
      expect(tester.getSize(surface).width, 354);
      expect(glass.padding, const EdgeInsets.all(24));
      expect(glass.borderRadius, OneUiRadius.dialogBorder);
      expect(
        glass.color,
        (mode == OneUiThemeMode.dark
                ? const Color(0xFF000000)
                : const Color(0xFFFFFFFF))
            .withValues(alpha: 0.5),
      );
      expect(find.text('Cancel'), findsNothing);
      Finder action(String label) => find.ancestor(
        of: find.text(label),
        matching: find.byType(OneUiTappable),
      );
      expect(
        tester.widget<OneUiTappable>(action('First')).semanticsChecked,
        isNull,
      );
      expect(
        tester.getRect(action('Disabled')).top -
            tester.getRect(action('First')).bottom,
        16,
      );
      await tester.tap(find.text('Disabled'));
      await tester.pumpAndSettle();
      expect(menu, findsOneWidget);
      await tester.tap(find.text('Third'));
      await tester.pumpAndSettle();
      expect(await future, 3);
    });
  }

  testWidgets(
    'bottom sheet renders title, handle and content; drag dismisses',
    (tester) async {
      final context = await _host(tester);
      final future = showOneUiBottomSheet<int>(
        context: context,
        builder: (_) => const OneUiBottomSheet(
          title: 'Sheet',
          child: SizedBox(height: 160, child: Text('Content')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sheet'), findsOneWidget);
      expect(find.text('Content'), findsOneWidget);
      final handle = find.byKey(const ValueKey('one_ui_sheet_drag_handle'));
      expect(handle, findsOneWidget);
      await tester.drag(handle, const Offset(0, 180));
      await tester.pumpAndSettle();
      expect(find.byType(OneUiBottomSheet), findsNothing);
      expect(await future, isNull);
    },
  );

  testWidgets('sheet barrier and drag disabling are independent', (
    tester,
  ) async {
    final context = await _host(tester);
    final future = showOneUiBottomSheet<void>(
      context: context,
      enableDrag: false,
      builder: (_) => const SizedBox(height: 100, child: Text('Sheet body')),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('one_ui_sheet_drag_handle')),
      const Offset(0, 160),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sheet body'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Sheet body'), findsNothing);
    await future;
  });

  testWidgets('a short sheet travels its own height above the keyboard', (
    tester,
  ) async {
    final context = await _host(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 120);
    addTearDown(tester.view.resetViewInsets);
    final future = showOneUiBottomSheet<int>(
      context: context,
      builder: (_) => const OneUiBottomSheet(
        showDragHandle: false,
        child: SizedBox(height: 80),
      ),
    );
    final sheet = find.byType(OneUiBottomSheet);
    final keyboardTop =
        (tester.view.physicalSize.height - 120) / tester.view.devicePixelRatio;
    await tester.pump();
    expect(tester.getTopLeft(sheet).dy, closeTo(keyboardTop, .01));
    final route = ModalRoute.of(tester.element(sheet))!;
    expect(route.transitionDuration, const Duration(milliseconds: 500));
    expect(route.reverseTransitionDuration, const Duration(milliseconds: 200));
    const enter = Cubic(.1, .1, 0, 1);
    await tester.pump(const Duration(milliseconds: 16));
    expect(
      tester.getTopLeft(sheet).dy,
      closeTo(keyboardTop - 80 * enter.transform(16 / 500), .01),
    );
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(sheet).dy, closeTo(keyboardTop, .01));
    Navigator.of(tester.element(sheet)).pop(3);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester.getTopLeft(sheet).dy,
      closeTo(keyboardTop - 80 * (1 - Curves.easeIn.transform(.5)), .01),
    );
    await tester.pumpAndSettle();
    expect(await future, 3);
  });

  testWidgets(
    'sheet can be caught during a return and released without moving',
    (tester) async {
      final context = await _host(tester);
      final future = showOneUiBottomSheet<void>(
        context: context,
        builder: (_) => const SizedBox(height: 180),
      );
      await tester.pumpAndSettle();
      final handle = find.byKey(const ValueKey('one_ui_sheet_drag_handle'));
      final original = tester.getCenter(handle);
      final drag = await tester.startGesture(original);
      await drag.moveBy(const Offset(0, 22));
      await drag.moveBy(const Offset(0, 16));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.getCenter(handle).dy, closeTo(original.dy + 38, 1));
      await drag.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      final duringReturn = tester.getCenter(handle);
      expect(duringReturn.dy, inExclusiveRange(original.dy, original.dy + 38));
      final hold = await tester.startGesture(duringReturn);
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.getCenter(handle), duringReturn);
      await hold.up();
      await tester.pumpAndSettle();
      expect(tester.getCenter(handle), original);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await future;
    },
  );

  testWidgets('sheet nondismissible barrier and scroll-controlled layout', (
    tester,
  ) async {
    final context = await _host(tester);
    final future = showOneUiBottomSheet<int>(
      context: context,
      isDismissible: false,
      isScrollControlled: true,
      useBlur: true,
      builder: (context) => OneUiBottomSheet(
        showDragHandle: false,
        child: SizedBox(
          height: 480,
          child: Center(
            child: OneUiTappable(
              onTap: () => Navigator.of(context).pop(6),
              child: const Text('Done'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('one_ui_sheet_drag_handle')),
      findsNothing,
    );
    expect(
      tester.getSize(find.byType(OneUiBottomSheet)).height,
      greaterThan(400),
    );
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(await future, 6);
  });

  testWidgets(
    'sheet content scrolls independently and a cancelled handle drag restores',
    (tester) async {
      final context = await _host(tester, reducedMotion: true);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      final future = showOneUiBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => SizedBox(
          height: 360,
          child: ListView.builder(
            controller: scroll,
            itemCount: 30,
            itemExtent: 56,
            itemBuilder: (_, i) => Text('Sheet row $i'),
          ),
        ),
      );
      await tester.pump();
      final handle = find.byKey(const ValueKey('one_ui_sheet_drag_handle'));
      final original = tester.getCenter(handle);
      await tester.drag(find.byType(ListView), const Offset(0, -160));
      await tester.pumpAndSettle();
      expect(scroll.offset, greaterThan(0));
      expect(tester.getCenter(handle), original);
      final listOffset = scroll.offset;

      final drag = await tester.startGesture(original);
      await drag.moveBy(const Offset(0, 160));
      await tester.pump();
      expect(tester.getCenter(handle).dy, greaterThan(original.dy + 120));
      expect(scroll.offset, listOffset);
      await drag.cancel();
      await tester.pump();
      expect(tester.getCenter(handle), original);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(OneUiBottomSheet), findsNothing);
      await future;
    },
  );

  testWidgets(
    'modern sheet keeps header actions and bottom bar when blur is requested',
    (tester) async {
      final context = await _host(tester);
      var headerTaps = 0;
      final future = showOneUiBottomSheet<int>(
        context: context,
        useBlur: true,
        builder: (context) => OneUiBottomSheet(
          style: OneUiBottomSheetStyle.modern,
          title: 'Modern',
          headerActions: [
            OneUiTappable(onTap: () => headerTaps++, child: const Text('Edit')),
          ],
          bottomBar: OneUiTappable(
            onTap: () => Navigator.of(context).pop(4),
            child: const Text('Confirm'),
          ),
          child: const SizedBox(height: 120, child: Text('Body')),
        ),
      );
      await tester.pumpAndSettle();
      final sheet = find.byType(OneUiBottomSheet);
      final surface = find.descendant(
        of: sheet,
        matching: find.byType(OneUiBlurSurface),
      );
      final glass = tester.widget<OneUiBlurSurface>(surface);
      final outer = tester.getRect(sheet);
      final inner = tester.getRect(surface);
      expect(inner, outer.deflate(5));
      expect(
        glass.borderRadius,
        const BorderRadius.vertical(
          top: Radius.circular(28),
          bottom: Radius.circular(30),
        ),
      );
      expect(glass.shadows, isNotEmpty);
      expect(glass.enableBlur, isTrue);
      expect(
        tester.getCenter(find.text('Edit')).dy,
        tester.getCenter(find.text('Modern')).dy,
      );
      expect(
        tester.getCenter(find.text('Confirm')).dy,
        greaterThan(tester.getCenter(find.text('Body')).dy),
      );
      await tester.tap(find.text('Edit'));
      expect(headerTaps, 1);
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(await future, 4);
    },
  );

  testWidgets('dropdown positioned by anchor, disabled item stays open', (
    tester,
  ) async {
    final context = await _host(tester);
    final future = showOneUiDropdownMenu<int>(
      context: context,
      position: const RelativeRect.fromLTRB(40, 40, 700, 520),
      items: const [
        OneUiMenuItem(value: 1, label: 'Disabled', enabled: false),
        OneUiMenuItem(
          value: 2,
          label: 'Select',
          selected: true,
          subtitle: 'Sub',
          icon: OneUiIcons.check,
        ),
      ],
    );
    await tester.pumpAndSettle();
    final rect = tester.getRect(find.byType(OneUiDropdownMenu<int>));
    expect(rect.left, closeTo(40, 0.1));
    expect(rect.top, closeTo(84, 0.1));
    expect(rect.width, inInclusiveRange(180, 280));
    for (final label in ['Disabled', 'Select']) {
      expect(tester.widget<Text>(find.text(label)).style!.fontSize, 16);
    }
    await tester.tap(find.text('Disabled'));
    await tester.pumpAndSettle();
    expect(find.text('Sub'), findsOneWidget);
    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();
    expect(await future, 2);
  });

  testWidgets('dropdown from key stays on screen near lower anchor', (
    tester,
  ) async {
    final key = GlobalKey();
    final context = await _host(
      tester,
      child: Align(
        alignment: Alignment.bottomRight,
        child: SizedBox(key: key, width: 40, height: 40),
      ),
    );
    final future = showOneUiDropdownMenuFromKey<int>(
      context: context,
      anchorKey: key,
      items: const [OneUiMenuItem(value: 1, label: 'Item')],
    );
    await tester.pumpAndSettle();
    final rect = tester.getRect(find.byType(OneUiDropdownMenu<int>));
    expect(rect.right, lessThanOrEqualTo(792));
    expect(rect.bottom, lessThanOrEqualTo(560));
    await tester.tap(find.text('Item'));
    await tester.pumpAndSettle();
    expect(await future, 1);
  });

  for (final direction in TextDirection.values) {
    testWidgets(
      'compact dropdown from key overlaps trigger with 26dp corners in $direction',
      (tester) async {
        tester.view.devicePixelRatio = 3;
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.padding = const FakeViewPadding(top: 102, bottom: 48);
        addTearDown(tester.view.reset);
        final key = GlobalKey();
        await tester.pumpWidget(
          OneUiApp(
            theme: OneUiThemeData.dark(),
            builder: (_, child) =>
                Directionality(textDirection: direction, child: child!),
            home: Builder(
              builder: (context) => Stack(
                children: [
                  PositionedDirectional(
                    top: 228,
                    end: 11,
                    child: GestureDetector(
                      key: key,
                      behavior: HitTestBehavior.opaque,
                      onTap: () => showOneUiDropdownMenuFromKey<int>(
                        context: context,
                        anchorKey: key,
                        compact: true,
                        items: const [
                          OneUiMenuItem(value: 1, label: 'Alpha'),
                          OneUiMenuItem(value: 2, label: 'Beta'),
                        ],
                      ),
                      child: const SizedBox(width: 48, height: 48),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.tap(find.byKey(key));
        await tester.pumpAndSettle();
        final trigger = tester.getRect(find.byKey(key));
        final menu = find.byType(OneUiDropdownMenu<int>);
        final rect = tester.getRect(menu);
        // Covers the trigger vertically (rect.center.dy - 30) and overhangs by 10dp.
        expect(rect.top, closeTo(trigger.center.dy - 30, 0.01));
        if (direction == TextDirection.ltr) {
          expect(rect.right, closeTo(350, 0.01));
        } else {
          expect(rect.left, closeTo(10, 0.01));
        }
        final surface = tester.widget<OneUiBlurSurface>(
          find.descendant(of: menu, matching: find.byType(OneUiBlurSurface)),
        );
        expect(
          surface.shape,
          const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(26)),
          ),
        );
        expect(surface.borderSide, BorderSide.none);
        expect(surface.color, const Color(0xF0252528));
        expect(surface.shadows, hasLength(2));
        final label = tester.getRect(find.text('Alpha'));
        if (direction == TextDirection.ltr) {
          expect(label.left - rect.left, closeTo(24, 0.01));
        } else {
          expect(rect.right - label.right, closeTo(24, 0.01));
        }
        await tester.tap(find.text('Alpha'));
        await tester.pumpAndSettle();
        expect(menu, findsNothing);
      },
    );
  }

  testWidgets(
    'dropdown groups rows with dotted dividers and icon-only footer actions',
    (tester) async {
      final context = await _host(tester);
      final future = showOneUiDropdownMenu<int>(
        context: context,
        position: const RelativeRect.fromLTRB(40, 40, 700, 520),
        items: const [
          OneUiMenuItem(value: 1, label: 'First'),
          OneUiMenuItem(value: 2, label: 'Second', dividerBefore: true),
        ],
        footerActions: const [
          OneUiMenuItem(
            value: 3,
            label: 'Copy',
            icon: OneUiIcons.copy,
            enabled: false,
          ),
          OneUiMenuItem(value: 4, label: 'Share', icon: OneUiIcons.share),
        ],
      );
      await tester.pumpAndSettle();
      final menu = find.byType(OneUiDropdownMenu<int>);
      final surface = find.descendant(
        of: menu,
        matching: find.byType(OneUiBlurSurface),
      );
      expect(tester.widget<OneUiBlurSurface>(surface).shadows, isNotEmpty);
      final dotted = find.descendant(
        of: menu,
        matching: find.byWidgetPredicate(
          (w) => w is SizedBox && w.height == 5 / 3 && w.child is CustomPaint,
        ),
      );
      expect(dotted, findsNWidgets(2));
      expect(tester.getSize(dotted.first).width, greaterThan(100));
      final dividerPadding = tester.widget<Padding>(
        find.ancestor(of: dotted.first, matching: find.byType(Padding)).first,
      );
      expect(
        dividerPadding.padding,
        const EdgeInsets.symmetric(horizontal: 12, vertical: 22 / 3),
      );
      expect(find.text('Copy'), findsNothing);
      expect(find.text('Share'), findsNothing);
      Finder quick(String label) => find.byWidgetPredicate(
        (w) => w is OneUiTappable && w.semanticsLabel == label,
      );
      expect(
        tester.getCenter(quick('Copy')).dy,
        tester.getCenter(quick('Share')).dy,
      );
      await tester.tap(quick('Copy'));
      await tester.pumpAndSettle();
      expect(menu, findsOneWidget);
      await tester.tap(quick('Share'));
      await tester.pumpAndSettle();
      expect(await future, 4);
    },
  );

  testWidgets('compact menu follows SESL 350ms enter and 200ms exit motion', (
    tester,
  ) async {
    final key = GlobalKey();
    final context = await _host(
      tester,
      child: SizedBox(key: key, width: 40, height: 40),
    );
    final future = showOneUiDropdownMenuFromKey<int>(
      context: context,
      anchorKey: key,
      compact: true,
      items: const [
        OneUiMenuItem(value: 1, label: 'First'),
        OneUiMenuItem(value: 2, label: 'Second', dividerBefore: true),
      ],
    );
    await tester.pump();
    final menu = find.byType(OneUiDropdownMenu<int>);
    double alpha() => tester
        .widgetList<FadeTransition>(
          find.ancestor(of: menu, matching: find.byType(FadeTransition)),
        )
        .fold<double>(1, (a, f) => a * f.opacity.value);
    double scaleFactor() => tester
        .widgetList<ScaleTransition>(
          find.ancestor(of: menu, matching: find.byType(ScaleTransition)),
        )
        .fold<double>(1, (a, s) => a * s.scale.value);
    expect(alpha(), 0.0);
    expect(scaleFactor(), closeTo(0.8, 0.001));

    await tester.pump(const Duration(milliseconds: 100));
    expect(alpha(), closeTo(0.5, 0.01));
    expect(
      scaleFactor(),
      closeTo(0.8 + 0.2 * OneUiMotion.standard.transform(100 / 350), 0.001),
    );

    await tester.pump(const Duration(milliseconds: 100));
    expect(alpha(), closeTo(1.0, 0.001));
    expect(scaleFactor(), lessThan(1.0));

    await tester.pump(const Duration(milliseconds: 150));
    expect(alpha(), closeTo(1.0, 0.001));
    expect(scaleFactor(), closeTo(1.0, 0.001));

    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(alpha(), closeTo(0.5, 0.01));
    expect(
      scaleFactor(),
      closeTo(1.0 - 0.2 * OneUiMotion.sineInOut33.transform(0.5), 0.001),
    );

    await tester.pump(const Duration(milliseconds: 100));
    expect(alpha(), closeTo(0.0, 0.001));
    await tester.pumpAndSettle();
    expect(menu, findsNothing);
    expect(await future, isNull);
  });

  testWidgets('dotted menu divider uses dark SESL insets and neutral gray', (
    tester,
  ) async {
    final context = await _host(tester, mode: OneUiThemeMode.dark);
    final future = showOneUiDropdownMenu<int>(
      context: context,
      position: const RelativeRect.fromLTRB(40, 40, 700, 520),
      items: const [
        OneUiMenuItem(value: 1, label: 'First'),
        OneUiMenuItem(value: 2, label: 'Second', dividerBefore: true),
      ],
    );
    await tester.pumpAndSettle();
    final menu = find.byType(OneUiDropdownMenu<int>);
    final dottedBox = find.descendant(
      of: menu,
      matching: find.byWidgetPredicate(
        (w) => w is SizedBox && w.height == 5 / 3 && w.child is CustomPaint,
      ),
    );
    expect(dottedBox, findsOneWidget);
    final padding = tester.widget<Padding>(
      find.ancestor(of: dottedBox, matching: find.byType(Padding)).first,
    );
    expect(
      padding.padding,
      const EdgeInsets.symmetric(horizontal: 12, vertical: 22 / 3),
    );
    await tester.tap(find.text('First'));
    await tester.pumpAndSettle();
    expect(await future, 1);
  });

  testWidgets(
    'popout menu renders header, grid, list and returns grid selection',
    (tester) async {
      final context = await _host(tester);
      final future = showOneUiPopoutMenu<int>(
        context: context,
        header: const Text('Header'),
        gridColumns: 3,
        gridItems: const [
          OneUiMenuItem(value: 1, label: 'History', icon: OneUiIcons.history),
          OneUiMenuItem(value: 2, label: 'Share', icon: OneUiIcons.share),
        ],
        listItems: const [
          OneUiMenuItem(value: 3, label: 'Settings', badge: Text('New')),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text('Header'), findsOneWidget);
      expect(find.text('New'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      expect(await future, 2);
    },
  );

  testWidgets('popout list selection and barrier dismissal', (tester) async {
    final context = await _host(tester);
    Future<int?> open() => showOneUiPopoutMenu<int>(
      context: context,
      listItems: const [OneUiMenuItem(value: 3, label: 'Settings')],
    );
    final first = open();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(await first, 3);
    final second = open();
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(await second, isNull);
  });

  testWidgets(
    'popout header and footer resolve text and icon contrast from One UI theme',
    (tester) async {
      for (final mode in [OneUiThemeMode.light, OneUiThemeMode.dark]) {
        final ancestorColor = mode == OneUiThemeMode.light
            ? const Color(0xFFFFFFFF)
            : const Color(0xFF000000);
        await _host(
          tester,
          mode: mode,
          child: DefaultTextStyle(
            style: TextStyle(color: ancestorColor),
            child: OneUiIconTheme(
              data: OneUiIconThemeData(color: ancestorColor, size: 20),
              child: const OneUiPopoutMenu<int>(
                header: Row(
                  children: [
                    OneUiIcon(OneUiIcons.info, key: ValueKey('header-icon')),
                    Text('Header text'),
                  ],
                ),
                footerCard: Row(
                  children: [
                    OneUiIcon(
                      OneUiIcons.settings,
                      key: ValueKey('footer-icon'),
                    ),
                    Text('Footer text'),
                  ],
                ),
              ),
            ),
          ),
        );
        final menu = tester.element(find.byType(OneUiPopoutMenu<int>));
        final color = OneUiTheme.of(menu).colorScheme.onSurface;
        expect(color, isNot(ancestorColor));
        for (final label in ['Header text', 'Footer text']) {
          final paragraph = find.descendant(
            of: find.text(label),
            matching: find.byType(RichText),
          );
          expect(tester.widget<RichText>(paragraph).text.style!.color, color);
        }
        for (final key in ['header-icon', 'footer-icon']) {
          final icon = find.byKey(ValueKey(key));
          final iconTheme = OneUiIconTheme.of(tester.element(icon));
          expect(iconTheme.color, color);
          expect(tester.getSize(icon), const Size(20, 20));
        }
      }
    },
  );

  testWidgets('popout circles follow theme and support explicit overrides', (
    tester,
  ) async {
    for (final (mode, blur, override, expected) in [
      (OneUiThemeMode.light, true, null, true),
      (OneUiThemeMode.dark, true, null, false),
      (OneUiThemeMode.dark, false, null, true),
      (OneUiThemeMode.dark, true, true, true),
      (OneUiThemeMode.light, false, false, false),
    ]) {
      await _host(
        tester,
        mode: mode,
        child: OneUiPopoutMenu<int>(
          useBlur: blur,
          showGridTileCircles: override,
          onSelected: (_) {},
          gridItems: const [
            OneUiMenuItem(value: 1, label: 'Share', icon: OneUiIcons.share),
          ],
        ),
      );
      final circle = find.ancestor(
        of: find.byType(OneUiIcon),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration! as BoxDecoration).shape == BoxShape.circle,
        ),
      );
      expect(circle, expected ? findsOneWidget : findsNothing);
    }
  });

  testWidgets('popout renders two-column pills, footer card and paged grid', (
    tester,
  ) async {
    final context = await _host(tester);
    final future = showOneUiPopoutMenu<int>(
      context: context,
      pillItems: const [
        OneUiMenuItem(value: 1, label: 'Pill A'),
        OneUiMenuItem(value: 2, label: 'Pill B', enabled: false),
      ],
      footerCard: const Text('Footer card'),
      pagedGridItems: [
        [
          for (var i = 0; i < 8; i++)
            OneUiMenuItem(
              value: 10 + i,
              label: 'Grid $i',
              icon: OneUiIcons.apps,
            ),
        ],
        const [
          OneUiMenuItem(value: 20, label: 'Next page', icon: OneUiIcons.share),
        ],
      ],
    );
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.text('Pill A')).dy,
      tester.getCenter(find.text('Pill B')).dy,
    );
    expect(find.text('Footer card'), findsOneWidget);
    expect(
      tester.getCenter(find.text('Grid 0')).dy,
      tester.getCenter(find.text('Grid 3')).dy,
    );
    expect(
      tester.getCenter(find.text('Grid 4')).dy,
      greaterThan(tester.getCenter(find.text('Grid 0')).dy),
    );
    final indicator = find.byType(OneUiPageIndicator);
    expect(tester.widget<OneUiPageIndicator>(indicator).count, 2);
    expect(tester.widget<OneUiPageIndicator>(indicator).currentIndex, 0);
    await tester.tap(find.text('Pill B'));
    await tester.pumpAndSettle();
    expect(indicator, findsOneWidget);
    await tester.drag(find.text('Grid 1'), const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<OneUiPageIndicator>(indicator).currentIndex, 1);
    final firstDot = find.byWidgetPredicate(
      (w) => w is OneUiTappable && w.semanticsLabel == 'Page 1 of 2',
    );
    await tester.tap(firstDot);
    await tester.pumpAndSettle();
    expect(tester.widget<OneUiPageIndicator>(indicator).currentIndex, 0);
    final secondDot = find.byWidgetPredicate(
      (w) => w is OneUiTappable && w.semanticsLabel == 'Page 2 of 2',
    );
    await tester.tap(secondDot);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next page'));
    await tester.pumpAndSettle();
    expect(await future, 20);
  });

  testWidgets('toast respects scaffold bottom geometry and expires', (
    tester,
  ) async {
    final context = await _host(tester, bottomBar: 80);
    final handle = showOneUiToast(
      context: context,
      message: 'Toast',
      duration: const Duration(seconds: 2),
    );
    await tester.pump();
    expect(find.text('Toast'), findsOneWidget);
    expect(tester.getRect(find.byType(OneUiToast)).bottom, closeTo(504, 0.1));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Toast'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1016));
    await tester.pump();
    expect(find.text('Toast'), findsNothing);
    expect(handle.isDismissed, isTrue);
  });

  testWidgets(
    'snackbar action fires once, manual dismissal and replacement are safe',
    (tester) async {
      final context = await _host(tester);
      var calls = 0;
      final first = showOneUiToast(context: context, message: 'First');
      await tester.pump();
      final second = showOneUiSnackbar(
        context: context,
        message: 'Second',
        actionLabel: 'Undo',
        onActionPressed: () => calls++,
      );
      await tester.pump();
      expect(find.text('First'), findsNothing);
      expect(first.isDismissed, isTrue);
      first.dismiss();
      expect(find.byType(OneUiSnackbar), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pump();
      expect(calls, 1);
      expect(second.isDismissed, isTrue);
      final third = showOneUiToast(context: context, message: 'Third');
      await tester.pump();
      third.dismiss();
      third.dismiss();
      await tester.pump();
      expect(find.text('Third'), findsNothing);
    },
  );

  for (final mode in [OneUiThemeMode.light, OneUiThemeMode.dark]) {
    testWidgets(
      'toast pill contrasts with surface and text style uses accent in ${mode.name}',
      (tester) async {
        final context = await _host(tester, mode: mode);
        var calls = 0;
        final toast = showOneUiToast(
          context: context,
          message: 'Saved',
          actionLabel: 'Undo',
          onActionPressed: () => calls++,
        );
        await tester.pump();
        final surface = find.descendant(
          of: find.byType(OneUiToast),
          matching: find.byType(OneUiBlurSurface),
        );
        final glass = tester.widget<OneUiBlurSurface>(surface);
        expect(glass.shape, isA<StadiumBorder>());
        expect(
          glass.padding,
          const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        );
        expect(glass.shadows, isNotEmpty);
        final dark = mode == OneUiThemeMode.dark;
        final foreground = dark
            ? const Color(0xFF000000)
            : const Color(0xFFFFFFFF);
        final background = dark
            ? const Color(0xFFFFFFFF)
            : const Color(0xFF000000);
        expect(tester.widget<Text>(find.text('Undo')).style!.color, foreground);
        final pill = find.ancestor(
          of: find.text('Undo'),
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).color == background &&
                (w.decoration as BoxDecoration).borderRadius ==
                    BorderRadius.circular(20),
          ),
        );
        expect(pill, findsOneWidget);
        await tester.tap(find.text('Undo'));
        await tester.pump();
        expect(toast.isDismissed, isTrue);
        expect(calls, 1);
        final snackbar = showOneUiSnackbar(
          context: context,
          message: 'Archived',
          actionLabel: 'Restore',
          actionStyle: OneUiToastActionStyle.text,
          onActionPressed: () => calls++,
        );
        await tester.pump();
        final textStyle = tester.widget<Text>(find.text('Restore')).style!;
        expect(textStyle.color, const Color(0xFF598FFF));
        expect(textStyle.fontWeight, FontWeight.w600);
        expect(textStyle.fontSize, 14);
        expect(
          tester.widget<OneUiSnackbar>(find.byType(OneUiSnackbar)).actionStyle,
          OneUiToastActionStyle.text,
        );
        await tester.tap(find.text('Restore'));
        await tester.pump();
        expect(snackbar.isDismissed, isTrue);
        expect(calls, 2);
      },
    );
  }

  testWidgets('determinate progress exposes values and sizing', (tester) async {
    final semantics = tester.ensureSemantics();
    await _host(
      tester,
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          OneUiCircularProgressIndicator(
            value: 0.25,
            size: 40,
            semanticsLabel: 'Circle',
          ),
          SizedBox(
            width: 200,
            child: OneUiLinearProgressIndicator(
              value: 0.75,
              semanticsLabel: 'Line',
            ),
          ),
        ],
      ),
    );
    expect(
      tester.getSize(find.byType(OneUiCircularProgressIndicator)),
      const Size(40, 40),
    );
    expect(
      tester.getSize(find.byType(OneUiLinearProgressIndicator)),
      const Size(200, 32),
    );
    expect(tester.getSemantics(find.bySemanticsLabel('Circle')).value, '25%');
    expect(tester.getSemantics(find.bySemanticsLabel('Line')).value, '75%');
    for (final label in ['Circle', 'Line']) {
      final data = tester
          .getSemantics(find.bySemanticsLabel(label))
          .getSemanticsData();
      expect(data.role, SemanticsRole.progressBar);
      expect(data.minValue, '0');
      expect(data.maxValue, '100');
    }
    semantics.dispose();
  });

  testWidgets('orbit follows SESL segments and repeats at 2000ms', (
    tester,
  ) async {
    const accent = Color(0xff123456);
    await tester.pumpWidget(
      const OneUiApp(
        home: Center(child: OneUiCircularProgressIndicator(color: accent)),
      ),
    );
    await tester.pump();
    final finder = find.descendant(
      of: find.byType(OneUiCircularProgressIndicator),
      matching: find.byType(CustomPaint),
    );
    const gather = Interval(0, 633 / 2000, curve: Cubic(.497, 0, .833, .571));
    const peak = Interval(
      633 / 2000,
      1099 / 2000,
      curve: Cubic(.344, .830, .605, 1),
    );
    const spread = Interval(
      1099 / 2000,
      1799 / 2000,
      curve: Cubic(.117, .126, .312, 1),
    );
    const rotation = Cubic(.54, 0, .38, 1);
    void frame(int ms) {
      final phase = (ms % 2000) / 2000;
      final canvas = _ProgressCanvas();
      tester
          .widget<CustomPaint>(finder)
          .painter!
          .paint(canvas, const Size(32, 32));
      final orbit =
          32 *
          (.35 -
              .32 * gather.transform(phase) +
              .01 * peak.transform(phase) +
              .31 * spread.transform(phase));
      expect(canvas.circles, hasLength(4));
      expect(canvas.circles.first.$1.dx, closeTo(orbit, .0001));
      expect(
        canvas.rotation,
        closeTo(4 * math.pi * rotation.transform(phase), .0001),
      );
    }

    var previous = 0;
    for (final ms in [0, 300, 633, 900, 1099, 1450, 1799, 1900, 2000, 2300]) {
      await tester.pump(Duration(milliseconds: ms - previous));
      frame(ms);
      previous = ms;
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('indeterminate linear progress also repeats at 2000ms', (
    tester,
  ) async {
    await tester.pumpWidget(
      const OneUiApp(
        home: Center(
          child: SizedBox(width: 160, child: OneUiLinearProgressIndicator()),
        ),
      ),
    );
    await tester.pump();
    final finder = find.descendant(
      of: find.byType(OneUiLinearProgressIndicator),
      matching: find.byType(CustomPaint),
    );
    List<RRect> paint() {
      final canvas = _ProgressCanvas();
      tester
          .widget<CustomPaint>(finder)
          .painter!
          .paint(canvas, const Size(160, 6));
      return canvas.rects;
    }

    await tester.pump(const Duration(milliseconds: 300));
    final first = paint();
    expect(first.length, greaterThan(1));
    await tester.pump(const Duration(milliseconds: 2000));
    final repeated = paint();
    expect(repeated.length, first.length);
    for (var i = 0; i < first.length; i++) {
      expect(repeated[i].left, closeTo(first[i].left, .001));
      expect(repeated[i].right, closeTo(first[i].right, .001));
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'indeterminate progress animates and reduced motion stops tickers',
    (tester) async {
      const indicators = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          OneUiCircularProgressIndicator(semanticsLabel: 'Circle'),
          OneUiLinearProgressIndicator(semanticsLabel: 'Line'),
        ],
      );
      await _host(tester, child: const SizedBox.shrink());
      Widget app(bool reduced) => OneUiApp(
        home: MediaQuery(
          data: MediaQueryData.fromView(tester.view)
              .copyWith(disableAnimations: reduced),
          child: const Center(child: indicators),
        ),
      );
      await tester.pumpWidget(app(false));
      await tester.pump(const Duration(milliseconds: 300));
      for (final label in ['Circle', 'Line']) {
        final data = tester
            .getSemantics(find.bySemanticsLabel(label))
            .getSemanticsData();
        expect(data.role, SemanticsRole.loadingSpinner);
        expect(data.value, isEmpty);
        expect(data.minValue, isNull);
        expect(data.maxValue, isNull);
      }
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      await tester.pumpWidget(app(true));
      await tester.pumpAndSettle();
      expect(tester.binding.transientCallbackCount, 0);
      expect(find.byType(OneUiCircularProgressIndicator), findsOneWidget);
      expect(find.byType(OneUiLinearProgressIndicator), findsOneWidget);
    },
  );

  testWidgets('dialog helper aligns arbitrary builder content', (tester) async {
    final context = await _host(tester);
    final future = showOneUiDialog<void>(
      context: context,
      alignment: Alignment.center,
      barrierLabel: 'Close dialog',
      builder: (_) =>
          const SizedBox(width: 100, height: 60, child: Text('Custom')),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Custom')), const Offset(350, 270));
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await future;
  });

  testWidgets('short slow sheet drag restores its position', (tester) async {
    final context = await _host(tester);
    final future = showOneUiBottomSheet<void>(
      context: context,
      builder: (_) => const OneUiBottomSheet(
        title: 'Sheet',
        child: SizedBox(height: 180, child: Text('Content')),
      ),
    );
    await tester.pumpAndSettle();
    final handle = find.byKey(const ValueKey('one_ui_sheet_drag_handle'));
    final original = tester.getCenter(handle);
    final gesture = await tester.startGesture(original);
    await gesture.moveBy(const Offset(0, 40));
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.getCenter(handle), original);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await future;
  });

  testWidgets(
    'toast follows geometry updates and can be replaced before mount',
    (tester) async {
      final geometry = ValueNotifier<double>(40);
      late BuildContext context;
      await tester.pumpWidget(
        OneUiApp(
          home: OneUiScaffold(
            body: OneUiScaffoldGeometry(
              bottomInset: geometry,
              child: Builder(
                builder: (c) {
                  context = c;
                  return const Text('Home');
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final first = showOneUiToast(context: context, message: 'First');
      final second = showOneUiToast(context: context, message: 'Second');
      await tester.pump();
      expect(first.isDismissed, isTrue);
      expect(find.text('First'), findsNothing);
      expect(tester.getRect(find.byType(OneUiToast)).bottom, closeTo(544, 0.1));
      geometry.value = 120;
      await tester.pump();
      expect(tester.getRect(find.byType(OneUiToast)).bottom, closeTo(464, 0.1));
      second.dismiss();
      await tester.pump();
      expect(find.text('Second'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      geometry.dispose();
    },
  );
}
