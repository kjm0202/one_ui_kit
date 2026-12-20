import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void _s25(WidgetTester tester) {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.padding = const FakeViewPadding(top: 103);
  tester.view.viewPadding = const FakeViewPadding(top: 103);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}

Finder _button(String label) => find.byWidgetPredicate(
  (widget) => widget is OneUiTappable && widget.semanticsLabel == label,
);

void main() {
  for (final rtl in [false, true]) {
    testWidgets(
      'Messages composer action slots and title adornments (rtl=$rtl)',
      (tester) async {
        _s25(tester);
        var back = 0;
        var details = 0;
        var more = 0;
        await tester.pumpWidget(
          OneUiApp(
            themeMode: rtl ? OneUiThemeMode.dark : OneUiThemeMode.light,
            home: Directionality(
              textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
              child: Align(
                alignment: Alignment.topCenter,
                child: OneUiConversationBar(
                  title: 'A',
                  avatar: const SizedBox(key: ValueKey('avatar')),
                  sim: const OneUiMessageSimIcon(),
                  onTitlePressed: () => details++,
                  onBack: () => back++,
                  onMore: () => more++,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        double start(Finder finder) {
          final rect = tester.getRect(finder);
          return rtl ? 360 - rect.right : rect.left;
        }

        final nav = _button('Back');
        final overflow = _button('More options');
        final navIcon = find.descendant(
          of: nav,
          matching: find.byType(OneUiIcon),
        );
        final dots = find.descendant(
          of: overflow,
          matching: find.byType(OneUiIcon),
        );
        // Toolbar.Button.Navigation + ActionButton.Overflow, h442dp.
        expect(tester.getSize(nav), const Size.square(60));
        expect(start(nav), 0);
        expect(start(navIcon), 24);
        expect(
          tester.widget<OneUiIcon>(navIcon).color,
          rtl ? const Color(0xfffafaff) : const Color(0xff010102),
        );
        expect(tester.getSize(overflow), const Size(36, 60));
        expect(start(overflow), 308);
        expect(start(dots), 312);
        final shape = tester.widget<OneUiTappable>(overflow).shape!;
        expect(
          shape.getOuterPath(const Rect.fromLTWH(0, 0, 32, 48)).getBounds(),
          const Rect.fromLTWH(-8, 0, 48, 48),
        );
        // composer_toolbar_layout: avatar 32 + 10, SIM margin 4 and padding
        // 2 each side, then 6 and a 20dp ImageView with 1dp inset.
        expect(start(find.byKey(const ValueKey('avatar'))) * 3, 180);
        final label = find.text('A');
        expect(start(label) * 3, closeTo(306, .01));
        final sim = find.byType(OneUiMessageSimIcon);
        expect(
          start(sim) - start(label) - tester.getSize(label).width,
          closeTo(6, .01),
        );
        final toggle = find.byWidgetPredicate(
          (widget) =>
              widget is OneUiIcon && widget.icon.name == 'ic_appbar_open',
        );
        expect(start(toggle) - start(sim), closeTo(16 + 2 + 6 + 1, .01));
        expect(tester.getSize(toggle), const Size.square(18));
        expect(
          tester.widget<OneUiIcon>(toggle).color,
          rtl ? const Color(0xff99999e) : const Color(0xff252525),
        );
        await tester.tapAt(Offset(rtl ? 359 : 1, tester.getCenter(nav).dy));
        await tester.tap(toggle);
        await tester.tap(overflow);
        await tester.pumpAndSettle();
        expect((back, details, more), (1, 1, 1));
      },
    );
  }

  testWidgets('split mode uses its own resource independently of SafeArea', (
    tester,
  ) async {
    _s25(tester);
    Future<void> check(bool split, bool safe, double expected) async {
      await tester.pumpWidget(
        OneUiApp(
          home: Align(
            alignment: Alignment.topCenter,
            child: OneUiConversationBar(
              title: 'A',
              splitMode: split,
              includeTopInset: safe,
            ),
          ),
        ),
      );
      final bar = tester.getSize(find.byType(OneUiConversationBar));
      expect(bar.height * 3, closeTo(expected * 3 + (safe ? 103 : 0), .01));
      expect(find.byType(OneUiMessageSimIcon), findsNothing);
      expect(find.byType(AnimatedRotation), findsNothing);
      expect(_button('More options'), findsNothing);
    }

    // rz.f.x1: 0x7f0703fc (portrait/land) or 0x7f0703fd (split).
    await check(false, true, 63);
    await check(false, false, 63);
    await check(true, true, 64);
    await check(true, false, 64);
    tester.view.physicalSize = const Size(2340, 1080);
    await check(false, false, 56);
    expect(tester.getSize(_button('Back')), const Size(60, 56));
    await check(true, false, 64);
  });
}
