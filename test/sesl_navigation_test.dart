import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

final _glass = find.byType(OneUiBlurSurface);
final _slots = find.byType(OneUiTappable);
final _marker = find.byKey(const ValueKey('one-ui-navigation-indicator'));

Widget _bar({
  int count = 3,
  int index = 0,
  bool? showLabels,
  bool dock = false,
  bool highContrast = false,
  bool reduced = true,
  Size size = const Size(500, 780),
  double? availableWidth,
  TextDirection direction = TextDirection.ltr,
  double density = 3,
  double scale = 1,
  Widget? badge,
  OneUiNavigationBarStyle style = OneUiNavigationBarStyle.floating,
  ValueChanged<int>? onSelected,
}) => OneUiApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: size,
      textScaler: TextScaler.linear(scale),
      disableAnimations: reduced,
      highContrast: highContrast,
      devicePixelRatio: density,
    ),
    child: Directionality(
      textDirection: direction,
      child: Center(
        child: SizedBox(
          width: availableWidth ?? size.width,
          child: OneUiNavigationBar(
            destinations: [
              for (var i = 0; i < count; i++)
                OneUiNavigationDestination(
                  icon: OneUiIcons.home,
                  label: 'Tab $i',
                  badge: i == 1 ? badge : null,
                ),
            ],
            selectedIndex: index,
            style: style,
            showLabels: showLabels,
            onDestinationSelected: onSelected ?? (_) {},
            fabIcon: dock ? OneUiIcons.add : null,
            onFabPressed: dock ? () {} : null,
          ),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('labeled main tab dots round their 1.5dp insets to pixels', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      for (final (density, pixels) in const [(2.0, 3), (2.625, 4), (3.0, 5)]) {
        await tester.pumpWidget(
          _bar(
            style: OneUiNavigationBarStyle.appTabs,
            density: density,
            direction: direction,
            badge: const OneUiBadge.navigation(),
          ),
        );
        final icon = tester.getRect(find.byType(OneUiIcon).at(1));
        final dot = tester.getRect(find.byType(OneUiBadge));
        final inset = direction == TextDirection.ltr
            ? icon.right - dot.left
            : dot.right - icon.left;
        expect(inset * density, closeTo(pixels, .001));
        expect((dot.top - icon.top) * density, closeTo(pixels, .001));
      }
    }
  });

  testWidgets(
    'fixed bar measures its menu by local width, in physical pixels',
    (tester) async {
      for (final (window, width, menuPixels) in [
        (const Size(589, 411), 589.0, 1767),
        (const Size(590, 360), 590.0, 1327),
        (const Size(800, 600), 400.0, 1200),
        (const Size(800, 600), 600.0, 1350),
      ]) {
        for (final labels in [true, false]) {
          await tester.pumpWidget(
            _bar(
              style: OneUiNavigationBarStyle.legacy,
              size: window,
              availableWidth: width,
              showLabels: labels,
            ),
          );
          final bar = tester.getRect(find.byType(OneUiNavigationBar));
          expect(bar.size, Size(width, labels ? 60 : 56));
          final menu = tester
              .getRect(_slots.first)
              .expandToInclude(tester.getRect(_slots.last));
          expect(menu.center.dx, closeTo(bar.center.dx, .001));
          expect(menu.width * 3, closeTo(menuPixels, .001));
        }
      }
    },
  );

  testWidgets('Galaxy main tabs use separate two-item content widths', (
    tester,
  ) async {
    for (final (count, labels, width, slot) in const [
      (2, true, 204.0, 86.0),
      (2, false, 156.0, 62.0),
      (3, true, 232.0, 64.0),
      (3, false, 184.0, 48.0),
    ]) {
      await tester.pumpWidget(
        _bar(
          style: OneUiNavigationBarStyle.appTabs,
          count: count,
          showLabels: labels,
        ),
      );
      expect(tester.getSize(_glass), Size(width, 56));
      expect(tester.getSize(_slots.first), Size(slot, 48));
      expect(tester.getSize(_marker), Size(slot + 16, 48));
      expect(tester.getCenter(_marker), tester.getCenter(_slots.first));
    }
  });

  testWidgets('regular floating width includes two separate padding pairs', (
    tester,
  ) async {
    for (final (count, labels, width, slot) in const [
      (2, true, 204.0, 94.0),
      (3, true, 232.0, 72.0),
      (4, true, 304.0, 72.0),
      (5, true, 360.0, 68.0),
      (2, false, 156.0, 70.0),
      (3, false, 184.0, 56.0),
      (4, false, 240.0, 56.0),
      (5, false, 296.0, 56.0),
    ]) {
      await tester.pumpWidget(_bar(count: count, showLabels: labels));
      expect(tester.getSize(_glass), Size(width, 56));
      expect(tester.getSize(_slots.first), Size(slot, 48));
      expect(tester.getSize(_marker), Size(slot + 16, 48));
      expect(tester.getCenter(_marker), tester.getCenter(_slots.first));
      expect(find.text('Tab 0'), labels ? findsOneWidget : findsNothing);
    }
  });

  testWidgets(
    'both short-window thresholds apply and labels retain semantics',
    (tester) async {
      for (final size in const [Size(401, 442), Size(400, 443)]) {
        await tester.pumpWidget(_bar(size: size));
        expect(find.text('Tab 0'), findsOneWidget);
      }
      const small = Size(400, 442);
      await tester.pumpWidget(_bar(size: small));
      expect(find.text('Tab 0'), findsNothing);
      expect(tester.getSize(_glass), const Size(152, 56));
      expect(tester.getSize(_slots.first), const Size.square(48));
      expect(tester.getRect(_marker), tester.getRect(_slots.first));
      expect(
        tester.getSemantics(_slots.first),
        isSemantics(
          label: 'Tab 0',
          isSelected: true,
          isButton: true,
          hasTapAction: true,
        ),
      );
      await tester.pumpWidget(_bar(size: small, showLabels: true));
      expect(find.text('Tab 0'), findsOneWidget);
      expect(tester.getSize(_glass), const Size(232, 56));
      await tester.pumpWidget(_bar(size: small, count: 2, showLabels: false));
      expect(tester.getSize(_glass), const Size(104, 56));
      await tester.pumpWidget(_bar());
      expect(find.text('Tab 0'), findsOneWidget);
    },
  );

  for (final direction in TextDirection.values) {
    testWidgets(
      'fractional slots keep adjacent taps outside the selection in $direction',
      (tester) async {
        final taps = <int>[];
        for (var index = 0; index < 5; index++) {
          await tester.pumpWidget(
            _bar(
              count: 5,
              dock: true,
              index: index,
              size: const Size(353, 770),
              density: 2.625,
              direction: direction,
              onSelected: taps.add,
            ),
          );
          final marker = tester.getRect(_marker);
          final slot = tester.getRect(_slots.at(index));
          expect(marker.left, closeTo(slot.left - 8, 1e-6));
          expect(marker.right, closeTo(slot.right + 8, 1e-6));
          if (index < 4) {
            final adjacent = direction == TextDirection.ltr
                ? slot.centerRight + const Offset(2, 0)
                : slot.centerLeft - const Offset(2, 0);
            expect(marker.contains(adjacent), isTrue);
            await tester.tapAt(adjacent);
          }
        }
        expect(taps, [1, 2, 3, 4]);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('large labels fit the line while direction changes mid-slide', (
    t,
  ) async {
    for (final style in OneUiNavigationBarStyle.values) {
      await t.pumpWidget(_bar(style: style, reduced: false, scale: .9));
      final label = find.text('Tab 0');
      final initial = t.renderObject<RenderParagraph>(label);
      expect(initial.textScaler.scale(10), closeTo(9, .001));
      await t.pumpWidget(_bar(style: style, index: 2, reduced: false));
      await t.pump(const Duration(milliseconds: 50));
      await t.pumpWidget(
        _bar(
          style: style,
          index: 2,
          scale: 2.5,
          reduced: false,
          direction: TextDirection.rtl,
          badge: const OneUiBadge(count: 7),
        ),
      );
      final p = t.renderObject<RenderParagraph>(label);
      expect(p.textScaler.scale(10), 13);
      final lines = p.getBoxesForSelection(
        const TextSelection(baseOffset: 0, extentOffset: 1),
        boxHeightStyle: ui.BoxHeightStyle.max,
      );
      expect(lines, isNotEmpty);
      // A line box can extend a fraction of a logical pixel beyond its
      // paragraph's rounded baseline. The visible bound is the tab itself.
      final slot = t.getRect(_slots.first);
      expect(
        p.getMaxIntrinsicHeight(p.size.width),
        lessThanOrEqualTo(p.size.height + .01),
      );
      for (final line in lines) {
        final bounds = MatrixUtils.transformRect(
          p.getTransformTo(null),
          line.toRect(),
        );
        expect(bounds.top, greaterThanOrEqualTo(slot.top));
        expect(bounds.bottom, lessThanOrEqualTo(slot.bottom));
      }
      final badge = t.renderObject<RenderParagraph>(find.text('7'));
      expect(badge.textScaler.scale(11), closeTo(13.2, .001));
      expect(
        t.getSemantics(_slots.last),
        isSemantics(label: 'Tab 2', isSelected: true, hasTapAction: true),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }
  });

  testWidgets(
    'navigation counts preserve the number and the target in both directions',
    (t) async {
      final taps = <int>[];
      for (final direction in TextDirection.values) {
        for (final n in [999, 1240]) {
          await t.pumpWidget(
            _bar(
              direction: direction,
              scale: 2.8,
              badge: OneUiBadge.navigation(count: n),
              onSelected: taps.add,
            ),
          );
          final displayed = n > 999 ? '999+' : '999';
          final text = t.widget<Text>(find.text(displayed));
          expect(text.textDirection, TextDirection.ltr);
          expect(text.style!.fontSize, 9);
          expect(text.style!.color, OneUiColors.badgeText);
          final paragraph = t.renderObject<RenderParagraph>(
            find.text(displayed),
          );
          expect(paragraph.textScaler.scale(9), closeTo(10.8, .001));
          final badge = t.getRect(find.byType(OneUiBadge));
          final slot = t.getRect(_slots.at(1));
          expect(badge.intersect(slot), badge);
          expect(badge.height, 17);
          expect(t.getSemantics(_slots.at(1)).label.split('\n'), [
            'Tab 1',
            '$n',
          ]);
          await t.tapAt(badge.center);
          await t.pump();
        }
      }
      expect(taps, [1, 1, 1, 1]);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'navigation counts stay in compressed slots and mirror around the icon',
    (t) async {
      final taps = <int>[];
      for (final direction in TextDirection.values) {
        for (final width in [360.0, 243.0, 360.0]) {
          await t.pumpWidget(
            _bar(
              count: 5,
              badge: OneUiBadge.navigation(count: width == 360 ? 7 : 1451),
              direction: direction,
              scale: 2.4,
              size: Size(width, 720),
              dock: width < 300,
              onSelected: taps.add,
            ),
          );
          final slot = t.getRect(_slots.at(1));
          final box = t.renderObject<RenderBox>(find.byType(OneUiBadge));
          final badge = MatrixUtils.transformRect(
            box.getTransformTo(null),
            Offset.zero & box.size,
          );
          expect(badge.left, greaterThanOrEqualTo(slot.left - .001));
          expect(badge.right, lessThanOrEqualTo(slot.right + .001));
          expect(badge.top - slot.top, closeTo(3, .001));
          if (width == 360) {
            final head = direction == TextDirection.ltr
                ? badge.left - slot.center.dx
                : slot.center.dx - badge.right;
            expect(head, closeTo(10, .001));
            expect(
              t.widget<Text>(find.text('7')).style!.fontFamily,
              OneUiTypography.defaultFontFamily,
            );
          } else {
            expect(t.getSemantics(_slots.at(1)).label, 'Tab 1\n1451');
          }
          await t.tapAt(badge.center);
          await t.pump();
          expect(t.takeException(), isNull);
        }
      }
      expect(taps, List.filled(6, 1));
    },
  );

  testWidgets(
    'badge contrast, caller overrides and default limits are independent',
    (t) async {
      await t.pumpWidget(
        _bar(
          badge: const OneUiBadge.navigation(count: 100),
          highContrast: true,
        ),
      );
      expect(t.widget<Text>(find.text('100')).style!.color, OneUiColors.black);
      await t.pumpWidget(
        _bar(
          badge: const OneUiBadge.navigation(
            count: 100,
            maxCount: 9,
            backgroundColor: OneUiColors.black,
            semanticLabel: 'Unread',
          ),
          highContrast: true,
        ),
      );
      expect(t.widget<Text>(find.text('9+')).style!.color, OneUiColors.white);
      expect(t.getSemantics(_slots.at(1)).label, 'Tab 1\nUnread');
      await t.pumpWidget(
        _bar(badge: const OneUiBadge.navigation(isVisible: false, count: 100)),
      );
      expect(t.getSemantics(_slots.at(1)).label, 'Tab 1');
      await t.pumpWidget(_bar(badge: const OneUiBadge(count: 100)));
      expect(t.widget<Text>(find.text('99+')).style!.fontSize, 11);
      expect(
        t.widget<OneUiBadge>(find.byType(OneUiBadge)).backgroundColor,
        const Color(0xFFF55429),
      );
    },
  );

  testWidgets('retargets an active slide as the window and item count shrink', (
    tester,
  ) async {
    await tester.pumpWidget(_bar(count: 5, reduced: false));
    await tester.pumpWidget(_bar(count: 5, index: 4, reduced: false));
    await tester.pump(const Duration(milliseconds: 130));
    expect(
      tester.getCenter(_marker).dx,
      greaterThan(tester.getCenter(_slots.at(2)).dx),
    );
    await tester.pumpWidget(
      _bar(
        count: 2,
        size: const Size(230, 400),
        direction: TextDirection.rtl,
        reduced: false,
      ),
    );
    expect(tester.getRect(_glass).contains(tester.getCenter(_marker)), isTrue);
    await tester.pumpAndSettle();
    expect(tester.getRect(_marker), tester.getRect(_slots.first));
    expect(tester.takeException(), isNull);
  });

  testWidgets('high contrast removes blur on both the pill and its dock', (
    tester,
  ) async {
    await tester.pumpWidget(_bar(dock: true));
    expect(find.byType(BackdropFilter), findsNWidgets(2));
    await tester.pumpWidget(_bar(dock: true, highContrast: true));
    expect(find.byType(BackdropFilter), findsNothing);
    for (final surface in tester.widgetList<OneUiBlurSurface>(_glass)) {
      expect(surface.fallbackColor?.a, 1);
    }
  });
}
