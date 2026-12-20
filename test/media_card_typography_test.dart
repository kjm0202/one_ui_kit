import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void main() {
  testWidgets('Gallery and Notes use their own caption sizes and weights', (
    tester,
  ) async {
    await tester.pumpWidget(
      const OneUiApp(
        home: Center(
          child: Wrap(
            children: [
              OneUiAlbumCard(
                style: OneUiAlbumCardStyle.gallery,
                title: '카메라',
                subtitle: '65',
              ),
              OneUiAlbumCard(
                style: OneUiAlbumCardStyle.galleryCollection,
                title: '최근 항목',
                subtitle: '72',
              ),
              OneUiNoteCard(title: '계획', date: '오늘', squarePreview: true),
              OneUiNoteCard(title: 'Note', date: 'Yesterday'),
            ],
          ),
        ),
      ),
    );

    void check(String text, double size, FontWeight weight) {
      final style = tester.widget<Text>(find.text(text)).style!;
      expect(style.fontSize, size, reason: text);
      expect(style.fontWeight, weight, reason: text);
    }

    check('카메라', 13, FontWeight.w500);
    check('최근 항목', 13, FontWeight.w500);
    check('65', 10, FontWeight.w400);
    check('72', 10, FontWeight.w400);
    check('계획', 14, FontWeight.w600);
    check('오늘', 11, FontWeight.w400);
    check('Note', 17, FontWeight.w600);
    check('Yesterday', 14, FontWeight.w400);
  });
}
