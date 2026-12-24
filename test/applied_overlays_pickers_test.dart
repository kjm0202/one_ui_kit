import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void _phone(WidgetTester t) {
  t.view.devicePixelRatio = 3;
  t.view.physicalSize = const Size(1080, 2340);
  addTearDown(t.view.reset);
}

Finder _key(String name) => find.byKey(ValueKey(name));

void main() {
  // Settings and Clock Base.V7.ThemeOverlay.AppCompat.[Light.]Dialog
  // backgroundDimAmount, rounded to 8-bit alpha.
  for (final (mode, expected) in [
    (OneUiThemeMode.light, const Color(0x2e000000)),
    (OneUiThemeMode.dark, const Color(0xa6000000)),
  ]) {
    testWidgets('SESL dialog and picker barriers in $mode', (t) async {
      _phone(t);
      await t.pumpWidget(OneUiApp(themeMode: mode, home: const Text('Open')));
      final first = DateTime(2026, 12);
      final last = DateTime(2027, 5);
      Future<void> check<T>(Future<T> result) async {
        await t.pumpAndSettle();
        final barrier = t
            .widgetList<ModalBarrier>(find.byType(ModalBarrier))
            .last;
        expect(barrier.color, expected);
        Navigator.of(t.element(find.text('Open'))).pop();
        await t.pumpAndSettle();
        await result;
      }

      await check(
        showOneUiDialog<void>(
          context: t.element(find.text('Open')),
          builder: (_) => const OneUiDialog(title: 'Dialog'),
        ),
      );
      await check(
        showOneUiDatePicker(
          context: t.element(find.text('Open')),
          firstDate: first,
          lastDate: last,
          initialDate: first,
        ),
      );
      await check(
        showOneUiDateRangePicker(
          context: t.element(find.text('Open')),
          firstDate: first,
          lastDate: last,
          currentDate: first,
        ),
      );
      await check(
        showOneUiTimePicker(
          context: t.element(find.text('Open')),
          style: OneUiTimePickerStyle.sesl,
          initialTime: const OneUiTimeOfDay(hour: 7, minute: 30),
        ),
      );
      await check(
        showOneUiColorPicker(
          context: t.element(find.text('Open')),
          initialColor: const Color(0xff387aff),
        ),
      );
    });
  }

  testWidgets('Custom dialog barriers and high contrast keep precedence', (
    t,
  ) async {
    _phone(t);
    const custom = Color(0x77345678);
    final dark = OneUiThemeData.dark();
    await t.pumpWidget(
      OneUiApp(
        themeMode: OneUiThemeMode.dark,
        darkTheme: dark.copyWith(
          colorScheme: dark.colorScheme.copyWith(scrim: custom),
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(highContrast: true, disableAnimations: true),
          child: child!,
        ),
        home: const Text('Open'),
      ),
    );
    for (final explicit in <Color?>[
      null,
      const Color(0x00000000),
      OneUiColors.darkScrim,
    ]) {
      final result = showOneUiDialog<void>(
        context: t.element(find.text('Open')),
        barrierColor: explicit,
        barrierDismissible: false,
        builder: (_) => const OneUiDialog(title: 'Dialog'),
      );
      await t.pumpAndSettle();
      final barrier = t
          .widgetList<ModalBarrier>(find.byType(ModalBarrier))
          .last;
      final expected = explicit ?? custom;
      // Flutter omits the paint for a fully transparent modal barrier.
      expect(barrier.color ?? const Color(0x00000000), expected);
      expect(barrier.dismissible, isFalse);
      final surface = find.descendant(
        of: find.byType(OneUiDialog),
        matching: find.byType(OneUiBlurSurface),
      );
      expect(t.widget<OneUiBlurSurface>(surface.first).enableBlur, isFalse);
      Navigator.of(t.element(find.text('Open'))).pop();
      await t.pumpAndSettle();
      await result;
    }
  });

  // sesl_time_picker_spinner.xml and Clock v1.j() allocate integer
  // physical pixels in two nested LinearLayouts, including the gutters.
  for (final (fullDay, left, expected) in [
    (false, false, [(61, 285), (386, 287), (673, 285)]),
    (false, true, [(61, 285), (346, 285), (671, 287)]),
    (true, false, [(136, 306), (578, 306)]),
  ]) {
    testWidgets('SESL spinner 340dp 24h=$fullDay periodLeft=$left', (t) async {
      _phone(t);
      await t.pumpWidget(
        OneUiApp(
          home: Center(
            child: SizedBox(
              width: 340,
              child: OneUiTimePicker(
                initialTime: const OneUiTimeOfDay(hour: 9, minute: 12),
                use24HourFormat: fullDay,
                periodOnLeft: left,
                style: OneUiTimePickerStyle.sesl,
              ),
            ),
          ),
        ),
      );
      final wheels = find.byType(OneUiWheelPicker);
      expect(wheels, findsNWidgets(expected.length));
      for (final (i, (start, width)) in expected.indexed) {
        final box = t.getRect(wheels.at(i));
        expect((box.left - 10) * 3, closeTo(start, .001));
        expect(box.width * 3, closeTo(width, .001));
      }
    });
  }

  testWidgets('Clock native_cal and native_spin share the 340dp dialog', (
    t,
  ) async {
    _phone(t);
    await t.pumpWidget(const OneUiApp(home: Text('Open')));
    final result = showOneUiDatePicker(
      context: t.element(find.text('Open')),
      firstDate: DateTime(2026, 12),
      lastDate: DateTime(2027, 5),
      initialDate: DateTime(2026, 12, 13),
      locale: const Locale('ko'),
    );
    await t.pumpAndSettle();
    final picker = find.byType(OneUiDatePicker);
    final icons = find.descendant(of: picker, matching: find.byType(OneUiIcon));
    expect(t.getRect(picker).left * 3, 75);
    expect(t.getRect(picker).width * 3, 930);
    final previous = t.widget<OneUiIcon>(icons.first);
    expect(previous.icon.strokePathIndices, isEmpty);
    expect(previous.icon.paths.single, startsWith('M6.97,1.293C7.407'));
    expect(previous.color!.a, .4);
    expect(t.getSize(icons.at(1)), const Size(22, 24));
    expect(t.getCenter(icons.last).dx * 3, closeTo(951, .001));
    final divider = find.byWidgetPredicate(
      (w) => w is ColoredBox && w.color.toARGB32() == 0x3B848487,
    );
    expect(t.getSize(divider), const Size(1, 16));
    await t.tap(icons.at(1));
    await t.pumpAndSettle();
    final caret = t.widget<AnimatedRotation>(
      find.descendant(of: picker, matching: find.byType(AnimatedRotation)),
    );
    expect(caret.turns, -.5);
    expect(caret.duration, const Duration(milliseconds: 350));
    final wheels = find.byType(ListWheelScrollView);
    for (final (i, (begin, end)) in [
      (142, 427),
      (427, 712),
      (712, 968),
    ].indexed) {
      final bounds = t.getRect(wheels.at(i));
      expect(bounds.left * 3, closeTo(begin, .001));
      expect(bounds.right * 3, closeTo(end, .001));
    }
    Navigator.of(t.element(picker)).pop();
    await t.pumpAndSettle();
    await result;
  });

  testWidgets(
    'AlertController customPanel without message clears redundant padding',
    (t) async {
      _phone(t);
      for (final title in [null, 'Title']) {
        await t.pumpWidget(
          OneUiApp(
            home: OneUiDialog(
              title: title,
              extraContent: const SizedBox(height: 60, key: ValueKey('custom')),
            ),
          ),
        );
        final top = title == null
            ? t.getTopLeft(find.byType(OneUiBlurSurface)).dy
            : t.getBottomLeft(find.text(title)).dy;
        expect(t.getTopLeft(_key('custom')).dy, top);
      }
    },
  );

  testWidgets(
    'picker3 uses six slots, seven in phone landscape, one shared with eyedropper',
    (t) async {
      _phone(t);
      for (final (width, height, count, dark, dropper) in [
        (360, 780, 5, false, true),
        (360, 780, 6, true, false),
        (780, 360, 7, true, false),
        (960, 600, 5, false, true),
      ]) {
        t.view.physicalSize = Size(width * 3.0, height * 3.0);
        await t.pumpWidget(
          OneUiApp(
            themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
            home: SingleChildScrollView(
              child: OneUiColorPicker(
                initialColor: const Color(0xff0000ff),
                showEyedropper: dropper,
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(_key('one-ui-recent-${count - 1}'), findsOneWidget);
        expect(_key('one-ui-recent-$count'), findsNothing);
        final slot = t.widget<Container>(
          find.descendant(
            of: _key('one-ui-recent-0'),
            matching: find.byType(Container),
          ),
        );
        final paint = slot.decoration! as BoxDecoration;
        expect(paint.color, Color(dark ? 0x26FCFCFF : 0x1A17171A));
        expect(paint.border!.dimensions.horizontal, 2);
      }
    },
  );

  testWidgets('SeslColorSpectrumView maps the midpoint to 175 degrees', (
    t,
  ) async {
    _phone(t);
    Color? value;
    await t.pumpWidget(
      OneUiApp(
        home: Center(
          child: OneUiColorPicker(
            initialColor: const Color(0xffff0000),
            initialMode: OneUiColorPickerMode.spectrum,
            onColorChanged: (c) => value = c,
          ),
        ),
      ),
    );
    await t.tap(_key('one-ui-spectrum'));
    await t.pump();
    expect(HSVColor.fromColor(value!).hue, closeTo(175, .25));
  });

  // Clock 12.6.06.2 sesl_alert_dialog_button_bar (-Vw.xml) selects the
  // AppCompat dialog button masks IQm.xml (light) and iXU.xml (night).
  // Both inset left/right by 4dp, with no RTL override. The pressed state
  // in sesl_recoil_dialog_button_selector (4_c.xml) scales both axes to .96.
  for (final (scale, direction, mode) in [
    (1.0, TextDirection.ltr, OneUiThemeMode.dark),
    (2.0, TextDirection.rtl, OneUiThemeMode.light),
  ]) {
    testWidgets('date picker paints rounded pressed ends at ${scale}x', (
      t,
    ) async {
      _phone(t);
      const screen = Key('screen');
      await t.pumpWidget(
        OneUiApp(
          themeMode: mode,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: Directionality(
              textDirection: direction,
              child: RepaintBoundary(key: screen, child: child),
            ),
          ),
          home: const Text('Open'),
        ),
      );
      final result = showOneUiDatePicker(
        context: t.element(find.text('Open')),
        locale: const Locale('ko'),
        firstDate: DateTime(2026, 12, 24),
        lastDate: DateTime(2030),
        initialDate: DateTime(2026, 12, 24),
      );
      await t.pumpAndSettle();
      final cancel = find.ancestor(
        of: find.text('취소'),
        matching: find.byType(OneUiTappable),
      );
      final target = t.getRect(cancel);
      // The drawable inset must not shrink the touch target.
      final press = await t.startGesture(
        target.centerLeft + const Offset(2, 0),
      );
      await t.pumpAndSettle();
      final boundary = t.renderObject<RenderRepaintBoundary>(
        find.byKey(screen),
      );
      final density = t.view.devicePixelRatio;
      final (bytes, width) = (await t.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: density);
        try {
          final data = await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          return (data!, image.width);
        } finally {
          image.dispose();
        }
      }))!;
      int pixel(Offset point) {
        final p = point * density;
        return bytes.getUint32(4 * (p.dy.floor() * width + p.dx.floor()));
      }

      final mask = Rect.fromCenter(
        center: target.center,
        width: (target.width - 8) * .96,
        height: target.height * .96,
      );
      final background = pixel(target.centerLeft + const Offset(2, 0));
      final tint = pixel(mask.centerLeft + const Offset(2, 0));
      expect(tint, isNot(background));
      // A 26dp radius clamps to half the normal button height. Check the
      // diagonal on both sides of the arc, away from antialiased pixels.
      final radius = (mask.height / 2).clamp(0.0, 26 * .96);
      for (final sign in [-1.0, 1.0]) {
        final edge = mask.center + Offset(sign * mask.width / 2, 0);
        expect(pixel(edge + Offset(sign, 0)), background);
        expect(pixel(edge - Offset(sign, 0)), tint);
        for (final y in [-1.0, 1.0]) {
          final corner = edge + Offset(0, y * mask.height / 2);
          final diagonal = Offset(sign, y) * radius;
          expect(pixel(corner - diagonal * .22), background);
          expect(pixel(corner - diagonal * .36), tint);
        }
      }
      await press.up();
      await t.pumpAndSettle();
      expect(await result, isNull);
    });
  }

  testWidgets(
    'dialog and picker action buttons use 26dp recoil pill with 4dp inset',
    (t) async {
      void expectActionButton(String label) {
        final button = find.ancestor(
          of: find.text(label),
          matching: find.byType(OneUiTappable),
        );
        expect(button, findsOneWidget, reason: label);
        final tappable = t.widget<OneUiTappable>(button);
        expect(
          tappable.shape,
          const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(26)),
          ),
          reason: label,
        );
        expect(
          tappable.hitPadding,
          const EdgeInsets.symmetric(horizontal: 4),
          reason: label,
        );
        expect(tappable.pressScale, 0.96, reason: label);
      }

      late BuildContext host;
      await t.pumpWidget(
        OneUiApp(
          home: Builder(
            builder: (context) {
              host = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      // 1. Standard OneUiDialog
      final alert = showOneUiDialog<void>(
        context: host,
        builder: (ctx) => OneUiDialog(
          title: 'Delete',
          actions: [
            OneUiDialogAction(
              label: 'Cancel',
              onPressed: () => Navigator.pop(ctx),
            ),
            OneUiDialogAction(
              label: 'Confirm',
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
      );
      await t.pumpAndSettle();
      expectActionButton('Cancel');
      expectActionButton('Confirm');
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      await alert;

      // 2. Date picker dialog
      final date = showOneUiDatePicker(
        context: host,
        firstDate: DateTime(2020),
        lastDate: DateTime(2030),
        initialDate: DateTime(2026, 12, 24),
      );
      await t.pumpAndSettle();
      expectActionButton('Cancel');
      expectActionButton('Done');
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      await date;

      // 3. Time picker dialog
      final time = showOneUiTimePicker(
        context: host,
        initialTime: const OneUiTimeOfDay(hour: 9, minute: 30),
      );
      await t.pumpAndSettle();
      expectActionButton('Cancel');
      expectActionButton('Done');
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      await time;

      // 4. Color picker dialog
      final color = showOneUiColorPicker(
        context: host,
        initialColor: OneUiColors.primary,
      );
      await t.pumpAndSettle();
      expectActionButton('Cancel');
      expectActionButton('Apply');
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      await color;
    },
  );
}
