import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/src/buttons/one_ui_button.dart';
import 'package:one_ui_kit/src/foundation/foundation.dart';

void main() {
  Future<TextStyle> render(
    WidgetTester tester, {
    OneUiThemeData? theme,
    OneUiButtonVariant variant = OneUiButtonVariant.deviceDefault,
    OneUiButtonSize size = OneUiButtonSize.medium,
    bool customChild = false,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: OneUiTheme(
            data: theme ?? OneUiThemeData.light(),
            child: Center(
              child: OneUiButton(
                label: customChild ? null : 'Apply',
                variant: variant,
                size: size,
                onPressed: () {},
                child: customChild ? const Text('Apply') : null,
              ),
            ),
          ),
        ),
      ),
    );
    final label = find.descendant(
      of: find.byType(OneUiButton),
      matching: find.byType(RichText),
    );
    final text = tester.widget<RichText>(label);
    final style = text.text.style!;
    expect(
      text.textScaler.scale(style.fontSize!),
      closeTo(style.fontSize! * textScale, .01),
    );
    return style;
  }

  testWidgets('medium system labels use the S25 metrics in both themes', (
    tester,
  ) async {
    for (final theme in [OneUiThemeData.light(), OneUiThemeData.dark()]) {
      final style = await render(tester, theme: theme);
      expect(style.fontFamily, OneUiTypography.defaultFontFamily);
      expect(style.fontSize, 15);
      expect(style.fontWeight, FontWeight.w600);
      final button = find.byType(OneUiButton);
      expect(tester.getSize(button).height, 52);
      final center = tester.getCenter(button);
      final label = tester.getCenter(find.byType(RichText));
      expect(label.dx, closeTo(center.dx, .01));
      expect(label.dy, closeTo(center.dy, .01));
      await render(tester, theme: theme, textScale: 2.5);
      expect(tester.getSize(button).height, greaterThan(52));
    }
  });

  testWidgets('custom faces and child widgets retain their label metrics', (
    tester,
  ) async {
    final custom = OneUiThemeData.light(fontFamily: 'Example Face');
    final style = await render(tester, theme: custom);
    expect(style.fontFamily, 'Example Face');
    expect(style.fontSize, 15);
    expect(style.fontWeight, FontWeight.w500);
    final base = OneUiThemeData.light();
    final labelOverride = base.copyWith(
      textTheme: base.textTheme.copyWith(
        labelLarge: custom.textTheme.labelLarge,
      ),
    );
    final overridden = await render(tester, theme: labelOverride);
    expect(overridden.fontFamily, 'Example Face');
    expect(overridden.fontSize, 15);
    final child = await render(tester, customChild: true);
    expect(child.fontSize, 15);
    for (final (size, expected) in [
      (OneUiButtonSize.small, 14),
      (OneUiButtonSize.large, 20),
    ]) {
      expect((await render(tester, size: size)).fontSize, expected);
    }
    final accent = await render(tester, variant: OneUiButtonVariant.accent);
    expect(accent.fontSize, 15);
    expect(accent.fontWeight, FontWeight.w700);
  });
}
