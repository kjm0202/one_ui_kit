import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_display.dart';

Future<GalaxyDisplaySettings> _open(
  WidgetTester tester, {
  bool compact = false,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = compact
      ? const Size(840, 1800)
      : const Size(1080, 2340);
  tester.view.padding = const FakeViewPadding(top: 103);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetPadding);
  final settings = GalaxyDisplaySettings();
  await tester.pumpWidget(
    OneUiApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          highContrast: compact,
          textScaler: TextScaler.linear(compact ? 2 : 1),
        ),
        child: child!,
      ),
      home: GalaxyDisplayDemo(settings: settings),
    ),
  );
  await tester.pumpAndSettle();
  return settings;
}

Future<void> _reveal(WidgetTester tester, String label) async {
  await tester.scrollUntilVisible(
    find.text(label),
    145,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Display uses Settings sizes with a custom font', (tester) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1080, 2340);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      OneUiApp(
        theme: OneUiThemeData.light(fontFamily: 'Custom'),
        home: GalaxyDisplayDemo(settings: GalaxyDisplaySettings()),
      ),
    );
    await tester.pumpAndSettle();
    TextStyle style(Finder text) => tester
        .widget<RichText>(
          find.descendant(of: text, matching: find.byType(RichText)).first,
        )
        .text
        .style!;
    final title = style(find.text('디스플레이').hitTestable());
    expect(title.fontFamily, 'Custom');
    expect(title.fontSize, 20);
    expect(title.fontWeight, FontWeight.w700);
    expect(style(find.text('라이트')).fontSize, 15);
    expect(style(find.text('밝기')).fontSize, 17);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 230));
    await tester.pumpAndSettle();
    final heading = style(find.text('디스플레이').hitTestable());
    expect(heading.fontSize, 34);
    expect(heading.fontWeight, FontWeight.w600);
    await _reveal(tester, '부드러운 모션 및 화면 전환');
    await _tap(tester, '부드러운 모션 및 화면 전환');
    expect(style(find.text('부드러운 모션 및 화면 전환')).fontSize, 20);
    expect(style(find.text('최적화').first).fontSize, 15);
    expect(style(find.text('최적화').first).fontWeight, FontWeight.w400);
    expect(style(find.textContaining('원하는 화면 재생률')).fontSize, 14);
    expect(
      style(find.textContaining('원하는 화면 재생률')).fontWeight,
      FontWeight.w400,
    );
    expect(style(find.text('최적화').last).fontSize, 17);
    expect(style(find.text('최적화').last).fontWeight, FontWeight.w400);
    expect(style(find.textContaining('120Hz')).fontSize, 12);
    expect(style(find.textContaining('120Hz')).fontWeight, FontWeight.w400);
    expect(style(find.textContaining('120Hz')).letterSpacing, 0);
    await tester.ensureVisible(find.text('적용'));
    expect(style(find.text('적용')).fontSize, 17);
    expect(style(find.text('적용')).fontWeight, FontWeight.w600);
  });

  testWidgets(
    'lower S25 cards keep the measured spacing and independent choices',
    (tester) async {
      final settings = await _open(tester);
      await _reveal(tester, '화면 자동 꺼짐 시간');
      Rect group(String label) => tester.getRect(
        find.ancestor(of: find.text(label), matching: find.byType(OneUiCard)),
      );
      final color = group('색상 최적화');
      final size = group('글자 크기와 스타일');
      expect(color.height * 3, closeTo(156, 1));
      final caption = find.textContaining('주변 밝기에 따라');
      expect(tester.widget<Text>(caption).style!.fontSize, 12);
      expect(
        (size.top - color.bottom - tester.getSize(caption).height) * 3,
        closeTo(72, 1),
      );
      expect(size.height * 3, closeTo(468, 1));
      expect((group('화면 자동 꺼짐 시간').top - size.bottom) * 3, closeTo(60, 1));
      expect(group('화면 자동 꺼짐 시간').height * 3, closeTo(221, 1));
      TextStyle selectionStyle(String label) => tester
          .widget<RichText>(
            find.descendant(
              of: find.text(label).first,
              matching: find.byType(RichText),
            ),
          )
          .text
          .style!;
      expect(selectionStyle(settings.screenTimeout).fontSize, 13);
      expect(
        selectionStyle(settings.screenTimeout).fontWeight,
        FontWeight.w400,
      );
      await _tap(tester, '색상 최적화');
      expect(settings.adaptiveColor, isFalse);
      expect(settings.adaptive, isTrue);
      await _tap(tester, '카메라 영역');
      for (final (title, slug) in const [
        ('갤러리', 'gallery'),
        ('메시지', 'messages'),
        ('시계', 'clock'),
      ]) {
        final row = find.widgetWithText(OneUiListTile, title);
        final image = find.descendant(
          of: row,
          matching: find.image(AssetImage('assets/app_icons/$slug.png')),
        );
        expect(tester.getSize(image), const Size.square(28));
        expect(tester.getRect(image).left - tester.getRect(row).left, 18);
        expect(
          tester.getRect(find.text(title)).left - tester.getRect(row).left,
          62,
        );
        expect(tester.getSize(row).height, 68);
      }
      expect(selectionStyle('자동').fontSize, 13);
      expect(selectionStyle('자동').fontWeight, FontWeight.w400);
      await _tap(tester, '갤러리');
      await _tap(tester, '카메라 영역 숨기기');
      await _tap(tester, '확인');
      expect(settings.cameraArea['갤러리'], '카메라 영역 숨기기');
      expect(settings.cameraArea['메시지'], '자동');
      await _back(tester);
      await _tap(tester, '화면 자동 꺼짐 시간');
      await _tap(tester, '30초');
      await _tap(tester, '취소');
      expect(settings.screenTimeout, '10분');
      await _tap(tester, '화면 자동 꺼짐 시간');
      await _tap(tester, '1분');
      await _tap(tester, '확인');
      expect(find.text('1분'), findsOneWidget);
    },
  );

  testWidgets('font preview remembers weight, face and size across routes', (
    tester,
  ) async {
    final settings = await _open(tester);
    await _reveal(tester, '글자 크기와 스타일');
    await _tap(tester, '글자 크기와 스타일');
    final sample = tester.widget<Text>(find.textContaining('글자가 이 크기로'));
    expect(sample.style!.fontSize, 19);
    final slider = find.byType(OneUiSlider);
    expect(tester.widget<OneUiSlider>(slider).divisions, 8);
    expect(tester.getCenter(slider).dy * 3, closeTo(2205, 1));
    final fontCard = find.ancestor(
      of: find.text('글자 굵게'),
      matching: find.byType(OneUiCard),
    );
    final toggle = find.descendant(
      of: fontCard,
      matching: find.byType(OneUiSwitch),
    );
    final offset = tester.getCenter(toggle).dy - tester.getTopLeft(fontCard).dy;
    expect(offset * 3, closeTo(274, .1));
    await _tap(tester, '글자 굵게');
    await _tap(tester, '글꼴');
    await _tap(tester, '고정폭');
    await _tap(tester, '확인');
    await tester.tapAt(tester.getRect(slider).centerRight - const Offset(5, 0));
    await tester.pumpAndSettle();
    expect(settings.fontStep, 8);
    await _back(tester);
    await _tap(tester, '글자 크기와 스타일');
    final style = tester.widget<Text>(find.textContaining('글자가 이 크기로')).style!;
    expect(style.fontFamily, 'monospace');
    expect(style.fontWeight, FontWeight.w700);
    expect(style.fontSize, 36);
    expect(settings.zoomStep, 2);
  });

  testWidgets('the message preview scales both avatar and bubbles', (
    tester,
  ) async {
    await _open(tester);
    await _reveal(tester, '화면 크게/작게');
    await _tap(tester, '화면 크게/작게');
    final greeting = find.text('돌아왔어요.');
    final reply = find.text('어서 와요!');
    final outgoing = find
        .ancestor(of: greeting, matching: find.byType(Container))
        .first;
    final incoming = find
        .ancestor(of: reply, matching: find.byType(Container))
        .first;
    expect(tester.getSize(outgoing).width * 3, closeTo(312, 1));
    expect(tester.widget<Text>(greeting).style!.fontSize, 15);
    expect(tester.widget<Text>(reply).style!.fontWeight, FontWeight.w400);
    expect(tester.widget<Text>(find.text('A').first).style!.fontSize, 20);
    expect(tester.getSize(incoming).width * 3, closeTo(252, 1));
    expect(tester.getTopLeft(incoming).dx * 3, closeTo(186, 1));
    final hint = tester.widget<Text>(
      find.ancestor(of: find.text('글자 크기와 스타일'), matching: find.byType(Text)),
    );
    final text = hint.style!;
    expect(text.fontSize, 14);
    expect(tester.widget<Text>(find.text('글자 크기와 스타일')).style!.fontSize, 14);
    expect(text.fontSize! * text.height! * 3, closeTo(68, 1));
    await tester.tap(find.bySemanticsLabel('화면 크기 키우기'));
    await tester.pumpAndSettle();
    expect(tester.getSize(outgoing).width, closeTo(104 * 1.1, .1));
    expect(tester.widget<Text>(reply).style!.fontSize, closeTo(16.5, .01));
    expect(tester.getTopLeft(incoming).dx, closeTo(25 + 37 * 1.1, .1));
  });

  testWidgets(
    'narrow 200% high contrast preview changes scale without overflow',
    (tester) async {
      final settings = await _open(tester, compact: true);
      await _reveal(tester, '화면 크게/작게');
      await _tap(tester, '화면 크게/작게');
      expect(tester.widget<OneUiSlider>(find.byType(OneUiSlider)).divisions, 4);
      await tester.tap(find.bySemanticsLabel('화면 크기 키우기'));
      await tester.pumpAndSettle();
      expect(settings.zoomStep, 3);
      await _reveal(tester, '글자 크기와 스타일');
      await _tap(tester, '글자 크기와 스타일');
      await tester.tap(find.bySemanticsLabel('글자 크기 줄이기'));
      await tester.pumpAndSettle();
      expect(settings.fontStep, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
