import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _travel = 568 / 3;
const _dotKey = ValueKey('new items');
const _indicator = ValueKey('one-ui-top-nav-indicator');
const _strip = ValueKey('category strip');

Future<OneUiHeaderScrollController> _launch(
  WidgetTester t, {
  bool blur = true,
  bool dark = true,
  bool reduced = false,
  bool rtl = false,
}) async {
  t.view.devicePixelRatio = 3;
  t.view.physicalSize = const Size(1080, 2340);
  t.view.padding = const FakeViewPadding(top: 103, bottom: 42);
  addTearDown(t.view.resetDevicePixelRatio);
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetPadding);
  final scroll = OneUiHeaderScrollController();
  addTearDown(scroll.dispose);
  var selected = 0;
  await t.pumpWidget(
    OneUiApp(
      themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
      theme: OneUiThemeData.light(blurEnabled: blur),
      darkTheme: OneUiThemeData.dark(blurEnabled: blur),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: OneUiScaffold(
              useSafeArea: false,
              body: OneUiCollapsingList(
                title: 'Messages',
                controller: scroll,
                toolbarContent: RepaintBoundary(
                  key: _strip,
                  child: StatefulBuilder(
                    builder: (context, refresh) => OneUiTopNavBar(
                      design: OneUiTopNavDesign.category,
                      tabs: const ['A', 'B', 'Announcements', 'Family'],
                      selectedIndex: selected,
                      onSelected: (i) => refresh(() => selected = i),
                      badges: [
                        null,
                        if (selected == 0)
                          const OneUiBadge(key: _dotKey, semanticLabel: 'New')
                        else
                          null,
                        null,
                        null,
                      ],
                    ),
                  ),
                ),
                actions: const [
                  OneUiIcon(OneUiIcons.filter),
                  OneUiIcon(OneUiIcons.search),
                  OneUiIcon(OneUiIcons.moreVert),
                ],
                children: const [SizedBox(height: 1800)],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return scroll;
}

void main() {
  final surfaces = find.byType(OneUiBlurSurface);
  final filters = find.byType(BackdropFilter);

  for (final rtl in [false, true]) {
    testWidgets('the fade follows hidden categories, rtl=$rtl', (t) async {
      final scroll = await _launch(t, rtl: rtl);
      final strip = find.byKey(_strip);
      final boundary = t.renderObject<RenderRepaintBoundary>(strip);
      Future<void> sample({required bool atStart, required int red}) async {
        final data = await t.runAsync(() async {
          final image = await boundary.toImage();
          final bytes = await image.toByteData(
            format: ui.ImageByteFormat.rawStraightRgba,
          );
          image.dispose();
          return bytes!;
        });
        final width = boundary.size.width.round();
        // Sample the 4 dp top inset so text or a partially visible tab
        // cannot affect the measured alpha.
        int channel(int x, int c) => data!.getUint8((width + x) * 4 + c);
        final left = rtl == atStart;
        final near = left ? 23 : width - 24;
        final clear = width - 1 - near;
        expect(channel(near, 3), inInclusiveRange(127, 133));
        expect(channel(near, 0), closeTo(red, 2));
        expect(channel(clear, 3), 0);
      }

      await sample(atStart: true, red: 1);
      scroll.jumpTo(_travel + 1);
      await t.pumpAndSettle();
      await sample(atStart: true, red: 58);
      await t.drag(strip, Offset(rtl ? 460 : -460, 0));
      await t.pumpAndSettle();
      await sample(atStart: false, red: 58);
      await t.tap(find.text('Family'));
      await t.pumpAndSettle();
      expect(
        t.getCenter(find.byKey(_indicator)),
        t.getCenter(find.text('Family')),
      );
      await sample(atStart: false, red: 58);
    });

    testWidgets('two pinned category pills match the S25 at 3x, rtl=$rtl', (
      t,
    ) async {
      final scroll = await _launch(t, rtl: rtl);
      final marker = find.byKey(_indicator);
      final start = t.getRect(marker);
      expect(start.height, 40);
      expect(start.width, 56);
      expect(start.center.dy, closeTo(767 / 3, .001));
      void expectHidden() {
        expect(filters, findsNWidgets(2));
        for (final surface in t.widgetList<OneUiBlurSurface>(surfaces)) {
          expect(surface.color!.a, 0);
          expect(
            (surface.child as ColoredBox).color,
            OneUiTheme.of(t.element(surfaces.first)).colorScheme.background,
          );
        }
      }

      expectHidden();
      final shared = t
          .widget<OneUiBlurSurface>(surfaces.first)
          .backdropGroupKey;
      scroll.jumpTo(_travel);
      await t.pumpAndSettle();
      expectHidden();
      scroll.jumpTo(_travel + 1);
      await t.pumpAndSettle();
      expect(surfaces, findsNWidgets(2));
      expect(filters, findsNWidgets(2));
      final ordered = t.widgetList<OneUiBlurSurface>(surfaces).toList();
      expect(ordered.first.backdropGroupKey, isNotNull);
      expect(ordered.first.backdropGroupKey, same(shared));
      expect(
        ordered.first.backdropGroupKey,
        same(ordered.last.backdropGroupKey),
      );
      for (var i = 0; i < 2; i++) {
        final bounds = t.getRect(surfaces.at(i));
        final x = i == 0 ? 30 : 666;
        final w = i == 0 ? 624 : 384;
        expect(bounds.left * 3, closeTo(rtl ? 1080 - x - w : x, .001));
        expect(bounds.top * 3, closeTo(127, .001));
        expect(bounds.width * 3, closeTo(w, .001));
        expect(bounds.height * 3, closeTo(144, .001));
        expect(
          ordered[i].color,
          Color.alphaBlend(const Color(0x1AFFFFFF), const Color(0xBF0C0C0E)),
        );
        expect(ordered[i].sigma, OneUiBlur.sigma);
      }
      expect(t.getCenter(marker).dy, closeTo(199 / 3, .001));
      expect(t.getCenter(marker).dx, start.center.dx);
      final before = t.getCenter(find.text('B'));
      final dot = find.byKey(_dotKey);
      // The decoration must leave the whole underlying tab interactive.
      await t.tapAt(t.getCenter(dot));
      await t.pumpAndSettle();
      expect(dot, findsNothing);
      expect(t.getCenter(marker), before);
      expect(t.getCenter(find.text('B')), before);
      scroll.jumpTo(0);
      await t.pumpAndSettle();
      expectHidden();
      expect(t.getCenter(marker), t.getCenter(find.text('B')));
      expect(t.getCenter(marker).dy, start.center.dy);
    });
  }

  for (final dark in [false, true]) {
    testWidgets(
      'reduced motion uses the solid fallback immediately, dark=$dark',
      (t) async {
        final scroll = await _launch(t, blur: false, dark: dark, reduced: true);
        scroll.jumpTo(_travel + 1);
        await t.pump();
        expect(filters, findsNothing);
        expect(surfaces, findsNWidgets(2));
        for (final surface in t.widgetList<OneUiBlurSurface>(surfaces)) {
          expect(surface.color, Color(dark ? 0xFF3A3A3D : 0xFFFCFCFF));
        }
        scroll.jumpTo(_travel - 2);
        await t.pump();
        expect(surfaces, findsNothing);
      },
    );
  }

  testWidgets(
    'reversing the floating transition keeps the selected tab mounted',
    (t) async {
      final scroll = await _launch(t, dark: false);
      final tab = find.text('B');
      await t.tap(tab);
      await t.pumpAndSettle();
      final element = t.element(tab);
      scroll.jumpTo(_travel + 20);
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(
        t.widget<OneUiBlurSurface>(surfaces.first).color!.a,
        closeTo(.375, .01),
      );
      scroll.jumpTo(_travel);
      await t.pump();
      await t.pumpAndSettle();
      expect(t.element(tab), same(element));
      expect(t.widget<OneUiBlurSurface>(surfaces.first).color!.a, 0);
      expect(t.getCenter(find.byKey(_indicator)), t.getCenter(tab));
    },
  );
}
