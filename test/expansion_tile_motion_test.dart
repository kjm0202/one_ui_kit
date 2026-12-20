import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _child = ValueKey('expanded child');

Widget _host({
  bool reduced = false,
  bool visible = true,
  ValueChanged<bool>? onChange,
}) => OneUiApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: TickerMode(
      enabled: visible,
      child: ListView(
        children: [
          OneUiExpansionTile(
            title: const Text('Advanced'),
            onExpansionChanged: onChange,
            maintainState: true,
            children: const [SizedBox(key: _child, height: 100)],
          ),
        ],
      ),
    ),
  ),
);

void main() {
  final tile = find.byType(OneUiExpansionTile);
  final title = find.text('Advanced');

  testWidgets('expansion and chevron stay in sync when reversed', (
    tester,
  ) async {
    final changes = <bool>[];
    await tester.pumpWidget(_host(onChange: changes.add));
    final collapsed = tester.getSize(tile).height;
    await tester.tap(title);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
    final height = tester.getSize(tile).height;
    expect(height - collapsed, inExclusiveRange(0, 100));
    final rotation = tester.widget<RotationTransition>(
      find.descendant(of: tile, matching: find.byType(RotationTransition)),
    );
    expect(rotation.turns.value, closeTo((height - collapsed) / 200, .001));
    await tester.tap(title);
    await tester.pump();
    expect(tester.getSize(tile).height, height);
    await tester.pump(
      Duration(
        microseconds:
            (OneUiMotion.normal.inMicroseconds * (height - collapsed) / 100)
                .ceil() +
            1000,
      ),
    );
    expect(tester.getSize(tile).height, collapsed);
    expect(rotation.turns.value, 0);
    expect(changes, [true, false]);
  });

  testWidgets('reduced motion snaps a running expansion or collapse', (
    tester,
  ) async {
    await tester.pumpWidget(_host());
    final collapsed = tester.getSize(tile).height;
    await tester.tap(title);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.getSize(tile).height, lessThan(collapsed + 100));
    await tester.pumpWidget(_host(reduced: true));
    expect(tester.getSize(tile).height, collapsed + 100);
    expect(find.byKey(_child), findsOneWidget);
    await tester.pumpWidget(_host());
    await tester.tap(title);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.getSize(tile).height, greaterThan(collapsed));
    await tester.pumpWidget(_host(visible: false));
    expect(tester.getSize(tile).height, collapsed);
    expect(find.byKey(_child), findsNothing);
    await tester.pumpWidget(_host());
    expect(tester.getSize(tile).height, collapsed);
    await tester.pumpAndSettle();
  });
}
