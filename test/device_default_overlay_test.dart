import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _menuItems = [
  OneUiMenuItem(value: 1, label: 'Edit'),
  OneUiMenuItem(value: 2, label: 'Copy'),
  OneUiMenuItem(value: 3, label: 'Delete'),
];

void _viewport(
  WidgetTester tester, {
  Size size = const Size(360, 780),
  bool reducedMotion = false,
  double keyboard = 0,
  double bottomPadding = 8,
}) {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  tester.view.padding = FakeViewPadding(bottom: bottomPadding * 3);
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: reducedMotion);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewInsets);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  testWidgets('DeviceDefault menu opens over its trigger and reopens', (
    tester,
  ) async {
    _viewport(tester);
    final key = GlobalKey();
    late BuildContext context;
    await tester.pumpWidget(
      OneUiApp(
        home: Builder(
          builder: (c) {
            context = c;
            return Stack(
              children: [
                const Positioned(
                  left: 24,
                  top: 300,
                  child: Text('Host content'),
                ),
                Positioned(
                  left: 230,
                  top: 68,
                  child: SizedBox(key: key, width: 106, height: 48),
                ),
              ],
            );
          },
        ),
      ),
    );
    Future<int?> open() => showOneUiDropdownMenuFromKey<int>(
      context: context,
      anchorKey: key,
      deviceDefault: true,
      items: _menuItems,
    );

    final menu = find.byType(OneUiDropdownMenu<int>);
    final first = open();
    await tester.pump();
    const settled = Rect.fromLTWH(178, 74, 168, 144);
    final opening = tester.getRect(menu);
    expect(opening.width, closeTo(168 * .8, .001));
    expect(opening.topRight, settled.topRight);
    await tester.pump(const Duration(milliseconds: 150));
    expect(
      tester.getRect(menu).width,
      inExclusiveRange(opening.width, settled.width),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getRect(menu), settled);
    final edit = tester.getRect(find.text('Edit'));
    final copy = tester.getRect(find.text('Copy'));
    final delete = tester.getRect(find.text('Delete'));
    expect(edit.left, settled.left + 24);
    expect(copy.center.dy - edit.center.dy, closeTo(48, .001));
    expect(delete.center.dy - copy.center.dy, closeTo(48, .001));
    final surface = tester.widget<OneUiBlurSurface>(
      find.descendant(of: menu, matching: find.byType(OneUiBlurSurface)),
    );
    expect(
      surface.shape,
      const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(26)),
      ),
    );

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester.getRect(menu).width,
      inExclusiveRange(opening.width, settled.width),
    );
    await tester.pumpAndSettle();
    expect(await first, isNull);
    expect(menu, findsNothing);
    final second = open();
    await tester.pumpAndSettle();
    expect(tester.getRect(menu), settled);
    await tester.tap(find.text('Copy'));
    await tester.tap(find.text('Delete'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(await second, 2);
    expect(find.text('Host content'), findsOneWidget);
  });

  testWidgets('DeviceDefault menu fits the RTL viewport above a keyboard', (
    tester,
  ) async {
    _viewport(
      tester,
      size: const Size(200, 420),
      keyboard: 144,
      reducedMotion: true,
    );
    final key = GlobalKey();
    late BuildContext context;
    await tester.pumpWidget(
      OneUiApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(
            builder: (c) {
              context = c;
              return Stack(
                children: [
                  Positioned(
                    top: 206,
                    left: 10,
                    child: SizedBox(key: key, width: 64, height: 48),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    final closed = showOneUiDropdownMenuFromKey<int>(
      context: context,
      anchorKey: key,
      deviceDefault: true,
      items: _menuItems,
    );
    await tester.pumpAndSettle();
    final menu = find.byType(OneUiDropdownMenu<int>);
    final bounds = tester.getRect(menu);
    expect(bounds.left, 8);
    expect(bounds.bottom, 248);
    expect(bounds.width, 168);
    expect(
      Directionality.of(tester.element(find.text('Edit'))),
      TextDirection.rtl,
    );
    expect(
      find.ancestor(of: menu, matching: find.byType(ScaleTransition)),
      findsNothing,
    );
    await tester.tapAt(const Offset(197, 10));
    await tester.pumpAndSettle();
    expect(await closed, isNull);
  });

  testWidgets('system toast scales around the measured center then expires', (
    tester,
  ) async {
    _viewport(tester, bottomPadding: 0);
    late BuildContext context;
    var underneath = 0;
    await tester.pumpWidget(
      OneUiApp(
        home: Builder(
          builder: (c) {
            context = c;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => underneath++,
              child: const SizedBox.expand(),
            );
          },
        ),
      ),
    );
    final toast = find.byType(OneUiToast);
    final handle = showOneUiToast(
      context: context,
      message: 'Changes saved',
      style: OneUiToastStyle.system,
      iconWidget: const SizedBox.square(dimension: 24),
    );
    await tester.pump();
    const center = Offset(180, 670);
    expect(tester.getCenter(toast), center);
    expect(tester.getRect(toast).height, closeTo(44 * .85, .001));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.getRect(toast).height, inExclusiveRange(37.4, 44));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.getRect(toast).height, closeTo(44, .001));
    expect(tester.getCenter(toast), center);
    expect(tester.getRect(toast).bottom, closeTo(692, .001));
    await tester.tapAt(center);
    expect(underneath, 1);
    await tester.pump(const Duration(seconds: 2));
    expect(handle.isDismissed, isFalse);
    await tester.pump(const Duration(milliseconds: 75));
    expect(tester.getRect(toast).height, inExclusiveRange(37.4, 44));
    expect(handle.isDismissed, isFalse);
    await tester.pump(const Duration(milliseconds: 76));
    await tester.pump();
    expect(handle.isDismissed, isTrue);
    expect(toast, findsNothing);
  });

  testWidgets(
    'system toast replacement and keyboard position with reduced motion',
    (tester) async {
      _viewport(tester, reducedMotion: true, keyboard: 200);
      late BuildContext context;
      await tester.pumpWidget(
        OneUiApp(
          home: Builder(
            builder: (c) {
              context = c;
              return const SizedBox.expand();
            },
          ),
        ),
      );
      final first = showOneUiToast(
        context: context,
        message: 'First',
        style: OneUiToastStyle.system,
      );
      await tester.pump();
      final second = showOneUiToast(
        context: context,
        message: 'Second',
        style: OneUiToastStyle.system,
      );
      first.dismiss();
      await tester.pump();
      expect(first.isDismissed, isTrue);
      expect(second.isDismissed, isFalse);
      expect(find.text('First'), findsNothing);
      expect(find.text('Second'), findsOneWidget);
      final bounds = tester.getRect(find.byType(OneUiToast));
      expect(bounds.height, 44);
      expect(bounds.bottom, 564);
      await tester.pump(const Duration(milliseconds: 2001));
      await tester.pump();
      expect(second.isDismissed, isTrue);
      expect(find.text('Second'), findsNothing);
    },
  );

  testWidgets('enabling reduced motion during exit removes the old toast', (
    tester,
  ) async {
    _viewport(tester);
    late BuildContext context;
    await tester.pumpWidget(
      OneUiApp(
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox.expand();
          },
        ),
      ),
    );
    final handle = showOneUiToast(
      context: context,
      message: 'Dismiss',
      style: OneUiToastStyle.system,
      duration: const Duration(milliseconds: 300),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 675));
    expect(handle.isDismissed, isFalse);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pump();
    await tester.pump();
    expect(handle.isDismissed, isTrue);
    expect(find.text('Dismiss'), findsNothing);
  });
}
