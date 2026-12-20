import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void main() {
  for (final direction in TextDirection.values) {
    testWidgets(
      'FAB settles when motion is disabled during resize in ${direction.name}',
      (tester) async {
        var presses = 0;
        const label = 'Create record';
        Widget host(bool expanded, {bool reduced = false}) => OneUiApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: Directionality(
              textDirection: direction,
              child: Center(
                child: SizedBox(
                  width: 250,
                  child: Center(
                    child: OneUiFloatingActionButton(
                      icon: OneUiIcons.add,
                      label: expanded ? label : null,
                      onPressed: () => presses++,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final fab = find.byType(OneUiFloatingActionButton);
        await tester.pumpWidget(host(true, reduced: true));
        final expanded = tester.getRect(fab);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(host(false));
        expect(tester.getSize(fab).width, 56);
        await tester.pumpWidget(host(true));
        await tester.pump(const Duration(milliseconds: 40));
        expect(tester.getSize(fab).width, inExclusiveRange(56, expanded.width));

        final focus = Focus.of(tester.element(find.text(label)));
        focus.requestFocus();
        await tester.pump();
        await tester.pumpWidget(host(true, reduced: true));
        expect(tester.getRect(fab), expanded);
        expect(Focus.of(tester.element(find.text(label))), same(focus));
        expect(focus.hasPrimaryFocus, isTrue);
        await tester.tapAt(Offset(expanded.right - 18, expanded.center.dy));
        expect(presses, 1);
        await tester.pumpAndSettle();
      },
    );
  }
}
