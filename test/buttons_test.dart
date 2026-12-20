import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/src/buttons/buttons.dart';
import 'package:one_ui_kit/src/foundation/foundation.dart';
import 'package:one_ui_kit/src/icons/icons.dart';
import 'package:one_ui_kit/src/overlays/one_ui_progress_indicator.dart';

Widget _host(
  Widget child, {
  bool dark = false,
  bool rtl = false,
  bool reduced = false,
  double width = 360,
}) => Directionality(
  textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
  child: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: OneUiTheme(
      data: dark ? OneUiThemeData.dark() : OneUiThemeData.light(),
      child: Center(
        child: SizedBox(
          width: width,
          child: Align(alignment: Alignment.center, child: child),
        ),
      ),
    ),
  ),
);

Widget _app(Widget child) => WidgetsApp(
  color: const Color(0xFFFFFFFF),
  home: child,
  pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
    settings: settings,
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
  ),
);

void main() {
  testWidgets('Compact action insets preserve room for larger labels', (
    tester,
  ) async {
    for (final scale in [1.0, 2.0]) {
      await tester.pumpWidget(
        _host(
          MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: OneUiButton(
              label: 'OK',
              labelStyle: const TextStyle(fontSize: 15, height: 21 / 15),
              variant: OneUiButtonVariant.text,
              size: OneUiButtonSize.small,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minHeight: 33,
              onPressed: () {},
            ),
          ),
        ),
      );
      final rect = tester.getRect(find.byType(OneUiButton));
      final text = tester.getRect(find.text('OK'));
      expect(rect.height, closeTo(21 * scale + 12, .01));
      expect(rect.width - text.width, closeTo(20, .01));
      expect(text.center, rect.center);
    }
  });

  for (final dark in [false, true]) {
    for (final variant in OneUiButtonVariant.values) {
      testWidgets('button $variant dark=$dark paints and activates', (
        tester,
      ) async {
        var taps = 0;
        await tester.pumpWidget(
          _host(
            OneUiButton(
              label: 'Continue',
              icon: OneUiIcons.add,
              trailingIcon: OneUiIcons.check,
              variant: variant,
              onPressed: () => taps++,
            ),
            dark: dark,
          ),
        );
        final colors =
            (dark ? OneUiThemeData.dark() : OneUiThemeData.light()).colorScheme;
        final decoration =
            tester
                    .widget<Container>(
                      find
                          .descendant(
                            of: find.byType(OneUiButton),
                            matching: find.byWidgetPredicate(
                              (w) =>
                                  w is Container &&
                                  w.decoration is ShapeDecoration,
                            ),
                          )
                          .first,
                    )
                    .decoration!
                as ShapeDecoration;
        expect(
          decoration.shape,
          variant == OneUiButtonVariant.deviceDefault
              ? isA<RoundedRectangleBorder>()
              : isA<StadiumBorder>(),
        );
        expect(
          tester.widget<OneUiTappable>(find.byType(OneUiTappable)).shape,
          decoration.shape,
        );
        final recoil = tester.widget<OneUiTappable>(find.byType(OneUiTappable));
        expect(recoil.pressScale, .96);
        expect(recoil.pressDuration, const Duration(milliseconds: 100));
        expect(recoil.releaseDuration, const Duration(milliseconds: 350));
        expect(recoil.pressCurve, Curves.linear);
        expect(recoil.releaseCurve, OneUiMotion.standard);
        switch (variant) {
          case OneUiButtonVariant.accent:
            expect(decoration.color, colors.primary);
          case OneUiButtonVariant.tonal:
            expect(decoration.color, colors.containerBackground);
          case OneUiButtonVariant.outlined:
            expect((decoration.shape as StadiumBorder).side.width, 1);
          case OneUiButtonVariant.text:
            expect(decoration.color, const Color(0x00000000));
          case OneUiButtonVariant.galaxyAi:
            expect(decoration.gradient, colors.galaxyAiGradient);
            expect(
              tester.widget<OneUiIcon>(find.byType(OneUiIcon).first).color,
              OneUiColors.white,
            );
          case OneUiButtonVariant.deviceDefault:
            expect(
              decoration.color,
              dark ? const Color(0xFF2D2D30) : const Color(0xFFE4E4E7),
            );
        }
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(taps, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('DeviceDefault button expands a bounded ripple from touch', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        OneUiButton(
          label: 'Apply',
          variant: OneUiButtonVariant.deviceDefault,
          expanded: true,
          onPressed: () => taps++,
        ),
        width: 164,
      ),
    );
    final button = find.byType(OneUiButton);
    final bounds = tester.getRect(button);
    expect(bounds.size, const Size(164, 52));
    final style = DefaultTextStyle.of(tester.element(find.text('Apply'))).style;
    expect(style.fontSize, 15);
    expect(style.fontWeight, FontWeight.w600);
    expect(style.color, const Color(0xFF010102));
    final tappable = tester.widget<OneUiTappable>(find.byType(OneUiTappable));
    final outline = tappable.shape! as RoundedRectangleBorder;
    expect(outline.borderRadius, BorderRadius.circular(18));

    final gesture = await tester.startGesture(
      bounds.topLeft + const Offset(226 / 3, 30),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 25));
    final oval = find.descendant(of: button, matching: find.byType(ClipOval));
    Rect ripple() =>
        tester.widget<ClipOval>(oval).clipper!.getClip(bounds.size);
    expect(ripple().center.dx, closeTo(226 / 3, .5));
    expect(ripple().width, closeTo(100, 3));
    expect(ripple().contains(const Offset(40, 26)), isTrue);
    expect(ripple().contains(const Offset(15, 26)), isFalse);
    final paint = find.descendant(
      of: oval,
      matching: find.byType(DecoratedBox),
    );
    double alpha() =>
        (tester.widget<DecoratedBox>(paint).decoration as ShapeDecoration)
            .color
            ?.a ??
        0;
    expect(alpha(), closeTo(26 / 255 * .25, .001));
    await tester.pump(const Duration(milliseconds: 50));
    expect(alpha(), closeTo(26 / 255 * .75, .001));
    expect(ripple().width, greaterThan(120));
    await tester.pump(const Duration(milliseconds: 150));
    expect(ripple().center, const Offset(82, 26));
    expect(tester.getRect(button), bounds);
    await gesture.cancel();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 175));
    expect(
      alpha(),
      closeTo(26 / 255 * (1 - OneUiMotion.standard.transform(.5)), .001),
    );
    await tester.pump(const Duration(milliseconds: 175));
    expect(alpha(), 0);
    expect(taps, 0);
  });

  for (final size in OneUiButtonSize.values) {
    testWidgets('button $size minimum height', (tester) async {
      await tester.pumpWidget(
        _host(OneUiButton(label: 'OK', size: size, onPressed: () {})),
      );
      expect(
        tester.getSize(find.byType(OneUiButton)).height,
        [36.0, 48.0, 60.0][size.index],
      );
    });
  }

  testWidgets('expanded button, custom content, custom colors and long press', (
    tester,
  ) async {
    var longPresses = 0;
    await tester.pumpWidget(
      _host(
        OneUiButton(
          iconWidget: const SizedBox.square(dimension: 18),
          expanded: true,
          onLongPress: () => longPresses++,
          backgroundColor: const Color(0xFF123456),
          foregroundColor: const Color(0xFFABCDEF),
          child: const Text('Custom'),
        ),
      ),
    );
    expect(tester.getSize(find.byType(OneUiButton)).width, 360);
    await tester.longPress(find.text('Custom'));
    expect(longPresses, 1);
  });

  testWidgets('loading uses the four-dot indicator in the leading icon slot', (
    tester,
  ) async {
    const tint = Color(0xFF5522FF);
    for (final (size, side) in [
      (OneUiButtonSize.small, 18.0),
      (OneUiButtonSize.medium, 20.0),
      (OneUiButtonSize.large, 24.0),
    ]) {
      Widget sample(bool loading) => _host(
        OneUiButton(
          label: 'Sync',
          size: size,
          foregroundColor: tint,
          icon: OneUiIcons.add,
          loading: loading,
          onPressed: () {},
        ),
      );
      await tester.pumpWidget(sample(false));
      final labelRect = tester.getRect(find.text('Sync'));
      await tester.pumpWidget(sample(true));
      final dots = find.byType(OneUiCircularProgressIndicator);
      expect(tester.getSize(dots), Size.square(side));
      final indicator = tester.widget<OneUiCircularProgressIndicator>(dots);
      expect(indicator.value, isNull);
      expect(indicator.color, tint);
      expect(find.byType(OneUiIcon), findsNothing);
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.getRect(find.text('Sync')), labelRect);
      await tester.pumpWidget(sample(false));
      await tester.pumpAndSettle();
      expect(dots, findsNothing);
      expect(find.byType(OneUiIcon), findsOneWidget);
    }
  });

  testWidgets(
    'loading and disabled prevent taps; reduced motion stops loading ticker',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          OneUiButton(label: 'Loading', loading: true, onPressed: () => taps++),
          reduced: true,
        ),
      );
      await tester.tap(find.text('Loading'));
      await tester.pumpAndSettle();
      expect(taps, 0);
      expect(
        tester.widget<OneUiTappable>(find.byType(OneUiTappable)).enabled,
        isFalse,
      );
      await tester.pumpWidget(_host(const OneUiButton(label: 'Disabled')));
      await tester.tap(find.text('Disabled'));
      expect(
        tester.widget<OneUiTappable>(find.byType(OneUiTappable)).enabled,
        isFalse,
      );
    },
  );

  testWidgets('keyboard activation, semantics and press scale', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(
      _app(
        _host(
          OneUiButton(
            label: 'Go',
            semanticsLabel: 'Launch',
            onPressed: () => taps++,
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Launch'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(taps, 1);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Go')),
    );
    await tester.pump(const Duration(milliseconds: 110));
    await tester.pump(const Duration(milliseconds: 150));
    expect(
      tester.widget<ScaleTransition>(find.byType(ScaleTransition)).scale.value,
      0.96,
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 2);
    handle.dispose();
  });

  testWidgets('reduced motion avoids press scaling', (tester) async {
    await tester.pumpWidget(
      _host(OneUiButton(label: 'Go', onPressed: () {}), reduced: true),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Go')),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(
      tester.widget<ScaleTransition>(find.byType(ScaleTransition)).scale.value,
      1,
    );
    await gesture.up();
  });

  for (final style in OneUiIconButtonStyle.values) {
    testWidgets('icon button $style hit target and tap', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          OneUiIconButton(
            icon: OneUiIcons.search,
            style: style,
            onPressed: () => taps++,
          ),
          dark: true,
        ),
      );
      expect(tester.getSize(find.byType(OneUiIconButton)), const Size(48, 48));
      expect(
        find.byType(OneUiBlurSurface),
        style == OneUiIconButtonStyle.encapsulated
            ? findsOneWidget
            : findsNothing,
      );
      await tester.tap(find.byType(OneUiIconButton));
      expect(taps, 1);
    });
  }

  testWidgets('icon button custom glyph, badge, tooltip and RTL', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    const badge = ValueKey('badge');
    await tester.pumpWidget(
      _app(
        _host(
          OneUiIconButton(
            iconWidget: const SizedBox.square(dimension: 20),
            size: 40,
            iconSize: 20,
            badge: const SizedBox(key: badge, width: 8, height: 8),
            tooltip: 'Search',
            onPressed: () {},
          ),
          rtl: true,
        ),
      ),
    );
    expect(find.bySemanticsLabel('Search'), findsOneWidget);
    expect(find.byType(RawTooltip), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(badge)).dx,
      tester.getTopLeft(find.byType(OneUiIconButton)).dx,
    );
    handle.dispose();
  });

  testWidgets('disabled icon button and FAB remain labeled without Overlay', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OneUiIconButton(icon: OneUiIcons.search, tooltip: 'Find'),
            OneUiFloatingActionButton(
              icon: OneUiIcons.add,
              semanticsLabel: 'Create',
            ),
          ],
        ),
      ),
    );
    expect(find.bySemanticsLabel('Find'), findsOneWidget);
    expect(find.bySemanticsLabel('Create'), findsOneWidget);
    for (final tappable in tester.widgetList<OneUiTappable>(
      find.byType(OneUiTappable),
    )) {
      expect(tappable.onTap, isNull);
    }
    expect(find.byType(RawTooltip), findsNothing);
    handle.dispose();
  });

  for (final dark in [false, true]) {
    testWidgets('icon tooltip paints the SESL popup and fade (dark=$dark)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          _host(
            OneUiIconButton(
              icon: OneUiIcons.search,
              tooltip: 'Find files',
              onPressed: () {},
            ),
            dark: dark,
          ),
        ),
      );
      final tooltip = find.byType(RawTooltip);
      expect(
        tester.state<RawTooltipState>(tooltip).ensureTooltipVisible(),
        true,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 75));
      final label = find.text('Find files');
      final fade = find
          .ancestor(of: label, matching: find.byType(FadeTransition))
          .first;
      expect(
        tester.widget<FadeTransition>(fade).opacity.value,
        closeTo(.75, .001),
      );
      final surface = find.descendant(
        of: fade,
        matching: find.byType(DecoratedBox),
      );
      final box =
          tester.widget<DecoratedBox>(surface).decoration as BoxDecoration;
      final style = tester.widget<Text>(label).style!;
      expect(style.fontSize, 16);
      expect(
        style.color,
        dark ? const Color(0xFFFAFAFF) : const Color(0xFF252528),
      );
      expect(
        box.color,
        dark ? const Color(0xFF3A3A3D) : const Color(0xFFFCFCFF),
      );
      expect(box.borderRadius, BorderRadius.circular(22));
      expect(
        tester.getSize(surface) - tester.getSize(label),
        const Offset(56, 32),
      );
      await tester.pump(const Duration(milliseconds: 75));
      expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
    });
  }

  for (final style in OneUiFabStyle.values) {
    testWidgets('FAB $style circular and extended', (tester) async {
      var taps = 0;
      Widget fab(String? label) => _host(
        OneUiFloatingActionButton(
          icon: OneUiIcons.add,
          style: style,
          label: label,
          onPressed: () => taps++,
        ),
      );
      await tester.pumpWidget(fab(null));
      expect(
        tester.getSize(find.byType(OneUiFloatingActionButton)),
        const Size(56, 56),
      );
      await tester.pumpWidget(fab('New item'));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(OneUiFloatingActionButton)).width,
        greaterThan(56),
      );
      await tester.tap(find.text('New item'));
      expect(taps, 1);
    });
  }

  testWidgets('mini FAB and reduced motion', (tester) async {
    await tester.pumpWidget(
      _host(
        const OneUiFloatingActionButton(icon: OneUiIcons.add, mini: true),
        reduced: true,
      ),
    );
    expect(
      tester.getSize(find.byType(OneUiFloatingActionButton)),
      const Size(44, 44),
    );
    expect(
      tester.widget<AnimatedSize>(find.byType(AnimatedSize)).duration,
      Duration.zero,
    );
  });

  testWidgets(
    'floating toolbar and bottom dock callbacks, selection, disabled and labels',
    (tester) async {
      var taps = 0;
      final actions = [
        OneUiToolbarAction(
          icon: OneUiIcons.add,
          label: 'Add',
          selected: true,
          onPressed: () => taps++,
        ),
        const OneUiToolbarAction(
          icon: OneUiIcons.delete,
          label: 'Delete',
          destructive: true,
        ),
      ];
      await tester.pumpWidget(_host(OneUiFloatingToolbar(actions: actions)));
      expect(find.byType(OneUiBlurSurface), findsOneWidget);
      final surface = tester.widget<OneUiBlurSurface>(
        find.byType(OneUiBlurSurface),
      );
      expect(surface.shape, const StadiumBorder());
      expect(surface.padding, const EdgeInsets.all(6));
      expect(surface.shadows, const [
        BoxShadow(
          color: Color(0x40000000),
          blurRadius: 16.2,
          offset: Offset(0, 7),
        ),
      ]);
      await tester.tap(find.text('Add'));
      await tester.tap(find.text('Delete'));
      expect(taps, 1);
      expect(
        tester
            .widgetList<OneUiTappable>(find.byType(OneUiTappable))
            .first
            .semanticsSelected,
        isTrue,
      );
      await tester.pumpWidget(
        _host(OneUiBottomBar(actions: actions), dark: true),
      );
      await tester.tap(find.text('Add'));
      expect(taps, 2);
      await tester.pumpWidget(
        _host(OneUiFloatingToolbar(actions: actions, showLabels: false)),
      );
      expect(find.text('Add'), findsNothing);
    },
  );

  testWidgets('floating toolbar preserves capsule and slot dimensions', (
    tester,
  ) async {
    const actions = [
      OneUiToolbarAction(icon: OneUiIcons.add, label: 'Add'),
      OneUiToolbarAction(icon: OneUiIcons.delete, label: 'Edit'),
      OneUiToolbarAction(icon: OneUiIcons.share, label: 'Send'),
      OneUiToolbarAction(icon: OneUiIcons.check, label: 'OK'),
      OneUiToolbarAction(icon: OneUiIcons.close, label: 'Exit'),
    ];
    final bar = find.byType(OneUiFloatingToolbar);
    final slots = find.byType(OneUiTappable);
    for (final dark in [false, true]) {
      await tester.pumpWidget(
        _host(
          OneUiFloatingToolbar(actions: actions, enableBlur: true),
          dark: dark,
        ),
      );
      expect(tester.getSize(bar), const Size(282, 53));
      expect(
        tester.getTopLeft(slots.first) - tester.getTopLeft(bar),
        const Offset(6, 6),
      );
      for (final slot in slots.evaluate()) {
        expect((slot.renderObject! as RenderBox).size, const Size(54, 41));
      }
      final surface = find.byType(OneUiBlurSurface);
      final tint =
          tester.widget<OneUiBlurSurface>(surface).color ??
          OneUiTheme.of(tester.element(surface)).colorScheme.blurTint;
      expect(
        tint,
        dark
            ? OneUiColors.darkBlurTint
            : OneUiColors.white.withValues(alpha: .6),
      );
    }
    await tester.pumpWidget(
      _host(OneUiFloatingToolbar(actions: actions), width: 220),
    );
    expect(tester.getSize(bar).width, 220);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'compact action bar matches the S25 Clock slots in both directions',
    (tester) async {
      const actions = [
        OneUiToolbarAction(icon: OneUiIcons.close, label: 'Cancel'),
        OneUiToolbarAction(icon: OneUiIcons.check, label: 'Save'),
      ];
      final buttons = find.byType(OneUiButton);
      final capsule = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is ShapeDecoration &&
            (widget.decoration as ShapeDecoration).shape ==
                const StadiumBorder() &&
            (widget.decoration as ShapeDecoration).color ==
                const Color(0xFFF9F9F9),
      );
      for (final rtl in [false, true]) {
        await tester.pumpWidget(
          _host(OneUiActionBar(compact: true, actions: actions), rtl: rtl),
        );
        expect(tester.getSize(capsule).width, closeTo(583 / 3, .001));
        expect(tester.getSize(capsule).height, 52);
        for (var index = 0; index < actions.length; index++) {
          expect(
            tester.getSize(buttons.at(index)).width,
            closeTo(272 / 3, .001),
          );
          expect(tester.getSize(buttons.at(index)).height, 40);
        }
        final left = buttons.at(rtl ? 1 : 0);
        final right = buttons.at(rtl ? 0 : 1);
        expect(
          tester.getTopLeft(right).dx - tester.getTopRight(left).dx,
          closeTo(1, .001),
        );
        expect(
          tester.getTopLeft(left) - tester.getTopLeft(capsule),
          const Offset(6, 6),
        );
      }
    },
  );

  testWidgets('narrow action bar keeps icons, actions and accessible names', (
    tester,
  ) async {
    var taps = 0;
    final bar = OneUiActionBar(
      showIcons: true,
      actions: [
        const OneUiToolbarAction(icon: OneUiIcons.add, label: 'Add'),
        OneUiToolbarAction(
          icon: OneUiIcons.share,
          label: 'Share',
          onPressed: () => taps++,
        ),
        const OneUiToolbarAction(icon: OneUiIcons.delete, label: 'Delete'),
      ],
    );
    await tester.pumpWidget(_host(bar, width: 220));
    expect(find.byType(OneUiIcon), findsNWidgets(3));
    expect(find.text('Share'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Share'));
    expect(taps, 1);
    await tester.pumpWidget(_host(bar, width: 520));
    expect(find.text('Share'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('action bar equal widths and logical lower bar slots', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        OneUiActionBar(
          actions: [
            OneUiToolbarAction(
              icon: OneUiIcons.close,
              label: 'Cancel',
              onPressed: () => taps++,
            ),
            OneUiToolbarAction(
              icon: OneUiIcons.check,
              label: 'Save',
              onPressed: () => taps++,
            ),
            const OneUiToolbarAction(
              icon: OneUiIcons.delete,
              label: 'Delete',
              destructive: true,
            ),
          ],
        ),
      ),
    );
    final buttons = find.byType(OneUiButton);
    final colors = OneUiThemeData.light().colorScheme;
    final bar = find.byWidgetPredicate(
      (w) =>
          w is DecoratedBox &&
          w.decoration is ShapeDecoration &&
          (w.decoration as ShapeDecoration).shape ==
              StadiumBorder(side: BorderSide(color: colors.border, width: 0.5)),
    );
    expect(tester.getSize(bar).height, 52);
    final dividers = find.byWidgetPredicate(
      (w) =>
          w is Container && w.color == colors.onSurface.withValues(alpha: 0.28),
    );
    expect(dividers, findsNWidgets(2));
    expect(tester.getSize(dividers.first), const Size(1, 16));
    expect(
      tester.getSize(buttons.at(0)).width,
      closeTo(tester.getSize(buttons.at(2)).width, 0.01),
    );
    await tester.tap(find.text('Save'));
    expect(taps, 1);
    await tester.pumpWidget(
      _host(
        const OneUiSimpleLowerBar(
          leading: Text('Leading'),
          center: Text('Center'),
          trailing: Text('Trailing'),
          blur: true,
        ),
        rtl: true,
      ),
    );
    expect(
      tester.getCenter(find.text('Leading')).dx,
      greaterThan(tester.getCenter(find.text('Trailing')).dx),
    );
    expect(find.byType(OneUiBlurSurface), findsOneWidget);
    expect(
      tester.widget<OneUiBlurSurface>(find.byType(OneUiBlurSurface)).shape,
      const StadiumBorder(),
    );
  });

  for (final dark in [false, true]) {
    testWidgets('lower bar has a separate 60 dp action in dark=$dark', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        _host(
          OneUiSimpleLowerBar(
            leading: const Text('Suggested action'),
            actionIcon: OneUiIcons.add,
            actionSemanticsLabel: 'Add item',
            onActionPressed: () => taps++,
          ),
          dark: dark,
        ),
      );
      final color = (dark ? OneUiThemeData.dark() : OneUiThemeData.light())
          .colorScheme
          .foreground;
      Finder surface(ShapeBorder shape) => find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration == ShapeDecoration(color: color, shape: shape),
      );
      final pill = surface(const StadiumBorder());
      final action = surface(const CircleBorder());
      expect(tester.getSize(pill), const Size(279, 48));
      expect(tester.getSize(action), const Size(60, 60));
      expect(tester.getTopLeft(action).dx - tester.getTopRight(pill).dx, 21);
      expect(tester.getCenter(action).dy, tester.getCenter(pill).dy);
      expect(find.bySemanticsLabel('Add item'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Add item'));
      expect(taps, 1);
      handle.dispose();
    });
  }

  testWidgets('lower bar custom action works with blur and RTL', (
    tester,
  ) async {
    var taps = 0;
    const customKey = ValueKey('custom action');
    await tester.pumpWidget(
      _host(
        OneUiSimpleLowerBar(
          center: const Text('Utility'),
          actionButton: GestureDetector(
            key: customKey,
            behavior: HitTestBehavior.opaque,
            onTap: () => taps++,
            child: const SizedBox.square(dimension: 32),
          ),
          blur: true,
        ),
        rtl: true,
      ),
    );
    final pill = find.byType(OneUiBlurSurface);
    expect(tester.getSize(pill).height, 48);
    expect(tester.widget<OneUiBlurSurface>(pill).shape, const StadiumBorder());
    expect(
      tester.getCenter(find.byKey(customKey)).dx,
      lessThan(tester.getCenter(pill).dx),
    );
    await tester.tap(find.byKey(customKey));
    expect(taps, 1);
  });

  testWidgets('app dock has equally spaced fixed slots and optional drawer', (
    tester,
  ) async {
    const drawer = ValueKey('drawer');
    final keys = List.generate(4, (i) => ValueKey('app $i'));
    var taps = 0;
    final items = [for (final key in keys) SizedBox(key: key)];
    await tester.pumpWidget(
      _host(
        OneUiBottomBar.dock(
          items: items,
          trailingAction: GestureDetector(
            key: drawer,
            behavior: HitTestBehavior.opaque,
            onTap: () => taps++,
          ),
        ),
        width: 399,
      ),
    );
    expect(tester.getSize(find.byType(OneUiBottomBar)), const Size(399, 99));
    for (final key in keys) {
      expect(tester.getSize(find.byKey(key)), const Size(60, 60));
    }
    expect(tester.getSize(find.byKey(drawer)), const Size(24, 24));
    expect(
      tester.getTopLeft(find.byKey(keys.first)).dx -
          tester.getTopLeft(find.byType(OneUiBottomBar)).dx,
      17,
    );
    final gaps = [
      for (var i = 0; i < keys.length - 1; i++)
        tester.getTopLeft(find.byKey(keys[i + 1])).dx -
            tester.getTopRight(find.byKey(keys[i])).dx,
      tester.getTopLeft(find.byKey(drawer)).dx -
          tester.getTopRight(find.byKey(keys.last)).dx,
    ];
    for (final gap in gaps) {
      expect(gap, closeTo(25.25, 0.01));
    }
    await tester.tap(find.byKey(drawer));
    expect(taps, 1);

    await tester.pumpWidget(
      _host(OneUiBottomBar.dock(items: items, blur: true), width: 200),
    );
    expect(tester.getSize(find.byType(OneUiBottomBar)).height, 99);
    expect(find.byType(OneUiBlurSurface), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(find.byKey(drawer), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final columns in [2, 3]) {
    testWidgets('grid $columns columns, selected and disabled actions', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          OneUiButtonGrid(
            columns: columns,
            unified: columns == 3,
            items: [
              OneUiButtonGridItem(
                icon: OneUiIcons.add,
                label: 'A',
                subtitle: 'More',
                selected: true,
                onPressed: () => taps++,
              ),
              const OneUiButtonGridItem(icon: OneUiIcons.check, label: 'B'),
              const OneUiButtonGridItem(icon: OneUiIcons.close, label: 'C'),
              const OneUiButtonGridItem(icon: OneUiIcons.search, label: 'D'),
            ],
          ),
        ),
      );
      expect(
        tester.getTopLeft(find.byType(OneUiTappable).at(columns)).dy,
        greaterThan(tester.getTopLeft(find.byType(OneUiTappable).first).dy),
      );
      await tester.tap(find.text('A'));
      await tester.tap(find.text('B'));
      expect(taps, 1);
      expect(tester.takeException(), isNull);
    });
  }

  for (final dark in [false, true]) {
    testWidgets('grid icon contrast and optional selection border dark=$dark', (
      tester,
    ) async {
      final colors =
          (dark ? OneUiThemeData.dark() : OneUiThemeData.light()).colorScheme;
      Widget grid({bool border = false, bool unified = true}) => _host(
        OneUiButtonGrid(
          columns: 2,
          unified: unified,
          showSelectionBorder: border,
          items: [
            OneUiButtonGridItem(
              icon: OneUiIcons.add,
              label: 'A',
              selected: true,
              onPressed: () {},
            ),
          ],
        ),
        dark: dark,
      );
      Iterable<ShapeDecoration> decorations() => tester
          .widgetList<Container>(find.byType(Container))
          .map((w) => w.decoration)
          .whereType<ShapeDecoration>();
      ShapeDecoration circle() =>
          decorations().singleWhere((d) => d.shape is CircleBorder);
      OneUiSquircleBorder tile() =>
          (tester
                          .widget<Container>(
                            find.byWidgetPredicate(
                              (w) =>
                                  w is Container &&
                                  w.constraints?.minHeight == 91,
                            ),
                          )
                          .decoration!
                      as ShapeDecoration)
                  .shape
              as OneUiSquircleBorder;

      await tester.pumpWidget(grid());
      expect(
        circle().color,
        dark ? colors.foreground : const Color(0xFFE4E4E7),
      );
      expect(tile().side, BorderSide.none);
      expect(
        tester
            .widget<OneUiTappable>(find.byType(OneUiTappable))
            .semanticsSelected,
        isTrue,
      );
      expect(
        tester.widget<OneUiIcon>(find.byType(OneUiIcon)).color,
        colors.primary,
      );

      await tester.pumpWidget(grid(border: true));
      expect(tile().side, BorderSide(color: colors.primary));
      await tester.pumpWidget(grid(unified: false));
      expect(circle().color, const Color(0x00000000));
    });
  }

  for (final large in [false, true]) {
    testWidgets('chip selection animates its shape for 450ms (large=$large)', (
      tester,
    ) async {
      Widget chip(bool selected, {bool reduced = false}) => _host(
        large
            ? OneUiLargeChip(
                label: 'Choice',
                selected: selected,
                onSelected: (_) {},
              )
            : OneUiChip(
                label: 'Choice',
                selected: selected,
                onSelected: (_) {},
              ),
        reduced: reduced,
      );
      final surface = find.byWidgetPredicate(
        (w) =>
            w is AnimatedContainer &&
            w.child != null &&
            w.decoration is ShapeDecoration,
      );
      ShapeDecoration painted() =>
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: surface,
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as ShapeDecoration;

      await tester.pumpWidget(chip(false));
      final initial = painted();
      await tester.pumpWidget(chip(true));
      final animation = tester.widget<AnimatedContainer>(surface);
      final target = animation.decoration! as ShapeDecoration;
      expect(animation.duration, const Duration(milliseconds: 450));
      expect(animation.curve, OneUiMotion.standard);
      expect(initial.shape, isA<OneUiSquircleBorder>());
      expect(target.shape, isA<OneUiSquircleBorder>());
      expect(painted(), initial);
      await tester.pump(const Duration(milliseconds: 225));
      final progress = OneUiMotion.standard.transform(.5);
      expect(
        painted().color,
        Color.lerp(initial.color, target.color, progress),
      );
      expect(
        (painted().shape as OneUiSquircleBorder).side.width,
        closeTo(
          (target.shape as OneUiSquircleBorder).side.width * progress,
          .001,
        ),
      );
      await tester.pump(const Duration(milliseconds: 225));
      expect(painted(), target);
      await tester.pumpWidget(chip(false, reduced: true));
      expect(tester.widget<AnimatedContainer>(surface).duration, Duration.zero);
      expect(painted(), initial);
    });
  }

  testWidgets('chip selection and deletion are independent', (tester) async {
    bool? selected;
    var deletes = 0;
    await tester.pumpWidget(
      _host(
        OneUiChip(
          label: 'Filter',
          selected: true,
          onSelected: (value) => selected = value,
          onDeleted: () => deletes++,
        ),
        rtl: true,
      ),
    );
    expect(
      tester.widget<OneUiIcon>(find.byType(OneUiIcon).first).icon,
      OneUiIcons.check,
    );
    await tester.tap(find.text('Filter'));
    expect(selected, false);
    await tester.tap(find.byType(OneUiTappable).last);
    expect(deletes, 1);
    expect(selected, false);
  });

  testWidgets('large chip group single and multi selection', (tester) async {
    Set<int> selection = {0};
    const chips = [
      OneUiLargeChip(label: 'First', icon: OneUiIcons.add),
      OneUiLargeChip(label: 'Second', subtitle: 'Subtitle'),
      OneUiLargeChip(label: 'Third'),
    ];
    Widget group({required bool multi}) => _host(
      OneUiLargeChipGroup(
        chips: chips,
        selectedIndices: selection,
        multiSelect: multi,
        scrollable: multi,
        onSelectionChanged: (value) => selection = value,
      ),
      dark: true,
    );
    await tester.pumpWidget(group(multi: false));
    await tester.tap(find.text('Second'));
    expect(selection, {1});
    await tester.pumpWidget(group(multi: true));
    await tester.tap(find.text('First'));
    expect(selection, {0, 1});
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    await tester.pumpWidget(group(multi: true));
    await tester.tap(find.text('First'));
    expect(selection, {1});
  });

  testWidgets(
    'large chip counts align at the end and retain checkmark overrides in groups',
    (tester) async {
      final selected = <int>{0, 1, 2, 3};
      Set<int>? changed;
      await tester.pumpWidget(
        _host(
          OneUiLargeChipGroup(
            multiSelect: true,
            selectedIndices: selected,
            onSelectionChanged: (value) => changed = value,
            chips: const [
              OneUiLargeChip(
                label: 'Scheduled',
                icon: OneUiIcons.add,
                trailingText: '1',
              ),
              OneUiLargeChip(
                label: 'Both',
                trailingText: '2',
                showCheckmark: true,
              ),
              OneUiLargeChip(label: 'Legacy'),
              OneUiLargeChip(label: 'No mark', showCheckmark: false),
            ],
          ),
        ),
      );
      final chips = find.byType(OneUiLargeChip);
      final counts = [find.text('1'), find.text('2')];
      for (var i = 0; i < counts.length; i++) {
        expect(
          tester.widget<Text>(counts[i]).style!.fontWeight,
          FontWeight.w700,
        );
        expect(
          tester.getBottomRight(chips.at(i)).dx -
              tester.getBottomRight(counts[i]).dx,
          13.5,
        );
      }
      expect(
        tester.getBottomRight(chips.first).dy -
            tester.getBottomRight(counts.first).dy,
        13.5,
      );
      Finder checks(int i) => find.descendant(
        of: chips.at(i),
        matching: find.byWidgetPredicate(
          (w) => w is OneUiIcon && w.icon == OneUiIcons.check,
        ),
      );
      expect(checks(0), findsNothing);
      expect(checks(1), findsOneWidget);
      expect(checks(2), findsOneWidget);
      expect(checks(3), findsNothing);
      await tester.tap(counts.first);
      expect(changed, {1, 2, 3});
    },
  );
}
