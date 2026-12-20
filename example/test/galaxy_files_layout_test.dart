import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_media.dart';

Future<void> _openFiles(
  WidgetTester tester, {
  double width = 360,
  double height = 780,
  bool rtl = false,
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = Size(width * 3, height * 3);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    OneUiApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: const GalaxyFilesDemo(),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  // HomeCategoryIconView uses CENTER_INSIDE for the intrinsic 24dp art.
  final glyphs = find.descendant(
    of: find.ancestor(of: find.text('다운로드'), matching: find.byType(OneUiCard)),
    matching: find.byWidgetPredicate(
      (w) =>
          w is CustomPaint &&
          w.size == const Size.square(24) &&
          w.painter != null,
    ),
  );
  testWidgets(
    'home_category_item_land uses a 6dp panel inset and 8dp cell inset',
    (tester) async {
      await _openFiles(tester, width: 680, height: 360);
      final panel = tester.getRect(
        find.ancestor(of: find.text('다운로드'), matching: find.byType(OneUiCard)),
      );
      expect(glyphs, findsNWidgets(5));
      final glyph = tester.getRect(glyphs.first);
      expect(
        glyph.center.dx - panel.left,
        closeTo(6 + (panel.width - 12) / 6, .01),
      );
      expect(glyph.top - panel.top, closeTo(18 + 10, .01));
      expect(
        tester.getTopLeft(find.text('다운로드')).dy - glyph.bottom,
        closeTo(8 + 10, .01),
      );
    },
  );

  testWidgets('My Files portrait category labels align with the icon columns', (
    tester,
  ) async {
    await _openFiles(tester);
    final panel = tester.getRect(
      find.ancestor(of: find.text('다운로드'), matching: find.byType(OneUiCard)),
    );
    expect(tester.getTopLeft(find.text('내 파일')).dx, 28);
    expect(tester.getSize(find.byType(OneUiTopAppBar)).height, 64);
    expect(panel.top, 66);
    expect(panel.height, 200);
    expect(glyphs, findsNWidgets(5));
    expect(
      tester.getTopLeft(glyphs.first) - panel.topLeft,
      const Offset(26, 26),
    );
    for (final (row, label) in ['다운로드', '이미지', '동영상'].indexed) {
      final rect = tester.getRect(find.text(label));
      expect(rect.left, 84);
      expect(rect.center.dy - panel.top, closeTo(38 + row * 62, .01));
    }
    expect(tester.getTopLeft(find.text('문서')).dx, 244);
  });

  testWidgets('My Files recent card and storage rows preserve their insets', (
    tester,
  ) async {
    await _openFiles(tester);
    final recent = tester.getRect(
      find.ancestor(of: find.text('최근 파일'), matching: find.byType(OneUiCard)),
    );
    final header = tester.getRect(find.text('최근 파일'));
    expect(header.left - recent.left, 20);
    expect(header.top - recent.top, closeTo(8, .01));
    final name = tester.getRect(find.text('제주 해안.jpg'));
    expect(name.left - recent.left, 22);
    expect(recent.bottom - name.bottom, closeTo(18, .01));
    final storage = tester.getRect(find.text('저장공간'));
    expect(storage.left, 28);
    expect(storage.top - recent.bottom, closeTo(16, .01));
    final title = tester.getRect(find.text('내장 저장공간'));
    expect(title.left, 72);
    expect(title.top - storage.bottom, closeTo(8 + 14, .01));
    expect(tester.getTopLeft(find.text('38% 사용 중')).dx, title.left);
  });

  for (final rtl in [false, true]) {
    testWidgets(
      'StorageGraphViewHolder aligns the 82x10 capsule under usage, rtl=$rtl',
      (tester) async {
        await _openFiles(tester, rtl: rtl);
        final graph = find.byKey(const ValueKey('my-files-usage-graph'));
        final rect = tester.getRect(graph);
        final usage = tester.getRect(find.text('48 GB / 128 GB'));
        expect(rect.size, const Size(82, 10));
        expect(rect.top - usage.bottom, closeTo(3, .01));
        expect(
          rtl ? rect.left : rect.right,
          closeTo(rtl ? usage.left : usage.right, .01),
        );
        final fill = find.descendant(of: graph, matching: find.byType(Opacity));
        expect(tester.widget<Opacity>(fill).opacity, .7);
        final bar = tester.getRect(fill);
        expect(bar.width, 82 * 48 / 128);
        expect(rtl ? bar.right : bar.left, rtl ? rect.right : rect.left);
        final icon = tester.widget<OneUiIcon>(
          find.byWidgetPredicate(
            (w) =>
                w is OneUiIcon &&
                w.icon.name == 'home_internal_storage_myfiles',
          ),
        );
        expect(icon.color, const Color(0xFF252528));
        expect(icon.icon.strokePathIndices, [0]);
      },
    );
  }
  testWidgets('My Files rows grow with larger text on narrow screens', (
    tester,
  ) async {
    await _openFiles(tester, width: 280, scale: 2);
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.text('다운로드')).height, greaterThan(44));
    await tester.scrollUntilVisible(find.text('내장 저장공간'), 250);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('내장 저장공간').hitTestable(), findsOneWidget);
  });
}
