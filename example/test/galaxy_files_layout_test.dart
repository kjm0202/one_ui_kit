import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_media.dart';

Future<void> _openFiles(
  WidgetTester tester, {
  double width = 360,
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = Size(width * 3, 2340);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    OneUiApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: const GalaxyFilesDemo(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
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
