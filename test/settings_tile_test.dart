import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void main() {
  Widget host(Widget tile, {TextDirection direction = TextDirection.ltr}) =>
      OneUiApp(
        home: Directionality(
          textDirection: direction,
          child: Center(child: SizedBox(width: 340, child: tile)),
        ),
      );

  for (final direction in TextDirection.values) {
    testWidgets('a tall split row has no dead strip in ${direction.name}', (
      tester,
    ) async {
      var taps = 0;
      var toggles = 0;
      const key = ValueKey('trailing');
      await tester.pumpWidget(
        host(
          OneUiListTile(
            titleWidget: LayoutBuilder(
              builder: (_, constraints) => const Text('Detail'),
            ),
            showVerticalDivider: true,
            trailing: GestureDetector(
              key: key,
              behavior: HitTestBehavior.opaque,
              onTap: () => toggles++,
              child: const SizedBox(width: 48, height: 112),
            ),
            onTap: () => taps++,
          ),
          direction: direction,
        ),
      );
      final recoil = tester.widget<OneUiTappable>(find.byType(OneUiTappable));
      expect(recoil.pressScale, .99);
      expect(recoil.pressDuration, const Duration(milliseconds: 100));
      expect(recoil.releaseDuration, const Duration(milliseconds: 350));
      expect(recoil.pressCurve, Curves.linear);
      expect(recoil.releaseCurve, OneUiMotion.standard);
      final rect = tester.getRect(find.byType(OneUiListTile));
      final x = direction == TextDirection.ltr
          ? rect.left + 75
          : rect.right - 75;
      await tester.tapAt(Offset(x, rect.top + 8));
      await tester.tapAt(Offset(x, rect.bottom - 8));
      await tester.tap(find.byKey(key));
      expect(taps, 2);
      expect(toggles, 1);
    });

    testWidgets(
      'settings value and switch have separate actions in ${direction.name}',
      (tester) async {
        var opened = 0;
        var toggled = 0;
        await tester.pumpWidget(
          host(
            OneUiCardGroup(
              children: [
                OneUiListTile.settings(
                  title: 'Display',
                  subtitle: 'Auto',
                  showVerticalDivider: true,
                  onTap: () => opened++,
                  trailing: OneUiSwitch(
                    compact: true,
                    value: false,
                    onChanged: (_) => toggled++,
                  ),
                ),
              ],
            ),
            direction: direction,
          ),
        );
        final row = tester.getRect(find.byType(OneUiListTile));
        final title = tester.getRect(find.text('Display'));
        final textStart = direction == TextDirection.ltr
            ? title.left - row.left
            : row.right - title.right;
        expect(textStart, closeTo(18, .01));
        expect(row.height, closeTo(193 / 3, .01));
        expect(tester.getSize(find.byType(OneUiVerticalDivider)).height, 22);
        await tester.tap(find.text('Auto'));
        await tester.tap(find.byType(OneUiSwitch));
        await tester.pumpAndSettle();
        expect(opened, 1);
        expect(toggled, 1);
      },
    );
  }

  testWidgets('disabling the row also disables the trailing switch in place', (
    tester,
  ) async {
    var toggles = 0;
    Widget build(bool enabled) => host(
      OneUiListTile.settings(
        title: 'Repeat',
        enabled: enabled,
        showVerticalDivider: true,
        onTap: () {},
        trailing: OneUiSwitch(
          compact: true,
          value: false,
          semanticsLabel: 'Repeat switch',
          onChanged: (_) => toggles++,
        ),
      ),
    );
    final control = find.byType(OneUiSwitch);
    await tester.pumpWidget(build(true));
    final state = tester.state(control);
    final gesture = await tester.startGesture(tester.getCenter(control));
    await gesture.moveBy(const Offset(24, 0));
    await tester.pumpWidget(build(false));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(toggles, 0);
    final semantics = tester.getSemantics(control).getSemanticsData();
    expect(semantics.flagsCollection.isEnabled, ui.Tristate.isFalse);
    expect(semantics.hasAction(ui.SemanticsAction.tap), isFalse);
    expect(tester.state(control), same(state));
    await tester.pumpWidget(build(true));
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(toggles, 1);
  });

  testWidgets('disabled rows keep their radio and checkbox values readable', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        OneUiListTile(
          title: 'Reminder',
          enabled: false,
          leading: OneUiCheckbox(value: true, onChanged: (_) {}),
          trailing: OneUiRadio<int>(value: 1, groupValue: 1, onChanged: (_) {}),
        ),
      ),
    );
    for (final control in [OneUiCheckbox, OneUiRadio<int>]) {
      final semantics = tester
          .getSemantics(find.byType(control))
          .getSemanticsData();
      expect(semantics.flagsCollection.isEnabled, ui.Tristate.isFalse);
      expect(semantics.flagsCollection.isChecked, ui.CheckedState.isTrue);
      expect(semantics.hasAction(ui.SemanticsAction.tap), isFalse);
    }
  });

  testWidgets('settings labels keep a custom family and grow with text scale', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        OneUiTheme(
          data: OneUiThemeData.light(
            fontFamily: 'Custom',
            primaryColor: const Color(0xff007744),
          ),
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2.2)),
            child: const OneUiListTile.settings(
              title: '편안하게 화면 보기',
              subtitle: '최적화',
            ),
          ),
        ),
      ),
    );
    TextStyle style(String label) =>
        DefaultTextStyle.of(tester.element(find.text(label))).style;
    expect(style('편안하게 화면 보기').fontFamily, 'Custom');
    expect(style('최적화').color, const Color(0xff007744));
    expect(tester.getSize(find.byType(OneUiListTile)).height, greaterThan(100));
    expect(tester.takeException(), isNull);
  });
}
