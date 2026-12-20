import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _host(
  Widget child, {
  bool dark = false,
  bool blur = true,
  bool highContrast = false,
  double scale = 1,
  TextDirection direction = TextDirection.ltr,
}) => OneUiApp(
  theme: dark
      ? OneUiThemeData.dark(blurEnabled: blur)
      : OneUiThemeData.light(blurEnabled: blur),
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        highContrast: highContrast,
        textScaler: TextScaler.linear(scale),
      ),
      child: Directionality(
        textDirection: direction,
        child: Center(child: child),
      ),
    ),
  ),
);

void main() {
  final glass = find.byType(OneUiBlurSurface);

  for (final dark in [false, true]) {
    testWidgets('popup and dialog share SESL shadow colors, dark=$dark', (
      t,
    ) async {
      final brightness = dark ? Brightness.dark : Brightness.light;
      final ambient = Color(dark ? 0x1A000000 : 0x0A000000);
      final spot = Color(dark ? 0x59000000 : 0x1A000000);
      for (final elevation in OneUiElevation.values) {
        final popup = elevation == OneUiElevation.medium;
        await t.pumpWidget(
          _host(
            popup
                ? const OneUiDropdownMenu<int>(
                    items: [OneUiMenuItem(value: 1, label: 'Share')],
                  )
                : const OneUiDialog(title: 'Share'),
            dark: dark,
          ),
        );
        final surface = t.widget<OneUiBlurSurface>(glass);
        expect(surface.borderRadius, BorderRadius.circular(26));
        expect(
          surface.shape,
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        );
        expect(elevation.dp, popup ? 4 : 8);
        expect(surface.shadows, same(elevation.shadowsFor(brightness)));
        expect(surface.shadows, [
          BoxShadow(color: ambient, blurRadius: popup ? 1 : 2),
          BoxShadow(
            color: spot,
            blurRadius: popup ? 5 : 14,
            offset: Offset(0, popup ? 1 : 2),
          ),
        ]);
        expect(() => surface.shadows!.clear(), throwsUnsupportedError);
      }
      await t.pumpWidget(
        _host(
          const OneUiDialog(style: OneUiDialogStyle.legacy, title: 'Share'),
          dark: dark,
        ),
      );
      expect(t.widget<OneUiBlurSurface>(glass).shadows, isNull);
    });
  }

  testWidgets('a dark popup has an opaque fallback for each blur veto', (
    t,
  ) async {
    for (final theme in [true, false]) {
      for (final local in [true, false]) {
        for (final contrast in [true, false]) {
          await t.pumpWidget(
            _host(
              OneUiDropdownMenu<int>(
                items: const [OneUiMenuItem(value: 1, label: 'Share')],
                useBlur: local,
              ),
              dark: true,
              blur: theme,
              highContrast: contrast,
            ),
          );
          // A contrast change vetoes blur on the first frame, including
          // while OneUiApp interpolates its previous and new themes.
          if (contrast) {
            expect(find.byType(BackdropFilter), findsNothing);
          }
          await t.pumpAndSettle();
          final surface = t.widget<OneUiBlurSurface>(glass);
          final enabled = theme && local && !contrast;
          expect(surface.enableBlur, enabled);
          expect(surface.fallbackColor, const Color(0xFF252528));
          expect(surface.borderSide!.width, contrast ? 1 : 0);
          expect(
            find.byType(BackdropFilter),
            enabled ? findsOneWidget : findsNothing,
          );
          if (!enabled) {
            expect(
              find.descendant(
                of: glass,
                matching: find.byWidgetPredicate(
                  (w) =>
                      w is DecoratedBox &&
                      w.decoration is ShapeDecoration &&
                      (w.decoration as ShapeDecoration).color ==
                          const Color(0xFF252528),
                ),
              ),
              findsOneWidget,
            );
          }
        }
      }
    }
  });

  testWidgets('dropdown stays scrollable below both height limits', (t) async {
    int? selected;
    Widget menu(double maxHeight) => _host(
      ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: OneUiDropdownMenu<int>(
          items: List.generate(
            20,
            (i) => OneUiMenuItem(value: i, label: 'Item $i'),
          ),
          onSelected: (i) => selected = i,
        ),
      ),
      highContrast: true,
    );
    await t.pumpWidget(menu(550));
    expect(t.getSize(glass).height, 464);
    await t.pumpWidget(menu(170));
    expect(t.getSize(glass).height, 170);
    expect(find.text('Item 19').hitTestable(), findsNothing);
    await t.drag(find.byType(SingleChildScrollView), const Offset(0, -1400));
    await t.pumpAndSettle();
    await t.tap(find.text('Item 19'));
    expect(selected, 19);
  });

  for (final direction in TextDirection.values) {
    testWidgets('suggested action uses a trailing 32dp button in $direction', (
      t,
    ) async {
      var hits = 0;
      await t.pumpWidget(
        _host(
          OneUiSnackbar(
            message: 'Saved',
            actionLabel: 'Undo',
            onActionPressed: () => hits++,
          ),
          direction: direction,
        ),
      );
      final button = find.byType(OneUiTappable);
      final action = t.getRect(button);
      final strip = t.getRect(glass);
      expect(strip.height, 44);
      expect(action.height, 32);
      expect(action.center.dy, strip.center.dy);
      expect(action.width - t.getSize(find.text('Undo')).width, 32);
      expect(
        direction == TextDirection.ltr
            ? strip.right - action.right
            : action.left - strip.left,
        6,
      );
      final style = t.widget<Text>(find.text('Undo')).style!;
      expect(style.fontWeight, FontWeight.w600);
      expect(style.fontSize, 13);
      expect(
        t.widget<OneUiTappable>(button).pressedOverlay,
        const Color(0x1A000000),
      );
      await t.tap(button);
      expect(hits, 1);
    });
  }

  for (final direction in TextDirection.values) {
    testWidgets(
      'stacking retains the snackbar action and focus in $direction',
      (t) async {
        var activated = 0;
        final button = find.byType(OneUiTappable);
        Future<void> show(
          double width,
          String message, {
          double height = 300,
        }) async {
          await t.pumpWidget(
            _host(
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: width, maxHeight: height),
                child: OneUiSnackbar(
                  message: message,
                  actionLabel: 'Undo',
                  onActionPressed: () => activated++,
                ),
              ),
              direction: direction,
            ),
          );
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        }

        void checkEnd(double gap) {
          final strip = t.getRect(glass);
          final action = t.getRect(button);
          expect(
            direction == TextDirection.ltr
                ? strip.right - action.right
                : action.left - strip.left,
            closeTo(gap, .001),
          );
          expect(strip.bottom - action.bottom, closeTo(6, .001));
        }

        await show(360, 'Saved');
        checkEnd(6);
        expect(t.getSize(glass).width, lessThan(360));
        final focus = Focus.of(t.element(find.text('Undo')));
        final actionState = t.state(button);
        focus.requestFocus();
        await t.pumpAndSettle();
        for (final (width, message) in [
          (142.0, 'Saved'),
          (360.0, 'One\nTwo'),
        ]) {
          await show(width, message);
          expect(
            t.getTopLeft(button).dy,
            greaterThanOrEqualTo(t.getBottomLeft(find.text(message)).dy),
          );
          checkEnd(12);
          expect(t.state(button), same(actionState));
          expect(focus.hasPrimaryFocus, isTrue);
          await t.sendKeyEvent(LogicalKeyboardKey.enter);
          await t.pump();
        }
        expect(activated, 2);
        await show(360, 'Saved');
        checkEnd(6);
        expect(focus.hasPrimaryFocus, isTrue);
        expect(t.state(button), same(actionState));
        const long = 'First\nSecond\nThird\nFourth\nLast';
        await show(190, long, height: 76);
        final scroll = t
            .state<ScrollableState>(
              find.descendant(of: glass, matching: find.byType(Scrollable)),
            )
            .position;
        expect(scroll.maxScrollExtent, greaterThan(0));
        expect(button.hitTestable(), findsOneWidget);
        expect(t.widget<Text>(find.text(long)).maxLines, isNull);
        scroll.jumpTo(scroll.maxScrollExtent);
        await t.pump();
        expect(
          t.getTopLeft(find.text(long)).dy,
          closeTo(t.getTopLeft(glass).dy + 8, .01),
        );
        scroll.jumpTo(0);
        await t.pump();
        await t.tap(button);
        expect(activated, 3);
      },
    );
  }

  testWidgets('a short keyboard viewport keeps the snackbar action reachable', (
    t,
  ) async {
    addTearDown(t.view.reset);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(176, 280);
    t.view.padding = const FakeViewPadding(top: 20);
    t.view.viewInsets = const FakeViewPadding(bottom: 180);
    await t.pumpWidget(const OneUiApp(home: Text('Home')));
    var activated = 0;
    final handle = showOneUiSnackbar(
      context: t.element(find.text('Home')),
      icon: OneUiIcons.home,
      message: 'A long message with an action in a very short window',
      actionLabel: 'Undo',
      onActionPressed: () => activated++,
    );
    await t.pump();
    final bounds = t.getRect(glass);
    expect(bounds.top, greaterThanOrEqualTo(20));
    expect(bounds.bottom, 97);
    final scroll = t.state<ScrollableState>(
      find.descendant(of: glass, matching: find.byType(Scrollable)),
    );
    expect(scroll.position.maxScrollExtent, greaterThan(0));
    expect(find.text('Undo').hitTestable(), findsOneWidget);
    Focus.of(t.element(find.text('Undo'))).requestFocus();
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pump();
    expect(activated, 1);
    expect(handle.isDismissed, isTrue);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'a scrollable message without an action starts at the first line',
    (t) async {
      const content = 'First\nAnother\nThird\nFourth\nLast';
      await t.pumpWidget(
        _host(
          const SizedBox(height: 65, child: OneUiSnackbar(message: content)),
        ),
      );
      final text = find.text(content);
      expect(t.getTopLeft(text).dy - t.getTopLeft(glass).dy, 8);
      await t.drag(glass, const Offset(0, -100));
      await t.pumpAndSettle();
      expect(
        t.getBottomRight(glass).dy - t.getBottomRight(text).dy,
        closeTo(8, .01),
      );
    },
  );

  testWidgets('snackbar actions wrap, scale and disable without overflow', (
    t,
  ) async {
    for (final style in OneUiToastActionStyle.values) {
      await t.pumpWidget(
        _host(
          SizedBox(
            width: 160,
            child: OneUiSnackbar(
              message: 'Task complete',
              actionLabel: 'Undo',
              actionStyle: style,
            ),
          ),
          direction: TextDirection.rtl,
          scale: 2.5,
        ),
      );
      final pill = style == OneUiToastActionStyle.pill;
      final button = find.byType(OneUiTappable);
      final action = t.widget<OneUiTappable>(button);
      expect(action.onTap, isNull);
      expect(action.pressedOverlay, Color(pill ? 0x1A000000 : 0x29FFFFFF));
      expect(t.getSize(button).height, greaterThan(32));
      expect(
        t.getTopLeft(button).dy,
        greaterThanOrEqualTo(t.getBottomLeft(find.text('Task complete')).dy),
      );
      expect(t.takeException(), isNull);
    }
  });
}
