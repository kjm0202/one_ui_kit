import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/catalog/registry.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_media.dart';

import 'catalog_test_support.dart';

Future<void> open(WidgetTester tester, Sample sample) =>
    launch(tester, route: sample.route);

void main() {
  testWidgets('Dock opens Gallery and returns to the same variant', (
    tester,
  ) async {
    await open(tester, Sample.bottomBar);
    await tap(tester, find.text('App dock'));
    final icon = keyed('galaxy-dock-gallery');
    await tap(tester, icon);
    expect(find.byType(GalaxyPhotoDemo), findsOneWidget);
    await back(tester);
    expect(find.byType(OneUiBottomBar), findsOneWidget);
    expect(icon, findsOneWidget);
    expect(find.byType(GalaxyPhotoDemo), findsNothing);
    await tap(tester, find.text('Browser'));
    expect(find.text('samsung.com'), findsOneWidget);
    expect(code(tester), contains('OneUiBottomBar.browser'));
  });

  testWidgets(
    'Lower bar and grid share the selected action and respect endpoints',
    (tester) async {
      await open(tester, Sample.lowerBar);
      Finder button(String label) => find.byWidgetPredicate(
        (w) => w is OneUiIconButton && w.semanticsLabel == label,
      );
      final next = button('Next action');
      final previous = button('Previous action');
      expect(tester.widget<OneUiIconButton>(previous).onPressed, isNull);
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(find.text('2 of 3'), findsOneWidget);
      final grid = find.byType(OneUiButtonGrid);
      expect(tester.widget<OneUiButtonGrid>(grid).items[1].selected, isTrue);
      await tester.tap(
        find.descendant(of: grid, matching: find.text('Delete')),
      );
      await tester.pumpAndSettle();
      expect(find.text('3 of 3'), findsOneWidget);
      expect(tester.widget<OneUiIconButton>(next).onPressed, isNull);
      await tester.tap(previous);
      await tester.pumpAndSettle();
      expect(find.text('2 of 3'), findsOneWidget);
    },
  );

  testWidgets(
    'Selection rows cycle through mixed state and sliders use distinct scales',
    (tester) async {
      await open(tester, Sample.check);
      final row = find.byType(OneUiCheckbox);
      for (final value in [true, null, false]) {
        await tester.tap(row);
        await tester.pumpAndSettle();
        expect(
          tester.widget<OneUiCheckbox>(find.byType(OneUiCheckbox)).value,
          value,
        );
      }
      await open(tester, Sample.slider);
      final slider = find.byType(OneUiSlider);
      expect(tester.widget<OneUiSlider>(slider).divisions, isNull);
      await tap(tester, find.text('Stepped'));
      expect(
        tester.widget<OneUiSlider>(slider).style,
        OneUiSliderStyle.stepped,
      );
      await tester.tap(find.byType(OneUiSlider).last);
      await tester.pumpAndSettle();
      expect(
        tester.widget<OneUiSlider>(find.byType(OneUiSlider).last).value,
        3,
      );
    },
  );

  testWidgets(
    'Album size survives style changes and rail keeps style on expansion',
    (tester) async {
      await open(tester, Sample.album);
      final card = find.byType(OneUiAlbumCard);
      expect(
        tester.widget<OneUiAlbumCard>(card).style,
        OneUiAlbumCardStyle.modern,
      );
      expect(tester.getSize(card).width, 124);
      await tap(tester, find.text('Large'));
      expect(tester.getSize(card).width, 186);
      await tap(tester, find.text('Legacy'));
      expect(
        tester.widget<OneUiAlbumCard>(card).style,
        OneUiAlbumCardStyle.legacy,
      );
      expect(tester.getSize(card).width, 186);
      await open(tester, Sample.rail);
      final rail = find.byType(OneUiNavigationRail);
      await tap(tester, find.text('Legacy rail'));
      expect(
        tester.widget<OneUiNavigationRail>(rail).style,
        OneUiNavigationRailStyle.legacy,
      );
      await tap(tester, find.text('Expanded rail'));
      expect(tester.widget<OneUiNavigationRail>(rail).expanded, isTrue);
      expect(
        tester.widget<OneUiNavigationRail>(rail).style,
        OneUiNavigationRailStyle.legacy,
      );
    },
  );

  testWidgets(
    'System toast and snackbar text action provide distinct feedback',
    (tester) async {
      await open(tester, Sample.toast);
      await tap(tester, find.text('System style'));
      await tester.tap(find.text('Show toast'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        tester.widget<OneUiToast>(find.byType(OneUiToast)).style,
        OneUiToastStyle.system,
      );
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await open(tester, Sample.snackbar);
      await tap(tester, find.text('Text'));
      await tester.tap(find.text('Show snackbar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        tester.widget<OneUiSnackbar>(find.byType(OneUiSnackbar)).actionStyle,
        OneUiToastActionStyle.text,
      );
      await tester.tap(find.text('Undo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Restored'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.byType(OneUiToast), findsNothing);
    },
  );
}
