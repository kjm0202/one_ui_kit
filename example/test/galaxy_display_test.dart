import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/main.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_demo_index.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_display.dart';

Future<void> _openSettings(WidgetTester tester, Brightness mode) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.padding = const FakeViewPadding(top: 103);
  tester.platformDispatcher.platformBrightnessTestValue = mode;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  await tester.pumpWidget(
    const OneUiGalleryApp(initialRoute: '$galaxyDemoIndexRoute/settings'),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  for (final mode in Brightness.values) {
    testWidgets('S25 Display slider and preview retain state in ${mode.name}', (
      tester,
    ) async {
      await _openSettings(tester, mode);
      await tester.enterText(find.byType(EditableText), '밝기');
      await tester.pumpAndSettle();
      await _tap(tester, '디스플레이');
      final screen = find.byType(GalaxyDisplayDemo);
      final slider = find.byType(OneUiSlider);
      final rect = tester.getRect(slider);
      expect(find.text('더 밝게'), findsNothing);
      expect(tester.widget<OneUiSlider>(slider).value, closeTo(.216, .001));
      expect(rect.top * 3, closeTo(1433, .01));
      expect(rect.left * 3, closeTo(180, .01));
      expect(rect.right * 3, closeTo(996, .01));
      expect(rect.bottom * 3, closeTo(1580, .01));
      final isDark = mode == Brightness.dark;
      expect(OneUiTheme.of(tester.element(screen)).isDark, isDark);
      for (final (label, ink) in [
        ('라이트', isDark ? OneUiColors.darkSecondary : const Color(0xff376fde)),
        (
          '다크',
          isDark ? OneUiColors.darkSettingsValue : const Color(0xff3f3f3f),
        ),
      ]) {
        final text = find.descendant(of: screen, matching: find.text(label));
        expect(tester.widget<Text>(text).style!.color, ink);
      }
      await tester.tapAt(rect.centerRight - const Offset(3, 0));
      await tester.pumpAndSettle();
      expect(tester.widget<OneUiSlider>(slider).value, 1);
      await _tap(tester, isDark ? '라이트' : '다크');
      expect(OneUiTheme.of(tester.element(screen)).isDark, !isDark);
      await _tap(tester, '밝기 최적화');
      expect(find.text('더 밝게'), findsOneWidget);
      await _tap(tester, '더 밝게');
      expect(
        tester.widget<GalaxyDisplayDemo>(screen).settings.extraBrightness,
        isTrue,
      );
      await _tap(tester, '밝기 최적화');
      expect(find.text('더 밝게'), findsNothing);
      await _tap(tester, '다크 모드 예약');
      await _tap(tester, '일몰부터 일출까지');
      await _tap(tester, '확인');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await _tap(tester, '디스플레이');
      expect(tester.widget<OneUiSlider>(slider).value, 1);
      expect(find.text('일몰부터 일출까지'), findsOneWidget);
      expect(find.text('더 밝게'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'S25 motion applies a staged choice and the lower display settings stay local',
    (tester) async {
      await _openSettings(tester, Brightness.light);
      await tester.enterText(find.byType(EditableText), '밝기');
      await tester.pumpAndSettle();
      await _tap(tester, '디스플레이');
      final settings = tester
          .widget<GalaxyDisplayDemo>(find.byType(GalaxyDisplayDemo))
          .settings;
      final motion = find.text('부드러운 모션 및 화면 전환');
      Finder toggle(String label) => find.byWidgetPredicate(
        (w) => w is OneUiSwitch && w.semanticsLabel == label,
      );
      expect(settings.adaptive, isTrue);
      expect(motion.hitTestable(), findsOneWidget);
      expect(tester.getTopLeft(motion).dx, 28);
      // nat_disp.xml: the normal and split tracks align, while the
      // latter owns 13 dp of additional touch area on its start edge.
      final split = toggle('편안하게 화면 보기');
      final bounds = tester.getRect(split);
      expect(bounds.left * 3, closeTo(849, .01));
      expect(bounds.right * 3, closeTo(984, .01));
      expect(bounds.height * 3, closeTo(196, .01));
      Rect track(String label) => tester.getRect(
        find
            .descendant(
              of: toggle(label),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      expect(track('편안하게 화면 보기').left * 3, closeTo(888, .01));
      expect(
        track('편안하게 화면 보기').center.dx,
        closeTo(track('밝기 최적화').center.dx, .01),
      );
      expect(
        tester.getTopLeft(find.text('편안하게 화면 보기')).dy -
            tester.getTopLeft(motion).dy,
        closeTo(196 / 3, .1),
      );
      await tester.ensureVisible(motion);
      await tester.tap(motion);
      await tester.pumpAndSettle();
      final preview = tester.getRect(find.byType(OneUiCard).first);
      expect(tester.getTopLeft(motion).dx, 60);
      // The system Hangul face needs a 1px lower line box so that its ink
      // occupies the measured S25 toolbar bounds (y=180..231).
      final titleStyle = OneUiTheme.of(tester.element(motion))
          .textTheme
          .subtitle;
      final narrow = OneUiTypography.usesNarrowHangul(titleStyle);
      expect(tester.getCenter(motion).dy * 3, closeTo(narrow ? 206 : 205, .1));
      expect(preview.top * 3, closeTo(295, .1));
      expect(preview.bottom * 3, closeTo(955, 2));
      expect(
        tester.getTopLeft(find.byType(OneUiCardGroup)).dy * 3,
        closeTo(1110, 2),
      );
      expect(
        find.bySemanticsLabel(RegExp('화면 재생률이 최대 120Hz까지')),
        findsOneWidget,
      );
      await _tap(tester, '일반');
      expect(settings.motion, '최적화');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(settings.motion, '최적화');
      await _tap(tester, '부드러운 모션 및 화면 전환');
      await _tap(tester, '일반');
      await _tap(tester, '적용');
      expect(settings.motion, '일반');

      await tester.ensureVisible(find.text('편안하게 화면 보기'));
      await _tap(tester, '편안하게 화면 보기');
      await _tap(tester, '직접 설정');
      await _tap(tester, '확인');
      expect(settings.comfortMode, '직접 설정');
      await tester.tap(toggle('편안하게 화면 보기'));
      await tester.pumpAndSettle();
      expect(settings.eyeComfort, isFalse);
      await tester.ensureVisible(find.text('화면 모드'));
      await _tap(tester, '화면 모드');
      await _tap(tester, '자연스러운 화면');
      await _tap(tester, '확인');
      expect(settings.screenMode, '자연스러운 화면');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Display settings stay scrollable and readable at 200% text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _openSettings(tester, Brightness.light);
    tester.view.physicalSize = const Size(840, 1800);
    await tester.enterText(find.byType(EditableText), '밝기');
    await tester.pumpAndSettle();
    await _tap(tester, '디스플레이');
    await _tap(tester, '다크');
    final eyeComfort = find.text('편안하게 화면 보기');
    await tester.scrollUntilVisible(
      eyeComfort,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(eyeComfort.hitTestable(), findsOneWidget);
    // The longer display list can scroll the previous row under the toolbar.
    final motion = find.text('부드러운 모션 및 화면 전환');
    await Scrollable.ensureVisible(tester.element(motion), alignment: .5);
    await tester.pumpAndSettle();
    expect(motion.hitTestable(), findsOneWidget);
    await _tap(tester, '부드러운 모션 및 화면 전환');
    final standard = find
        .descendant(of: find.byType(OneUiListTile), matching: find.text('일반'))
        .hitTestable();
    await tester.scrollUntilVisible(
      standard,
      180,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(standard);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('적용'));
    await _tap(tester, '적용');
    expect(
      tester
          .widget<GalaxyDisplayDemo>(find.byType(GalaxyDisplayDemo))
          .settings
          .motion,
      '일반',
    );

    expect(tester.takeException(), isNull);
  });
}
