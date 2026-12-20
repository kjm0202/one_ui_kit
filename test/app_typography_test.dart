import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

TextStyle _style(WidgetTester tester, String label, {Finder? within}) {
  final text = within == null
      ? find.text(label)
      : find.descendant(of: within, matching: find.text(label));
  final rich = find.descendant(of: text, matching: find.byType(RichText));
  return tester.widget<RichText>(rich).text.style!;
}

void _metrics(
  WidgetTester tester,
  String label,
  double size,
  FontWeight weight, {
  Finder? within,
}) {
  final style = _style(tester, label, within: within);
  expect(style.fontSize, size, reason: label);
  expect(style.fontWeight, weight, reason: label);
}

void main() {
  testWidgets('Settings colors respect contrast and custom foregrounds', (
    tester,
  ) async {
    const custom = Color(0xffdceeff);
    final theme = OneUiThemeData.dark();
    Future<void> show(OneUiThemeData data, {bool contrast = false}) async {
      await tester.pumpWidget(
        OneUiApp(
          home: MediaQuery(
            data: MediaQueryData(highContrast: contrast),
            child: OneUiTheme(
              data: data,
              child: const Center(
                child: OneUiListTile.settings(
                  title: 'Display',
                  subtitle: 'Dark',
                ),
              ),
            ),
          ),
        ),
      );
    }

    await show(OneUiThemeData.light());
    expect(_style(tester, 'Display').color, const Color(0xff010102));
    expect(_style(tester, 'Dark').color, const Color(0xff2e65d4));
    await show(theme);
    expect(_style(tester, 'Display').color, const Color(0xfffcfcff));
    expect(_style(tester, 'Dark').color, const Color(0xff598fff));
    await show(theme, contrast: true);
    expect(_style(tester, 'Display').color, theme.colorScheme.onSurface);
    expect(_style(tester, 'Dark').color, theme.colorScheme.primary);
    await show(
      theme.copyWith(
        textTheme: theme.textTheme.copyWith(
          subheading: theme.textTheme.subheading.copyWith(color: custom),
        ),
        colorScheme: theme.colorScheme.copyWith(primary: custom),
      ),
    );
    expect(_style(tester, 'Display').color, custom);
    expect(_style(tester, 'Dark').color, custom);
  });

  testWidgets('Expanded app bar separates headline and subtitle roles', (
    tester,
  ) async {
    for (final subtitle in [null, '한국 표준시']) {
      await tester.pumpWidget(
        OneUiApp(
          home: OneUiCollapsingList(
            title: '세계시각',
            subtitle: subtitle,
            children: const [SizedBox(height: 900)],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final expanded = find.byType(OneUiEnlargedHeader);
      _metrics(
        tester,
        '세계시각',
        subtitle == null ? 34 : 30,
        FontWeight.w600,
        within: expanded,
      );
      if (subtitle != null) {
        _metrics(tester, subtitle, 15, FontWeight.w600, within: expanded);
        final title = find.descendant(
          of: expanded,
          matching: find.text('세계시각'),
        );
        final description = find.descendant(
          of: expanded,
          matching: find.text(subtitle),
        );
        expect(
          tester.getTopLeft(description).dy - tester.getBottomLeft(title).dy,
          closeTo(4, .01),
        );
      }
    }
  });

  testWidgets('Expanded and pinned subtitles share ink and honor overrides', (
    tester,
  ) async {
    for (final dark in [false, true]) {
      final base = dark ? OneUiThemeData.dark() : OneUiThemeData.light();
      const custom = Color(0xff7283ab);
      for (final (theme, contrast, expected) in [
        (base, false, dark ? const Color(0xffb7b7bb) : const Color(0xff636368)),
        (base, true, base.colorScheme.onSurface),
        (
          base.copyWith(
            colorScheme: base.colorScheme.copyWith(onSurface: custom),
          ),
          false,
          custom,
        ),
        (
          base.copyWith(
            colorScheme: base.colorScheme.copyWith(onSurfaceVariant: custom),
          ),
          false,
          custom,
        ),
        (
          base.copyWith(
            textTheme: base.textTheme.copyWith(
              caption: base.textTheme.caption.copyWith(color: custom),
            ),
          ),
          false,
          custom,
        ),
      ]) {
        await tester.pumpWidget(
          OneUiApp(
            home: OneUiTheme(
              data: theme,
              child: MediaQuery(
                data: MediaQueryData(
                  size: const Size(360, 780),
                  highContrast: contrast,
                ),
                child: const OneUiCollapsingList(
                  title: 'Time',
                  expandedSubtitle: 'Expanded',
                  subtitle: 'Compact',
                  children: [SizedBox(height: 900)],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(_style(tester, 'Expanded').color, expected);
        expect(_style(tester, 'Compact').color, expected);
      }
    }
  });

  testWidgets('The 442dp toolbar breakpoint depends on height and subtitle', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final height in [360.0, 441.0, 442.0, 780.0]) {
      tester.view.physicalSize = Size(640, height);
      for (final subtitle in [null, '2개']) {
        await tester.pumpWidget(
          OneUiApp(
            home: Center(
              child: OneUiTopAppBar(title: '노트', subtitle: subtitle),
            ),
          ),
        );
        await tester.pumpAndSettle();
        _metrics(
          tester,
          '노트',
          subtitle == null ? (height < 442 ? 19 : 20) : 18,
          FontWeight.w700,
        );
        if (subtitle != null) _metrics(tester, subtitle, 13, FontWeight.w600);
      }
    }
  });

  testWidgets('Settings sizes do not depend on Hangul or the fallback family', (
    tester,
  ) async {
    await tester.pumpWidget(
      OneUiApp(
        theme: OneUiThemeData.light(fontFamily: 'Custom'),
        home: const Column(
          children: [
            OneUiListTile.settings(title: 'Wi-Fi', subtitle: 'Off'),
            OneUiListTile.settings(title: '연결', subtitle: '사용 중'),
            OneUiListTile(title: 'Library', subtitle: 'Standard tile'),
          ],
        ),
      ),
    );
    for (final title in ['Wi-Fi', '연결']) {
      _metrics(tester, title, 17, FontWeight.w400);
      expect(_style(tester, title).fontFamily, 'Custom');
    }
    for (final value in ['Off', '사용 중']) {
      _metrics(tester, value, 12, FontWeight.w400);
    }
    _metrics(tester, 'Library', 17, FontWeight.w400);
    _metrics(tester, 'Standard tile', 12, FontWeight.w400);
  });

  testWidgets('Partial type overrides preserve family and state colors', (
    tester,
  ) async {
    final theme = OneUiThemeData.light(fontFamily: 'Custom');
    await tester.pumpWidget(
      OneUiApp(
        theme: theme,
        home: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OneUiSectionHeader(
              title: '최근',
              titleStyle: TextStyle(fontSize: 14),
            ),
            OneUiListTile.settings(
              title: '알람음',
              subtitle: '기본',
              titleStyle: TextStyle(fontWeight: FontWeight.w600),
              subtitleStyle: TextStyle(fontSize: 13),
            ),
            OneUiButton(
              label: '모두 삭제',
              labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            OneUiChip(
              label: '사진',
              selected: true,
              labelStyle: TextStyle(fontWeight: FontWeight.w400),
            ),
          ],
        ),
      ),
    );
    _metrics(tester, '최근', 14, FontWeight.w600);
    _metrics(tester, '알람음', 17, FontWeight.w600);
    _metrics(tester, '기본', 13, FontWeight.w400);
    _metrics(tester, '모두 삭제', 12, FontWeight.w600);
    _metrics(tester, '사진', 14, FontWeight.w400);
    expect(_style(tester, '사진').color, theme.colorScheme.primary);
    expect(_style(tester, '최근').color, theme.colorScheme.onSurfaceVariant);
    for (final label in ['최근', '알람음', '기본', '모두 삭제', '사진']) {
      expect(_style(tester, label).fontFamily, 'Custom', reason: label);
    }
  });

  testWidgets('Floating and bottom toolbars use regular action labels', (
    tester,
  ) async {
    const items = [
      OneUiToolbarAction(icon: OneUiIcons.add, label: '추가'),
      OneUiToolbarAction(icon: OneUiIcons.share, label: '공유'),
    ];
    await tester.pumpWidget(
      OneUiApp(
        home: Column(
          children: [
            OneUiFloatingToolbar(actions: items),
            OneUiBottomBar(actions: items),
          ],
        ),
      ),
    );
    for (final label in ['추가', '공유']) {
      _metrics(
        tester,
        label,
        10,
        FontWeight.w400,
        within: find.byType(OneUiFloatingToolbar),
      );
      _metrics(
        tester,
        label,
        12,
        FontWeight.w400,
        within: find.byType(OneUiBottomBar),
      );
    }
  });

  testWidgets('Icon long press resolves the SESL hover label', (tester) async {
    await tester.pumpWidget(
      OneUiApp(
        home: Center(
          child: OneUiIconButton(
            icon: OneUiIcons.search,
            tooltip: '검색',
            onPressed: () {},
          ),
        ),
      ),
    );
    await tester.longPress(find.byType(OneUiIconButton));
    await tester.pump(const Duration(milliseconds: 200));
    _metrics(tester, '검색', 16, FontWeight.w400);
    await tester.pumpAndSettle();
  });
}
