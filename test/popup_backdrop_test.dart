import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit/src/foundation/popup_backdrop.dart';

const _trigger = ValueKey('trigger');
const _screen = ValueKey('screen');

Future<BuildContext> _mount(
  WidgetTester t, {
  Widget? page,
  bool blur = true,
  bool dark = false,
}) async {
  await t.pumpWidget(
    RepaintBoundary(
      key: _screen,
      child: OneUiApp(
        themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
        darkTheme: OneUiThemeData.dark(blurEnabled: blur),
        theme: OneUiThemeData.light(blurEnabled: blur),
        home: Stack(
          fit: StackFit.expand,
          children: [
            ?page,
            const Center(
              child: RepaintBoundary(
                child: SizedBox.square(key: _trigger, dimension: 12),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return t.element(find.byKey(_trigger));
}

Future<int?> _dialog(BuildContext context) => showOneUiDialog<int>(
  context: context,
  builder: (_) =>
      const OneUiDialog(title: 'Dialog', extraContent: SizedBox(height: 120)),
);

Future<int> _redMinusBlue(WidgetTester t) async {
  final screen = t.renderObject<RenderRepaintBoundary>(find.byKey(_screen));
  final point = t.getCenter(find.byType(OneUiBlurSurface));
  return (await t.runAsync(() async {
    final image = screen.toImageSync();
    try {
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      final index = (point.dy.floor() * image.width + point.dx.floor()) * 4;
      return bytes.getUint8(index) - bytes.getUint8(index + 2);
    } finally {
      image.dispose();
    }
  }))!;
}

void _expectMovingGlass() {
  // Browser popups keep the live filter for the whole transition.
  expect(find.byType(PopupBackdrop), kIsWeb ? findsNothing : findsOneWidget);
  expect(find.byType(BackdropFilter), kIsWeb ? findsOneWidget : findsNothing);
}

void main() {
  testWidgets(
    'dialog backdrop follows the platform during entry and is live at rest',
    (t) async {
      final color = ValueNotifier(const Color(0xffff0000));
      addTearDown(color.dispose);
      final source = await _mount(
        t,
        page: ValueListenableBuilder<Color>(
          valueListenable: color,
          builder: (_, value, _) => ColoredBox(color: value),
        ),
      );
      final result = _dialog(source);
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      _expectMovingGlass();
      expect(await _redMinusBlue(t), greaterThan(15));
      color.value = const Color(0xff0000ff);
      await t.pump(const Duration(milliseconds: 70));
      expect(await _redMinusBlue(t), kIsWeb ? lessThan(-15) : greaterThan(15));
      await t.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(await _redMinusBlue(t), lessThan(-15));
      Navigator.of(source).pop(7);
      await t.pump();
      await t.pump(const Duration(milliseconds: 25));
      _expectMovingGlass();
      expect(await _redMinusBlue(t), lessThan(-15));
      await t.pumpAndSettle();
      expect(await result, 7);
      expect(find.byType(PopupBackdrop), findsNothing);
    },
  );

  testWidgets('anchored dropdown survives a resize and interrupted entry', (
    t,
  ) async {
    // Light dropdowns have an opaque fill and already avoid blur entirely.
    final source = await _mount(t, dark: true);
    addTearDown(t.view.resetPhysicalSize);
    final result = showOneUiDropdownMenu<int>(
      context: source,
      position: const RelativeRect.fromLTRB(30, 90, 40, 60),
      items: const [OneUiMenuItem(value: 5, label: 'Action')],
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 35));
    _expectMovingGlass();
    t.view.physicalSize = const Size(700, 500);
    await t.pump();
    await t.pump(const Duration(milliseconds: 15));
    _expectMovingGlass();
    await t.tap(find.text('Action'));
    await t.pumpAndSettle();
    expect(await result, 5);
    expect(t.takeException(), isNull);
  });

  testWidgets('stacked dialogs never reuse a page beneath another popup', (
    t,
  ) async {
    final source = await _mount(t);
    final first = _dialog(source);
    await t.pumpAndSettle();
    final second = _dialog(t.element(find.byType(OneUiDialog)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    expect(find.byType(OneUiDialog), findsNWidgets(2));
    expect(find.byType(BackdropFilter), findsNWidgets(2));
    Navigator.of(source).pop(2);
    await t.pumpAndSettle();
    expect(await second, 2);
    Navigator.of(source).pop(1);
    await t.pumpAndSettle();
    expect(await first, 1);
  });

  testWidgets('keyboard insets restore live blur without losing the dialog', (
    t,
  ) async {
    final source = await _mount(t);
    addTearDown(t.view.resetViewInsets);
    final result = _dialog(source);
    await t.pump();
    await t.pump(const Duration(milliseconds: 40));
    _expectMovingGlass();
    final owner = t.element(find.byType(OneUiDialog));
    t.view.viewInsets = const FakeViewPadding(bottom: 110);
    await t.pump();
    await t.pump(const Duration(milliseconds: 40));
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(t.element(find.byType(OneUiDialog)), same(owner));
    Navigator.of(source).pop(3);
    await t.pumpAndSettle();
    expect(await result, 3);
  });

  testWidgets('disabled blur avoids capture and filter', (t) async {
    final source = await _mount(t, blur: false);
    final result = _dialog(source);
    await t.pump();
    await t.pump(const Duration(milliseconds: 45));
    expect(find.byType(PopupBackdrop), findsNothing);
    expect(find.byType(BackdropFilter), findsNothing);
    Navigator.of(source).pop();
    await t.pumpAndSettle();
    expect(await result, isNull);
  });

  testWidgets('a texture on the page keeps the live path', (t) async {
    final source = await _mount(t, page: const Texture(textureId: 42));
    final result = _dialog(source);
    await t.pump();
    await t.pump(const Duration(milliseconds: 75));
    expect(find.byType(BackdropFilter), findsOneWidget);
    Navigator.of(source).pop();
    await t.pumpAndSettle();
    expect(await result, isNull);
  });

  testWidgets('a supplied popup backdrop wins over automatic capture', (
    t,
  ) async {
    const custom = ValueKey('custom');
    await t.pumpWidget(
      OneUiApp(
        home: OneUiPopupBackdrop(
          builder: (_) => const SizedBox.expand(key: custom),
          child: const SizedBox.expand(key: _trigger),
        ),
      ),
    );
    await t.pumpAndSettle();
    final source = t.element(find.byKey(_trigger));
    final result = _dialog(source);
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(find.byKey(custom), findsOneWidget);
    expect(find.byType(PopupBackdrop), findsNothing);
    await t.pumpAndSettle();
    expect(find.byKey(custom), findsOneWidget);
    Navigator.of(source).pop();
    await t.pumpAndSettle();
    expect(await result, isNull);
  });
}
