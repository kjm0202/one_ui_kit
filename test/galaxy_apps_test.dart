import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void main() {
  const tabs = [
    OneUiNavigationDestination(icon: OneUiIcons.dialpad, label: '키패드'),
    OneUiNavigationDestination(icon: OneUiIcons.callLog, label: '최근기록'),
    OneUiNavigationDestination(icon: OneUiIcons.person, label: '연락처'),
  ];
  for (final direction in TextDirection.values) {
    testWidgets(
      'Phone overflow follows the safe toolbar corner in $direction',
      (tester) async {
        tester.view.devicePixelRatio = 3;
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.padding = const FakeViewPadding(top: 103);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetPadding);
        late BuildContext host;
        await tester.pumpWidget(
          OneUiApp(
            builder: (_, child) =>
                Directionality(textDirection: direction, child: child!),
            home: SafeArea(
              child: Builder(
                builder: (context) {
                  host = context;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );
        final result = showOneUiDropdownMenu<int>(
          context: host,
          compact: true,
          minWidth: 677 / 3,
          items: const [
            OneUiMenuItem(value: 0, label: 'A'),
            OneUiMenuItem(value: 1, label: 'B'),
            OneUiMenuItem(value: 2, label: 'C'),
          ],
        );
        await tester.pumpAndSettle();
        final rows = find.descendant(
          of: find.byType(OneUiDropdownMenu<int>),
          matching: find.byType(OneUiTappable),
        );
        for (var i = 0; i < 3; i++) {
          final rect = tester.getRect(rows.at(i));
          final left = direction == TextDirection.ltr ? 373 : 30;
          expect(rect.left * 3, closeTo(left, .01));
          expect(rect.top * 3, closeTo(133 + i * 136, .01));
          expect(rect.width * 3, closeTo(677, .01));
          expect(rect.height * 3, closeTo(136, .01));
        }
        tester.view.physicalSize = const Size(2340, 1080);
        tester.view.padding = const FakeViewPadding(left: 111, right: 45);
        await tester.pumpAndSettle();
        final rect = tester.getRect(rows.first);
        expect(rect.top, 10);
        if (direction == TextDirection.rtl) {
          expect(rect.left, 47);
        } else {
          expect(rect.right, 755);
        }
        await tester.tap(find.text('B'));
        await tester.pumpAndSettle();
        expect(await result, 1);
      },
    );
  }

  testWidgets('Phone tabs match the track, hit targets and gaps in RTL', (
    tester,
  ) async {
    int? tapped;
    await tester.pumpWidget(
      OneUiApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Center(
            child: OneUiNavigationBar(
              style: OneUiNavigationBarStyle.appTabs,
              destinations: tabs,
              selectedIndex: 1,
              onDestinationSelected: (i) => tapped = i,
            ),
          ),
        ),
      ),
    );
    final track = find.byType(OneUiBlurSurface);
    expect(tester.getSize(track), const Size(232, 56));
    final hit = find.descendant(
      of: track,
      matching: find.byType(OneUiTappable),
    );
    expect(tester.getSize(hit.first), const Size(64, 48));
    expect(tester.getCenter(hit.first).dx - tester.getCenter(hit.at(1)).dx, 72);
    await tester.tap(hit.last);
    expect(tapped, 2);
  });

  testWidgets('My Files search fits narrow parents and expands to edit', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      OneUiApp(
        home: Center(
          child: SizedBox(
            width: 200,
            child: OneUiCollapsedSearch(compact: true, controller: controller),
          ),
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(OneUiCollapsedSearch)),
      const Size(200, 52),
    );
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'file');
    expect(controller.text, 'file');
  });

  testWidgets('A pulsing app tab stays centered when the bar resizes', (
    tester,
  ) async {
    Widget bar(int index, double width, {bool reduced = false}) => OneUiApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: Center(
            child: SizedBox(
              width: width,
              child: OneUiNavigationBar(
                style: OneUiNavigationBarStyle.appTabs,
                destinations: tabs,
                selectedIndex: index,
                onDestinationSelected: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    final indicator = find.byKey(const ValueKey('one-ui-navigation-indicator'));
    final targets = find.byType(OneUiTappable);
    double alpha() {
      final fill = find.descendant(
        of: indicator,
        matching: find.byType(DecoratedBox),
      );
      return (tester.widget<DecoratedBox>(fill).decoration as BoxDecoration)
          .color!
          .a;
    }

    await tester.pumpWidget(bar(0, 320));
    final base = alpha();
    await tester.pumpWidget(bar(2, 320));
    expect(tester.getCenter(indicator), tester.getCenter(targets.last));
    await tester.pump(const Duration(milliseconds: 100));
    final peak = alpha();
    expect(peak - base, closeTo(.098, .01));
    await tester.pumpWidget(bar(2, 198));
    expect(tester.getCenter(indicator), tester.getCenter(targets.last));
    expect(alpha(), closeTo(peak, .001));
    await tester.pumpWidget(bar(0, 198));
    expect(tester.getCenter(indicator), tester.getCenter(targets.first));
    expect(alpha(), closeTo(base, .001));
    await tester.pump(const Duration(milliseconds: 100));
    expect(alpha() - base, closeTo(.098, .002));
    await tester.pump(const Duration(milliseconds: 250));
    expect(alpha() - base, inExclusiveRange(0.0, .098));
    await tester.pump(const Duration(milliseconds: 250));
    expect(alpha(), closeTo(base, .001));

    await tester.pumpWidget(bar(1, 198));
    await tester.pump(const Duration(milliseconds: 100));
    expect(alpha() - base, closeTo(.098, .002));
    await tester.pumpWidget(bar(1, 198, reduced: true));
    expect(alpha(), closeTo(base, .001));
    expect(tester.getCenter(indicator), tester.getCenter(targets.at(1)));
  });

  testWidgets('Clock tabs preserve a transparent page backdrop', (
    tester,
  ) async {
    final theme = OneUiThemeData.light();
    await tester.pumpWidget(
      OneUiApp(
        theme: theme.copyWith(
          colorScheme: theme.colorScheme.copyWith(
            background: const Color(0x00000000),
          ),
        ),
        home: Center(
          child: OneUiNavigationBar(
            style: OneUiNavigationBarStyle.appTabs,
            destinations: tabs,
            selectedIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      ),
    );
    final background = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(OneUiNavigationBar),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final gradient = (background.decoration as BoxDecoration).gradient!;
    expect(gradient.colors.every((color) => color.a == 0), isTrue);
  });

  testWidgets('Filter returns the pending choice only on confirmation', (
    tester,
  ) async {
    int? result;
    await tester.pumpWidget(
      OneUiApp(
        home: Builder(
          builder: (context) => Center(
            child: OneUiButton(
              label: '열기',
              onPressed: () async {
                result = await showOneUiSelectionDialog<int>(
                  context: context,
                  selectedValue: 1,
                  options: const [
                    OneUiSelectionOption(value: 1, label: 'SIM 1'),
                    OneUiSelectionOption(value: 2, label: 'SIM 2'),
                  ],
                  cancelLabel: '취소',
                  confirmLabel: '확인',
                );
              },
            ),
          ),
        ),
      ),
    );
    for (final cancel in [true, false]) {
      await tester.tap(find.text('열기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SIM 2'));
      await tester.pumpAndSettle();
      expect(find.text('SIM 2'), findsOneWidget);
      expect(result, isNull);
      await tester.tap(find.text(cancel ? '취소' : '확인'));
      await tester.pumpAndSettle();
      expect(result, cancel ? isNull : equals(2));
    }
  });

  testWidgets('Messages aligns one and two-line previews and avatars at 3x', (
    tester,
  ) async {
    final avatars = [GlobalKey(), GlobalKey()];
    await tester.pumpWidget(
      OneUiApp(
        home: Center(
          child: SizedBox(
            width: 340,
            child: OneUiCardGroup(
              dividerIndent: 66,
              dividerEndIndent: 18,
              dividerThickness: 1,
              children: [
                for (var i = 0; i < 2; i++)
                  OneUiConversationTile(
                    avatar: SizedBox(key: avatars[i]),
                    title: 'Contact',
                    preview: i == 0 ? 'Line 1\nLine 2' : 'Line 1',
                    timestamp: '9:30',
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    final rows = find.byType(OneUiConversationTile);
    final bounds = tester.getRect(rows.first);
    expect(bounds.height * 3, closeTo(243, .01));
    expect(tester.getRect(rows.last).height * 3, closeTo(191, .01));
    expect(
      (tester.getTopLeft(rows.last).dy - bounds.top) * 3,
      closeTo(246, .01),
    );
    expect(
      tester.getTopLeft(find.byKey(avatars.first)) - bounds.topLeft,
      const Offset(18, 23),
    );
    final preview = tester.getRect(find.text('Line 1\nLine 2'));
    expect(preview.left - bounds.left, 66);
    // The preview begins below the 66 px name box with 3 px of font padding.
    expect((preview.top - bounds.top) * 3, closeTo(105, .01));
    expect(preview.height * 3, closeTo(102, .01));
    expect(preview.width, 256);
    final last = tester.getRect(rows.last);
    expect(
      (tester.getTopLeft(find.text('Contact').last).dy - last.top) * 3,
      closeTo(36, .01),
    );
    expect(
      (tester.getTopLeft(find.byKey(avatars.last)).dy - last.top) * 3,
      closeTo(43, .01),
    );
  });

  for (final unread in [false, true]) {
    testWidgets('Messages text sizes and scaling when unread is $unread', (
      tester,
    ) async {
      for (final scale in [1.0, 1.5, 2.0]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          OneUiApp(
            home: Center(
              child: SizedBox(
                width: 340,
                child: OneUiConversationTile(
                  title: '디자인 팀',
                  preview: '같이 걸을까요?',
                  timestamp: '어제',
                  avatar: const SizedBox.shrink(),
                  unread: unread,
                ),
              ),
            ),
          ),
        );
        for (final (label, size, weight) in [
          ('디자인 팀', 16.0, FontWeight.w600),
          ('같이 걸을까요?', 13.0, FontWeight.w400),
          ('어제', 13.0, FontWeight.w400),
        ]) {
          final text = tester.widget<RichText>(
            find.descendant(
              of: find.text(label),
              matching: find.byType(RichText),
            ),
          );
          expect(text.text.style?.fontSize, size);
          expect(text.text.style?.fontWeight, weight);
          expect(text.textScaler.scale(size), size * scale);
        }
        final title = tester.getRect(find.text('디자인 팀'));
        final time = tester.getRect(find.text('어제'));
        if (scale >= 1.5) {
          expect(time.top, title.bottom);
        } else {
          expect(time.center.dy, title.center.dy);
        }
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets(
    'Messages selects stock roles without overriding custom or high-contrast ink',
    (t) async {
      for (final dark in [false, true]) {
        final stock = dark ? OneUiThemeData.dark() : OneUiThemeData.light();
        final main = Color(dark ? 0xFFFAFAFF : 0xFF010102);
        final sub = Color(dark ? 0xFF99999E : 0xFF8C8C91);
        final custom = stock.colorScheme.copyWith(
          onSurface: dark ? OneUiColors.white : OneUiColors.black,
          onSurfaceVariant: const Color(0xff128568),
        );
        for (final (theme, hc, unread, title, detail) in [
          (stock, false, false, main, sub),
          (stock, false, true, main, sub),
          (
            stock,
            true,
            false,
            stock.colorScheme.onSurface,
            stock.colorScheme.onSurfaceVariant,
          ),
          (
            stock.copyWith(colorScheme: custom),
            false,
            false,
            custom.onSurface,
            custom.onSurfaceVariant,
          ),
        ]) {
          await t.pumpWidget(
            OneUiApp(
              home: OneUiTheme(
                data: theme,
                child: MediaQuery(
                  data: MediaQueryData(highContrast: hc),
                  child: Center(
                    child: OneUiConversationTile(
                      title: 'Room',
                      timestamp: '12:45',
                      preview: 'Message',
                      avatar: const SizedBox.shrink(),
                      unread: unread,
                    ),
                  ),
                ),
              ),
            ),
          );
          for (final (label, ink) in [
            ('Room', title),
            ('Message', unread ? title : detail),
            ('12:45', detail),
          ]) {
            final rich = t.widget<RichText>(
              find.descendant(
                of: find.text(label),
                matching: find.byType(RichText),
              ),
            );
            expect(
              rich.text.style!.color,
              ink,
              reason: '$label dark=$dark contrast=$hc unread=$unread',
            );
          }
        }
      }
    },
  );

  testWidgets(
    'a pure black or white override survives in Settings, Messages and Clock',
    (t) async {
      for (final dark in [false, true]) {
        final stock = dark ? OneUiThemeData.dark() : OneUiThemeData.light();
        final override = dark ? OneUiColors.white : OneUiColors.black;
        final palette = stock.colorScheme.copyWith(onSurface: override);
        for (final rebuildText in [false, true]) {
          await t.pumpWidget(
            OneUiApp(
              home: OneUiTheme(
                data: stock.copyWith(
                  colorScheme: palette,
                  textTheme: rebuildText
                      ? OneUiTextTheme.fromColorScheme(palette)
                      : null,
                ),
                child: const Column(
                  children: [
                    OneUiListTile.settings(title: 'Setting'),
                    OneUiConversationTile(
                      avatar: SizedBox.shrink(),
                      title: 'Group',
                      preview: 'Preview',
                    ),
                    OneUiClockActions.stopwatch(
                      primary: 'Start',
                      secondary: 'Lap',
                    ),
                  ],
                ),
              ),
            ),
          );
          for (final label in ['Setting', 'Group', 'Lap']) {
            final rich = t.widget<RichText>(
              find.descendant(
                of: find.text(label),
                matching: find.byType(RichText),
              ),
            );
            expect(
              rich.text.style!.color,
              override,
              reason: '$label dark=$dark rebuild=$rebuildText',
            );
          }
        }
      }
    },
  );

  testWidgets('Messages keeps title paint and shadows out of detail text', (
    tester,
  ) async {
    final theme = OneUiThemeData.light();
    final paint = Paint()..color = const Color(0xffabcdef);
    final title = theme.textTheme.subheading.copyWith(
      foreground: paint,
      shadows: const [Shadow(offset: Offset(1, 1))],
    );
    await tester.pumpWidget(
      OneUiApp(
        theme: theme.copyWith(
          textTheme: theme.textTheme.copyWith(subheading: title),
        ),
        home: const Center(
          child: OneUiConversationTile(
            avatar: SizedBox.shrink(),
            title: 'Group',
            timestamp: 'Yesterday',
            preview: 'Hello',
          ),
        ),
      ),
    );
    TextStyle style(String text) => tester
        .widget<RichText>(
          find.descendant(of: find.text(text), matching: find.byType(RichText)),
        )
        .text
        .style!;
    expect(style('Group').foreground, same(paint));
    expect(style('Group').shadows, title.shadows);
    for (final label in ['Yesterday', 'Hello']) {
      expect(style(label).foreground, isNull);
      expect(style(label).shadows, isNull);
      expect(style(label).color, isNotNull);
    }
  });

  testWidgets('Messages preserves Korean time text and custom type colors', (
    tester,
  ) async {
    const time = '오전 8:24';
    const tile = OneUiConversationTile(
      avatar: SizedBox.shrink(),
      title: '소모임',
      timestamp: time,
      preview: '다음 주에 만나요.',
    );
    final theme = OneUiThemeData.dark(fontFamily: 'Custom');
    const color = Color(0xfffee49a);
    const other = Color(0xffb1d6ff);
    final styles = theme.textTheme;
    await tester.pumpWidget(
      OneUiApp(
        home: Center(
          child: OneUiTheme(
            data: theme.copyWith(
              textTheme: styles.copyWith(
                subheading: styles.subheading.copyWith(color: color),
                caption: styles.caption.copyWith(color: other),
                body: styles.body.copyWith(color: other),
              ),
            ),
            child: tile,
          ),
        ),
      ),
    );
    for (final label in [tile.title, tile.preview, time]) {
      final text = tester.widget<Text>(find.text(label));
      expect(text.data, label);
      expect(text.style?.fontFamily, 'Custom');
      expect(text.style?.color, label == tile.title ? color : other);
      expect(text.style?.shadows, isNull);
    }
    await tester.pumpWidget(const OneUiApp(home: Center(child: tile)));
    await tester.pumpAndSettle();
    final rendered = tester.widget<RichText>(
      find.descendant(of: find.text(time), matching: find.byType(RichText)),
    );
    expect(rendered.text.toPlainText(), time);
    expect(tester.getSemantics(find.text(time)).label, contains(time));
  });

  testWidgets('Messages filter aligns full-width choices and inset actions', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1080, 2340);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    int? result;
    await tester.pumpWidget(
      OneUiApp(
        home: OneUiSelectionDialog<int>(
          title: '메시지 필터',
          selectedValue: 0,
          options: const [
            OneUiSelectionOption(value: 0, label: '전체'),
            OneUiSelectionOption(value: 1, label: 'SIM 1'),
            OneUiSelectionOption(value: 2, label: 'SIM 2'),
          ],
          confirmLabel: '확인',
          cancelLabel: '취소',
          onSelected: (value) => result = value,
        ),
      ),
    );
    // Galaxy S25, SM-S931N, 3 px/dp. See doc/galaxy-s25-measurements.json.
    final panel = tester.getRect(find.byType(OneUiBlurSurface));
    expect(panel.left, 10);
    expect(panel.right, 350);
    expect(panel.top * 3, closeTo(1430, 1));
    expect(panel.bottom * 3, 2316);
    final first = find.widgetWithText(OneUiTappable, '전체');
    expect(tester.getRect(first), const Rect.fromLTWH(10, 536, 340, 56));
    final confirm = find.widgetWithText(OneUiTappable, '확인');
    expect(tester.getRect(confirm).top, 716);
    expect(tester.getRect(confirm).right, 326);
    expect(tester.getSize(confirm).height, 36);
    await tester.tapAt(const Offset(14, 674));
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    expect(result, 2);
  });

  testWidgets(
    'Alarm wheel preserves native 24-hour geometry on a 360 dp phone',
    (tester) async {
      await tester.pumpWidget(
        const OneUiApp(
          home: Center(
            child: SizedBox(
              width: 340,
              child: OneUiTimePicker.alarm(
                initialTime: OneUiTimeOfDay(hour: 13, minute: 12),
              ),
            ),
          ),
        ),
      );
      final wheels = find.byType(OneUiWheelPicker);
      expect(wheels, findsNWidgets(2));
      expect(tester.getSize(wheels.first).width, closeTo(102, .001));
      expect(tester.getSize(wheels.first).height, closeTo(725 / 3, .001));
      expect(
        tester.widget<OneUiWheelPicker>(wheels.first).itemExtent,
        closeTo(229 / 3, .001),
      );
      expect(tester.widget<OneUiWheelPicker>(wheels.first).items.length, 24);
    },
  );

  testWidgets(
    'Calendar palette uses six columns and returns the tapped color',
    (tester) async {
      final colors = List.generate(12, (i) => Color(0xff002200 + i));
      Color? selected;
      await tester.pumpWidget(
        OneUiApp(
          home: Center(
            child: OneUiSwatchPalette(
              colors: colors,
              value: colors.first,
              onChanged: (color) => selected = color,
            ),
          ),
        ),
      );
      final buttons = find.byType(OneUiTappable);
      expect(
        tester.getCenter(buttons.at(1)) - tester.getCenter(buttons.first),
        const Offset(44, 0),
      );
      expect(
        tester.getCenter(buttons.at(6)) - tester.getCenter(buttons.first),
        const Offset(0, 40),
      );
      await tester.tap(buttons.at(8));
      expect(selected, colors[8]);
    },
  );

  testWidgets('Clock and Calendar actions keep a 52 dp capsule', (
    tester,
  ) async {
    await tester.pumpWidget(
      OneUiApp(
        home: Center(
          child: OneUiActionBar(
            compact: true,
            actions: [
              OneUiToolbarAction(
                icon: OneUiIcons.close,
                label: '취소',
                onPressed: () {},
              ),
              OneUiToolbarAction(
                icon: OneUiIcons.check,
                label: '저장',
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
    final buttons = find.byType(OneUiButton);
    expect(tester.getSize(buttons.first).width, closeTo(272 / 3, .001));
    expect(tester.getSize(buttons.first).height, 40);
    expect(tester.getSize(find.byType(OneUiActionBar)).height, 52);
  });

  test(
    'Phone, Clock, Gallery and Health tabs have distinct names and valid paths',
    () {
      expect(OneUiAppTabIcons.values.length, 39);
      expect(
        OneUiAppTabIcons.values.map((icon) => icon.name).toSet().length,
        39,
      );
      for (final icon in OneUiAppTabIcons.values) {
        for (final path in icon.parsedPaths) {
          final bounds = path.getBounds();
          expect(bounds.isEmpty, isFalse);
          expect(
            Rect.fromLTWH(
              -.5,
              -.5,
              icon.viewBoxWidth + 1,
              icon.viewBoxHeight + 1,
            ).contains(bounds.center),
            isTrue,
          );
        }
      }
    },
  );

  testWidgets('Health glyph silhouettes at 3x', (tester) async {
    // Width, height and approximate covered area, measured in physical
    // pixels, including all four selected states and the docked action.
    final samples = {
      OneUiAppTabIcons.healthHome: (62, 59, 1007),
      OneUiAppTabIcons.healthHomeSelected: (62, 59, 2596),
      OneUiAppTabIcons.healthTogether: (55, 55, 719),
      OneUiAppTabIcons.healthTogetherSelected: (55, 55, 2154),
      OneUiAppTabIcons.healthDiscover: (62, 62, 1116),
      OneUiAppTabIcons.healthDiscoverSelected: (60, 60, 2472),
      OneUiAppTabIcons.healthFitness: (62, 57, 991),
      OneUiAppTabIcons.healthFitnessSelected: (62, 59, 2946),
      OneUiAppTabIcons.healthQuickAdd: (54, 52, 639),
      OneUiAppTabIcons.healthFavorites: (59, 59, 1273),
      OneUiAppTabIcons.healthFavoritesSelected: (58, 57, 2251),
      OneUiAppTabIcons.healthActivity: (70, 67, 1248),
      OneUiAppTabIcons.healthActivitySelected: (64, 64, 1794),
      OneUiAppTabIcons.healthSleep: (61, 64, 979),
      OneUiAppTabIcons.healthSleepSelected: (58, 61, 2098),
      OneUiAppTabIcons.healthVitals: (70, 60, 896),
      OneUiAppTabIcons.healthVitalsSelected: (69, 58, 2516),
      OneUiAppTabIcons.healthMindfulness: (64, 67, 1000),
      OneUiAppTabIcons.healthMindfulnessSelected: (62, 65, 1869),
      OneUiAppTabIcons.healthDiet: (58, 66, 1312),
      OneUiAppTabIcons.healthDietSelected: (56, 64, 1985),
    };
    final icons = samples.keys;
    expect(OneUiAppTabIcons.values, containsAll(icons));
    final key = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            key: key,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final icon in icons)
                  SizedBox.square(
                    dimension: 28,
                    child: Center(
                      child: OneUiIcon(
                        icon,
                        size: icon.viewBoxWidth,
                        color: OneUiColors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(key),
    );
    final image = await tester.runAsync(() async {
      final frame = await boundary.toImage(pixelRatio: 3);
      try {
        return await frame.toByteData(format: ui.ImageByteFormat.rawRgba);
      } finally {
        frame.dispose();
      }
    });
    for (final (i, icon) in icons.indexed) {
      var count = 0;
      var coverage = 0.0;
      var centerCoverage = 0.0;
      var bounds = Rect.zero;
      for (var y = 0; y < 84; y++) {
        for (var x = 0; x < 84; x++) {
          final offset = (y * icons.length * 84 + i * 84 + x) * 4;
          final alpha = image!.getUint8(offset + 3);
          if (icon == OneUiAppTabIcons.healthDiscover) {
            coverage += alpha / 255;
            // The needle is isolated from the rim by a transparent gap.
            final dx = x + .5 - 42;
            final dy = y + .5 - 42;
            if (dx * dx + dy * dy < 24 * 24) centerCoverage += alpha / 255;
          }
          if (alpha < 128) continue;
          final pixel = Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1);
          bounds = count == 0 ? pixel : bounds.expandToInclude(pixel);
          count++;
        }
      }
      final (width, height, area) = samples[icon]!;
      expect(bounds.width, closeTo(width, 3), reason: icon.name);
      expect(bounds.height, closeTo(height, 3), reason: icon.name);
      expect(bounds.center.dx, closeTo(42, 3), reason: icon.name);
      expect(bounds.center.dy, closeTo(42, 3), reason: icon.name);
      if (icon == OneUiAppTabIcons.healthDiscover) {
        // Alpha sums from the 72px S25 tab, independent of the binary mask.
        expect(coverage, closeTo(1108.51, 1108.51 * .03), reason: icon.name);
        expect(
          centerCoverage,
          closeTo(402.49, 402.49 * .03),
          reason: icon.name,
        );
      }
      if (area > 0) {
        expect(count, closeTo(area, area * .12), reason: icon.name);
      } else {
        expect(count, greaterThan(2000), reason: icon.name);
      }
    }
  });
}
