import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/pages/galaxy_demos/galaxy_media.dart';

Finder _album(String title) => find.byWidgetPredicate(
  (widget) => widget is OneUiAlbumCard && widget.title == title,
);

Finder _cover(String title) =>
    find.descendant(of: _album(title), matching: find.byType(Image));

Future<void> _launch(WidgetTester tester, OneUiThemeMode mode) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.padding = const FakeViewPadding(top: 103);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetPadding);
  await tester.pumpWidget(
    OneUiApp(themeMode: mode, home: const GalaxyPhotoDemo()),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final mode in [OneUiThemeMode.light, OneUiThemeMode.dark]) {
    testWidgets(
      'Empty local album uses the Gallery placeholder in ${mode.name}',
      (tester) async {
        await _launch(tester, mode);
        await tester.tap(
          find.byWidgetPredicate(
            (widget) => widget is OneUiIconButton && widget.tooltip == '앨범 추가',
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(EditableText), '새 앨범');
        await tester.pumpAndSettle();
        await tester.tap(find.text('만들기'));
        await tester.pumpAndSettle();
        final album = _album('새 앨범');
        final icon = find.descendant(
          of: album,
          matching: find.byWidgetPredicate(
            (w) => w is OneUiIcon && w.icon.name == 'gallery_ic_album_no_pic',
          ),
        );
        final glyph = tester.widget<OneUiIcon>(icon);
        expect(glyph.icon.fillEvenOdd, isTrue);
        expect(glyph.icon.viewBoxWidth, 60);
        expect(
          glyph.color,
          mode == OneUiThemeMode.dark
              ? const Color(0x33fcfcff)
              : const Color(0x33010101),
        );
        // emptyAlbumViewStub ends at title_container. The 594px thumbnail
        // reserves 100px for the caption and 18px for its bottom margin.
        final fit = find
            .ancestor(of: icon, matching: find.byType(FittedBox))
            .first;
        final area = tester.getRect(fit);
        final card = tester.getRect(album);
        expect(area.topLeft, card.topLeft);
        expect(area.width, card.width);
        expect(area.height * 3, closeTo(476, .01));
        expect(tester.widget<FittedBox>(fit).fit, BoxFit.contain);
        expect(
          tester.widget<OneUiAlbumCard>(_album('최근 항목')).emptyCover,
          isNull,
        );
      },
    );
    testWidgets(
      'Gallery renders distinct smart and full-size covers in ${mode.name}',
      (tester) async {
        await _launch(tester, mode);
        final expected = {
          '최근 항목': 'coffee',
          '즐겨찾기': 'jeju',
          '여행': 'forest',
          '일상': 'flowers',
        };
        for (final entry in expected.entries) {
          final album = tester.widget<OneUiAlbumCard>(_album(entry.key));
          final image = tester.widget<Image>(_cover(entry.key));
          expect(
            (image.image as AssetImage).assetName,
            'assets/gallery/${entry.value}.jpg',
          );
          final size = tester.getSize(_cover(entry.key));
          if (entry.key == '최근 항목' || entry.key == '즐겨찾기') {
            expect(album.style, OneUiAlbumCardStyle.galleryCollection);
            expect(size.height, closeTo(size.width, .01));
            expect(size.width, inInclusiveRange(80, 84));
            expect(
              find.descendant(
                of: _album(entry.key),
                matching: find.byType(BackdropFilter),
              ),
              findsNothing,
            );
          } else {
            expect(album.style, OneUiAlbumCardStyle.gallery);
            expect(size, const Size(165, 198));
          }
        }
        final recent = tester.widget<OneUiAlbumCard>(_album('최근 항목'));
        expect(recent.subtitle, '4');
        expect(tester.getSemantics(_album('최근 항목')).label, '최근 항목, 4장');
        await tester.tap(find.text('컬렉션'));
        await tester.pumpAndSettle();
        expect(find.text('12월 첫째 주'), findsOneWidget);
      },
    );
  }

  testWidgets('The smart stack stays square when all three columns fit', (
    tester,
  ) async {
    await _launch(tester, OneUiThemeMode.light);
    tester.view.physicalSize = const Size(1800, 2340);
    await tester.pumpAndSettle();
    final recent = tester.getRect(_album('최근 항목'));
    final travel = tester.getRect(_album('여행'));
    expect(travel.top, recent.top);
    expect(travel.left, closeTo(recent.left + 2 * (recent.width + 10), .01));
    final photo = tester.getSize(_cover('최근 항목'));
    expect(photo.height, closeTo(photo.width, .01));
    expect(photo.width, closeTo(recent.width * .62 * .8, .01));
  });

  testWidgets(
    'Removing the last favorite clears its photo and count independently',
    (tester) async {
      await _launch(tester, OneUiThemeMode.light);
      await tester.tap(_album('즐겨찾기'));
      await tester.pumpAndSettle();
      final coast = find.byWidgetPredicate(
        (w) => w is OneUiTappable && w.semanticsLabel == '제주 해안',
      );
      await tester.tap(coast);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is OneUiIconButton && w.tooltip == '즐겨찾기 해제',
        ),
      );
      for (var i = 0; i < 2; i++) {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
      expect(_cover('즐겨찾기'), findsNothing);
      expect(tester.widget<OneUiAlbumCard>(_album('즐겨찾기')).subtitle, '0');
      expect(tester.widget<OneUiAlbumCard>(_album('최근 항목')).subtitle, '4');
      expect(_cover('최근 항목'), findsOneWidget);
    },
  );
  testWidgets(
    'gallery menu overlays the source tab without moving its scroll position',
    (t) async {
      await _launch(t, OneUiThemeMode.light);
      final scroller = find.byType(ListView);
      await t.drag(scroller, const Offset(0, -170));
      await t.pumpAndSettle();
      final top = t.getTopLeft(_album('여행')).dy;
      await t.tap(find.text('메뉴'));
      await t.pumpAndSettle();
      final menu = find.byType(OneUiPopoutMenu<String>);
      expect(menu, findsOneWidget);
      expect(t.getBottomLeft(menu).dy, closeTo(772, .1));
      expect(t.getTopLeft(_album('여행')).dy, top);
      await t.tapAt(const Offset(16, 140));
      await t.pumpAndSettle();
      expect(menu, findsNothing);
      expect(t.getTopLeft(_album('여행')).dy, top);
      await t.tap(find.text('메뉴'));
      await t.pumpAndSettle();
      await t.tap(find.descendant(of: menu, matching: find.text('설정')));
      await t.pumpAndSettle();
      await t.tap(find.text('3개'));
      await t.pumpAndSettle();
      await t.tap(find.text('확인'));
      await t.pumpAndSettle();
      expect(t.getTopLeft(_album('여행')).dy, t.getTopLeft(_album('최근 항목')).dy);
    },
  );

  testWidgets(
    'gallery hands settings off without overlapping moving glass layers',
    (t) async {
      await _launch(t, OneUiThemeMode.dark);
      final menu = find.byType(OneUiPopoutMenu<String>);
      final dialog = find.byType(OneUiSelectionDialog<int>);
      Finder live(Finder root) =>
          find.descendant(of: root, matching: find.byType(BackdropFilter));
      // Web keeps the live filter during transitions. Native uses a snapshot.
      final moving = kIsWeb ? findsOneWidget : findsNothing;
      await t.tap(find.text('메뉴'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 45));
      expect(menu, findsOneWidget);
      expect(live(menu), moving);
      await t.pumpAndSettle();
      expect(live(menu), findsOneWidget);
      await t.tap(find.descendant(of: menu, matching: find.text('설정')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 9));
      expect(menu, findsNothing);
      expect(dialog, findsOneWidget);
      await t.pump(const Duration(milliseconds: 32));
      expect(live(dialog), moving);
      await t.pumpAndSettle();
      expect(live(dialog), findsOneWidget);
      await t.tap(find.text('3개'));
      await t.pumpAndSettle();
      t.view.physicalSize = const Size(1200, 2100);
      await t.pumpAndSettle();
      expect(live(dialog), findsOneWidget);
      await t.tap(find.text('취소'));
      await t.pumpAndSettle();
      expect(dialog, findsNothing);
      await t.tap(find.text('메뉴'));
      await t.pumpAndSettle();
      await t.binding.handlePopRoute();
      await t.pump();
      await t.pump(const Duration(milliseconds: 32));
      expect(menu, findsOneWidget);
      expect(live(menu), moving);
      await t.pumpAndSettle();
      expect(menu, findsNothing);
    },
  );

  testWidgets('disabled blur skips both gallery captures', (t) async {
    await t.pumpWidget(
      OneUiApp(
        theme: OneUiThemeData.light(blurEnabled: false),
        themeMode: OneUiThemeMode.light,
        home: const GalaxyPhotoDemo(),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('메뉴'));
    await t.pumpAndSettle();
    final menu = find.byType(OneUiPopoutMenu<String>);
    expect(menu, findsOneWidget);
    expect(
      find.descendant(of: menu, matching: find.byType(BackdropFilter)),
      findsNothing,
    );
    await t.tap(find.descendant(of: menu, matching: find.text('설정')));
    await t.pumpAndSettle();
    final dialog = find.byType(OneUiSelectionDialog<int>);
    expect(dialog, findsOneWidget);
    expect(
      find.descendant(of: dialog, matching: find.byType(BackdropFilter)),
      findsNothing,
    );
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('zoom stays on the photo during rotation and edge panning', (
    t,
  ) async {
    await _launch(t, OneUiThemeMode.light);
    await t.tap(find.text('사진'));
    await t.pumpAndSettle();
    Finder target(String label) => find.byWidgetPredicate(
      (w) => w is OneUiTappable && w.semanticsLabel == label,
    );
    await t.tap(target('오후의 커피'));
    await t.pumpAndSettle();
    final viewer = find.byType(InteractiveViewer);
    final transform = t
        .widget<InteractiveViewer>(viewer)
        .transformationController!;
    Offset focus() {
      final size = t.getSize(viewer);
      final center = size.center(Offset.zero);
      return (transform.toScene(center) - center) / size.shortestSide;
    }

    await t.tap(target('확대'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 80));
    t.view.physicalSize = const Size(2340, 1080);
    await t.pumpAndSettle();
    expect(transform.value.getMaxScaleOnAxis(), closeTo(2, .001));
    expect(focus().distance, lessThan(.001));
    await t.drag(viewer, const Offset(195, -40));
    await t.pumpAndSettle();
    // At 2× the square photo still fits across the landscape viewport.
    expect(focus().dx, closeTo(0, .001));
    t.view.physicalSize = const Size(1080, 2340);
    await t.pumpAndSettle();
    expect(focus().dy, closeTo(0, .001));
    await t.drag(viewer, const Offset(65, -135));
    await t.pumpAndSettle();
    expect(focus().dy, closeTo(0, .001));
    expect(focus().dx, lessThan(0));
    await t.tap(target('원래 크기'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(transform.value.getMaxScaleOnAxis(), inExclusiveRange(1, 2));
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await t.pump();
    expect(transform.value, Matrix4.identity());
    await t.pumpAndSettle();
    expect(transform.value, Matrix4.identity());
  });

  testWidgets(
    'filmstrip follows page swipes and zoom captures horizontal drags',
    (t) async {
      await _launch(t, OneUiThemeMode.light);
      await t.tap(find.text('사진'));
      await t.pumpAndSettle();
      Finder target(String label) => find.byWidgetPredicate(
        (w) => w is OneUiTappable && w.semanticsLabel == label,
      );
      await t.tap(target('오후의 커피'));
      await t.pumpAndSettle();
      final viewer = find.byType(InteractiveViewer);
      expect(find.text('오후의 커피'), findsOneWidget);
      await t.drag(viewer, const Offset(-260, 0));
      await t.pumpAndSettle();
      expect(find.text('제주 해안'), findsOneWidget);
      expect(
        t.widget<OneUiTappable>(target('제주 해안 보기')).semanticsSelected,
        isTrue,
      );
      await t.tap(target('확대'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 76));
      final transform = t
          .widget<InteractiveViewer>(viewer)
          .transformationController!;
      final scale = transform.value.getMaxScaleOnAxis();
      expect(scale, inExclusiveRange(1.0, 2.0));
      final hand = await t.startGesture(t.getCenter(viewer));
      await t.pump(const Duration(milliseconds: 300));
      expect(transform.value.getMaxScaleOnAxis(), scale);
      await hand.moveBy(const Offset(-40, 0));
      await hand.moveBy(const Offset(-180, 0));
      await hand.up();
      await t.pumpAndSettle();
      expect(find.text('제주 해안'), findsOneWidget);
      await t.tap(target('원래 크기'));
      await t.pumpAndSettle();
      expect(transform.value.getMaxScaleOnAxis(), 1);
      await t.tap(target('창가의 꽃 보기'));
      await t.pumpAndSettle();
      expect(find.text('창가의 꽃'), findsOneWidget);
      await t.tap(target('사진 정보'));
      await t.pumpAndSettle();
      expect(find.textContaining('flowers.jpg'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}
