import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void main() {
  testWidgets('changing group decorations preserves a running expansion', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Widget host({required bool showDividers, bool framed = true}) => OneUiApp(
      home: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        children: [
          OneUiCardGroup(
            showDividers: showDividers,
            header: framed ? 'Section' : null,
            footer: framed ? 'Section description' : null,
            dividerIndent: 16,
            dividerEndIndent: 16,
            dividerThickness: 1,
            children: const [
              OneUiListTile(title: 'First setting'),
              OneUiExpansionTile(
                title: Text('Advanced settings'),
                children: [SizedBox(height: 100, child: Text('Detail'))],
              ),
              OneUiListTile(title: 'Last setting'),
            ],
          ),
          const SizedBox(height: 800),
        ],
      ),
    );
    final tile = find.byType(OneUiExpansionTile);
    final scroll = find.byType(Scrollable);
    await tester.pumpWidget(host(showDividers: true));
    final position = tester.state<ScrollableState>(scroll).position;
    position.jumpTo(18);
    await tester.pumpAndSettle();
    final collapsed = tester.getSize(tile).height;
    final instance = tester.state(tile);
    final divider = find.byType(OneUiDivider).first;
    final dividerRect = tester.getRect(divider);
    final line = find.descendant(
      of: divider,
      matching: find.byType(ColoredBox),
    );
    expect(tester.getRect(line).left - dividerRect.left, 16);
    expect(dividerRect.right - tester.getRect(line).right, 16);
    expect(dividerRect.height, 1);
    expect(dividerRect.width, 340);

    await tester.tap(find.text('Advanced settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
    final intermediate = tester.getSize(tile).height;
    expect(intermediate - collapsed, inExclusiveRange(0, 100));

    await tester.pumpWidget(host(showDividers: false));
    expect(find.byType(OneUiDivider), findsNothing);
    expect(tester.state(tile), same(instance));
    expect(tester.getSize(tile).height, intermediate);
    expect(tester.state<ScrollableState>(scroll).position, same(position));
    expect(position.pixels, 18);
    await tester.pumpWidget(host(showDividers: false, framed: false));
    expect(tester.state(tile), same(instance));
    expect(tester.getSize(tile).height, intermediate);
    expect(position.pixels, 18);
    await tester.pumpAndSettle();
    expect(tester.getSize(tile).height, collapsed + 100);
  });

  testWidgets('a keyed expansion restores both targets after list recycling', (
    tester,
  ) async {
    const tileKey = PageStorageKey('advanced settings');
    const detailKey = ValueKey('detail list');
    await tester.pumpWidget(
      OneUiApp(
        home: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            height: 280,
            child: ListView.builder(
              itemCount: 30,
              itemBuilder: (_, index) => index == 0
                  ? OneUiCardGroup(
                      children: [
                        OneUiExpansionTile(
                          key: tileKey,
                          title: const Text('Advanced settings'),
                          initiallyExpanded: true,
                          children: [
                            SizedBox(
                              height: 100,
                              child: ListView.builder(
                                key: detailKey,
                                primary: false,
                                itemExtent: 30,
                                itemCount: 10,
                                itemBuilder: (_, i) => Text('Detail $i'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : OneUiListTile(title: 'Setting $index'),
            ),
          ),
        ),
      ),
    );
    final tile = find.byKey(tileKey);
    final position = tester
        .state<ScrollableState>(
          find.ancestor(of: tile, matching: find.byType(Scrollable)),
        )
        .position;
    final detailScroll = find.descendant(
      of: find.byKey(detailKey),
      matching: find.byType(Scrollable),
    );
    final collapsed = tester.getSize(tile).height - 100;
    tester.state<ScrollableState>(detailScroll).position.jumpTo(60);
    await tester.pumpAndSettle();
    for (final target in [false, true]) {
      final instance = tester.state(tile);
      await tester.tap(find.text('Advanced settings'));
      await tester.pumpAndSettle();
      final expected = collapsed + (target ? 100 : 0);
      expect(tester.getSize(tile).height, expected);
      position.jumpTo(960);
      await tester.pumpAndSettle();
      expect(find.byKey(tileKey, skipOffstage: false), findsNothing);
      position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(tester.state(tile), isNot(same(instance)));
      expect(tester.getSize(tile).height, expected);
      expect(detailScroll, target ? findsOneWidget : findsNothing);
      if (target) {
        expect(tester.state<ScrollableState>(detailScroll).position.pixels, 60);
      }
    }
  });

  testWidgets('a panel keeps a scrolled body while optional slots change', (
    tester,
  ) async {
    Widget host({required bool framed}) => OneUiApp(
      home: Align(
        alignment: Alignment.topCenter,
        child: OneUiPanel(
          showHandle: framed,
          title: framed ? 'Heading' : null,
          bottomBar: framed ? const Text('Footer') : null,
          child: SizedBox(
            height: 220,
            child: ListView.builder(
              itemExtent: 48,
              itemCount: 20,
              itemBuilder: (_, index) => Text('Panel row $index'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(host(framed: true));
    final scroll = find.byType(Scrollable);
    final position = tester.state<ScrollableState>(scroll).position;
    await tester.drag(scroll, const Offset(0, -115));
    await tester.pumpAndSettle();
    final offset = position.pixels;
    expect(offset, greaterThan(0));

    await tester.pumpWidget(host(framed: false));
    expect(tester.state<ScrollableState>(scroll).position, same(position));
    expect(position.pixels, offset);
    await tester.pumpWidget(host(framed: true));
    expect(tester.state<ScrollableState>(scroll).position, same(position));
    expect(position.pixels, offset);
  });
}
