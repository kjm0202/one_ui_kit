import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _host(
  Widget child, {
  TextDirection direction = TextDirection.ltr,
  bool dark = false,
}) => OneUiApp(
  themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
  home: MediaQuery(
    data: const MediaQueryData(
      size: Size(360, 780),
      devicePixelRatio: 3,
      alwaysUse24HourFormat: true,
    ),
    child: Directionality(
      textDirection: direction,
      child: Center(child: SizedBox(width: 340, child: child)),
    ),
  ),
);

void main() {
  testWidgets(
    'PreferenceImageView max size does not shrink a separate leading action',
    (tester) async {
      await tester.pumpWidget(
        _host(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const OneUiListTile.settings(
                title: 'Icon',
                leading: OneUiIcon(OneUiIcons.add, size: 52),
              ),
              OneUiListTile.settings(
                title: 'Action',
                leading: OneUiIconButton(
                  icon: OneUiIcons.add,
                  size: 48,
                  onPressed: () {},
                ),
              ),
            ],
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(OneUiIcon).first),
        const Size.square(34),
      );
      expect(
        tester.getSize(find.byType(OneUiIconButton)),
        const Size.square(48),
      );
    },
  );
  for (final direction in TextDirection.values) {
    testWidgets(
      'Settings icon frame uses w251dp and centers its child, $direction',
      (tester) async {
        for (final (width, size, iconStart, titleStart) in [
          (250.0, 24.0, 17.5, 56.0),
          (251.0, 24.0, 20.0, 62.0),
          (360.0, 28.0, 18.0, 62.0),
          (360.0, 34.0, 18.0, 68.0),
        ]) {
          const key = ValueKey('icon');
          await tester.pumpWidget(
            _host(
              MediaQuery(
                data: MediaQueryData(size: Size(width, 780)),
                child: Center(
                  child: SizedBox(
                    width: width,
                    child: OneUiListTile.settings(
                      title: 'A',
                      leading: SizedBox.square(key: key, dimension: size),
                    ),
                  ),
                ),
              ),
              direction: direction,
            ),
          );
          final tile = tester.getRect(find.byType(OneUiListTile));
          double start(Finder finder) {
            final rect = tester.getRect(finder);
            return direction == TextDirection.rtl
                ? tile.right - rect.right
                : rect.left - tile.left;
          }

          expect(start(find.byKey(key)), iconStart);
          expect(start(find.text('A')), titleStart);
        }
      },
    );
  }

  for (final dark in [false, true]) {
    testWidgets(
      'Notes grid preview and two centered caption slots, dark=$dark',
      (tester) async {
        await tester.pumpWidget(
          _host(
            const Center(
              child: OneUiNoteCard(
                title: 'Note',
                date: 'Date',
                squarePreview: true,
              ),
            ),
            dark: dark,
          ),
        );
        final cover = find.descendant(
          of: find.byType(OneUiClipSquircle),
          matching: find.byType(ColoredBox),
        );
        expect(
          tester.widget<ColoredBox>(cover).color,
          Color(dark ? 0xff171717 : 0xfffcfcfc),
        );
        final rect = tester.getRect(cover);
        expect(rect.size, const Size.square(165));
        expect(tester.getCenter(find.text('Note')).dy - rect.bottom, 18);
        expect(tester.getCenter(find.text('Date')).dy - rect.bottom, 39);
      },
    );
  }

  test('S25 expanded and compact Clock alarm toolbar bounds', () {
    // alarm_app_bar [0,0][1080,863], toolbar [0,671][1080,863].
    final metrics = OneUiAppBarMetrics.fromWindow(
      height: 780,
      devicePixelRatio: 3,
      viewPadding: const EdgeInsets.only(top: 103 / 3),
    );
    expect(
      (metrics.expandedHeight + metrics.topPadding) * 3 + 103,
      closeTo(863, .001),
    );
    expect(metrics.collapseExtent * 3 + 103, closeTo(671, .001));
    expect(metrics.toolbarHeight * 3, 180);
  });

  testWidgets(
    'S25 Clock four icon floating tab bounds from the expanded alarm screen',
    (tester) async {
      await tester.pumpWidget(
        _host(
          OneUiNavigationBar(
            style: OneUiNavigationBarStyle.appTabs,
            showLabels: false,
            selectedIndex: 0,
            onDestinationSelected: (_) {},
            destinations: [
              for (var i = 0; i < 4; i++)
                OneUiNavigationDestination(
                  icon: OneUiIcons.lightMode,
                  label: 'tab $i',
                ),
            ],
          ),
        ),
      );
      final bar = tester.getRect(find.byType(OneUiBlurSurface));
      expect(bar.size * 3, const Size(720, 168));
      for (var i = 0; i < 4; i++) {
        final icon = tester.getRect(find.byType(OneUiIcon).at(i));
        expect(icon.size * 3, const Size.square(72));
        expect((icon.left - bar.left) * 3, closeTo(72 + i * 168, .001));
        expect((icon.top - bar.top) * 3, closeTo(47, .001));
      }
    },
  );

  for (final direction in TextDirection.values) {
    testWidgets('Clock stacked converter layout, $direction', (tester) async {
      for (final local in [true, false]) {
        await tester.pumpWidget(
          _host(
            OneUiWorldClockCard.converter(
              city: 'A',
              time: DateTime.utc(2026, 1, 1, 12),
              isLocal: local,
            ),
            direction: direction,
          ),
        );
        final surface = tester.getRect(find.byType(OneUiBlurSurface));
        final icon = tester.getRect(find.byType(OneUiIcon));
        final title = tester.getRect(find.text('A'));
        final digits = tester.getRect(find.byType(OneUiClockReadout));
        final rtl = direction == TextDirection.rtl;
        expect(icon.size, const Size.square(20));
        expect(rtl ? icon.left - surface.left : surface.right - icon.right, 22);
        expect(rtl ? title.left - icon.right : icon.left - title.right, 3);
        expect(title.top - surface.top, 16);
        expect(digits.top, title.bottom);
        expect(surface.bottom - digits.bottom, closeTo(16, .001));
      }
    });
    testWidgets('Clock weather icon in the regular city list, $direction', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          OneUiWorldClockCard(
            city: 'A',
            time: DateTime.utc(2026, 1, 1, 12),
            weatherIcon: OneUiIcons.lightMode,
          ),
          direction: direction,
        ),
      );
      final surface = tester.getRect(find.byType(OneUiBlurSurface));
      final weather = tester.getRect(find.byType(OneUiIcon));
      expect(weather.size, const Size.square(25));
      expect(
        direction == TextDirection.rtl
            ? weather.left - surface.left
            : surface.right - weather.right,
        16,
      );
    });
  }

  for (final dark in [true, false]) {
    testWidgets(
      'Clock normal list swaps the drawable immediately, dark=$dark',
      (tester) async {
        for (final hour in [5, 6, 17, 18]) {
          await tester.pumpWidget(
            _host(
              OneUiWorldClockCard(
                city: 'A',
                time: DateTime.utc(2026, 1, 1, hour),
              ),
              dark: dark,
            ),
          );
          await tester.pump();
          final card = tester.widget<OneUiBlurSurface>(
            find.byType(OneUiBlurSurface),
          );
          final day = hour == 6 || hour == 17;
          expect(
            card.color,
            Color(day ? (dark ? 0x4dcbcbcb : 0xb3fcfcff) : 0x660b0b3d),
          );
          expect(
            card.borderSide!.color,
            Color(day && !dark ? 0xccffffff : 0x26ffffff),
          );
          expect(card.borderSide!.width, 1);
        }
      },
    );
  }
}
