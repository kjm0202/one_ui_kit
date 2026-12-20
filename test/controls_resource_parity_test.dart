import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _host(Widget child, {required bool dark}) => Directionality(
  textDirection: TextDirection.ltr,
  child: MediaQuery(
    data: const MediaQueryData(disableAnimations: true),
    child: OneUiTheme(
      data: dark ? OneUiThemeData.dark() : OneUiThemeData.light(),
      child: Center(child: child),
    ),
  ),
);

class _Circles extends TestRecordingCanvas {
  final colors = <int>[];

  @override
  void drawCircle(Offset center, double radius, Paint paint) {
    colors.add(paint.color.toARGB32());
  }
}

void main() {
  for (final dark in [false, true]) {
    testWidgets('DeviceDefault draws its own fill and label (dark=$dark)', (
      tester,
    ) async {
      const key = ValueKey('device-button');
      final button = find.byKey(key);
      final enabledFill = dark
          ? const Color(0xFF2D2D30)
          : const Color(0xFFE4E4E7);
      final labelColor = dark
          ? const Color(0xFFFAFAFF)
          : const Color(0xFF010102);

      for (final enabled in [true, false]) {
        await tester.pumpWidget(
          _host(
            OneUiButton(
              key: key,
              label: 'Apply',
              variant: OneUiButtonVariant.deviceDefault,
              onPressed: enabled ? () {} : null,
            ),
            dark: dark,
          ),
        );
        final fill = tester.widget<Container>(
          find.descendant(
            of: button,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Container &&
                  widget.padding != null &&
                  widget.decoration is ShapeDecoration,
            ),
          ),
        );
        final decoration = fill.decoration! as ShapeDecoration;
        final label = find.text('Apply');
        expect(tester.getSize(button).height, 52);
        expect(tester.getSize(button).width - tester.getSize(label).width, 32);
        expect(
          fill.padding,
          const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        );
        expect(
          decoration.color,
          enabled ? enabledFill : enabledFill.withValues(alpha: .4),
        );
        expect(
          (decoration.shape as RoundedRectangleBorder).borderRadius,
          BorderRadius.circular(18),
        );
        final labelStyle = DefaultTextStyle.of(tester.element(label)).style;
        expect(labelStyle.color, labelColor);
        expect(labelStyle.fontSize, 15);
        expect(labelStyle.fontWeight, FontWeight.w600);
        final labelOpacity = find.descendant(
          of: find.byWidgetPredicate((widget) => identical(widget, fill)),
          matching: find.byWidgetPredicate(
            (widget) => widget is Opacity && widget.opacity == .4,
          ),
        );
        expect(labelOpacity, enabled ? findsNothing : findsOneWidget);
      }
    });

    testWidgets('stepped slider uses state-specific tick colors (dark=$dark)', (
      tester,
    ) async {
      for (final enabled in [true, false]) {
        await tester.pumpWidget(
          _host(
            SizedBox(
              width: 224,
              child: OneUiSlider(
                value: .5,
                onChanged: enabled ? (_) {} : null,
                style: OneUiSliderStyle.stepped,
              ),
            ),
            dark: dark,
          ),
        );
        final control = find.byType(OneUiSlider);
        final canvas = _Circles();
        for (final widget in tester.widgetList<CustomPaint>(
          find.descendant(of: control, matching: find.byType(CustomPaint)),
        )) {
          widget.painter?.paint(canvas, const Size(208, 48));
        }
        final expected = enabled
            ? (dark ? const Color(0xFF636368) : const Color(0xFFA3A3A7))
            : (dark ? const Color(0xFF77777A) : const Color(0xFFA6A6A9));
        expect(canvas.colors, List.filled(5, expected.toARGB32()));
      }
    });

    testWidgets('compact chip uses its neutral SESL style (dark=$dark)', (
      tester,
    ) async {
      var tapped = 0;
      var deleted = 0;
      await tester.pumpWidget(
        _host(
          OneUiChip(
            label: 'Contact',
            onTap: () => tapped++,
            onDeleted: () => deleted++,
            deleteSemanticsLabel: 'Remove contact',
          ),
          dark: dark,
        ),
      );
      final chip = find.byType(OneUiChip);
      final label = tester.widget<Text>(find.text('Contact'));
      final background = tester.widget<AnimatedContainer>(
        find
            .descendant(of: chip, matching: find.byType(AnimatedContainer))
            .first,
      );
      expect(
        (background.decoration! as ShapeDecoration).color,
        dark ? const Color(0xFF3A3A3D) : const Color(0xFFE4E4E7),
      );
      expect(label.style!.fontSize, 14);
      expect(label.style!.fontWeight, FontWeight.w400);
      expect(
        label.style!.color,
        dark ? const Color(0xFFCCCCCE) : const Color(0xFF4D4D52),
      );
      expect(tester.getSize(chip).height, 32);
      final closeGlyph = tester.widget<OneUiIcon>(find.byType(OneUiIcon));
      expect(closeGlyph.size, 20);
      expect(closeGlyph.color, label.style!.color);
      await tester.tap(find.text('Contact'));
      await tester.tap(find.byType(OneUiIcon));
      expect(tapped, 1);
      expect(deleted, 1);
    });
  }
}
