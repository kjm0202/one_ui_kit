import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _host(
  Widget child, {
  double scale = 1,
  TextDirection direction = TextDirection.ltr,
}) => OneUiApp(
  home: Directionality(
    textDirection: direction,
    child: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(scale)),
      child: Center(child: child),
    ),
  ),
);

void main() {
  testWidgets('app icon keeps its square mask and trailing badge in RTL', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    const badge = ValueKey('badge');
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 42,
          height: 80,
          child: OneUiAppIcon(
            badge: const SizedBox(key: badge, width: 12, height: 12),
            semanticsLabel: 'Open tool',
            onTap: () => taps++,
            child: Semantics(
              label: 'Decorative cover',
              child: const ColoredBox(color: Color(0xFF2E2E30)),
            ),
          ),
        ),
        direction: TextDirection.rtl,
      ),
    );
    final icon = find.byType(OneUiAppIcon);
    final clip = find.descendant(of: icon, matching: find.byType(ClipPath));
    expect(tester.getSize(icon), const Size(42, 80));
    expect(tester.getSize(clip), const Size.square(42));
    expect(tester.getCenter(icon), tester.getCenter(clip));
    expect(tester.getTopLeft(find.byKey(badge)), tester.getTopLeft(clip));
    final clipping =
        tester.widget<ClipPath>(clip).clipper! as ShapeBorderClipper;
    final shape = clipping.shape as OneUiSquircleBorder;
    expect(shape.borderRadius, BorderRadius.circular(42 * .35));
    expect(find.bySemanticsLabel('Decorative cover'), findsNothing);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Open tool')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    await tester.tapAt(tester.getCenter(clip));
    expect(taps, 1);
    semantics.dispose();
  });

  testWidgets('album and note scale text while preserving the cover ratios', (
    tester,
  ) async {
    const albumCover = ValueKey('album-cover');
    const noteCover = ValueKey('note-cover');
    const albumTitle = 'Sample Album With Multiple Words';
    const noteTitle = 'Sample Note With Multiple Words';
    await tester.pumpWidget(
      _host(
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            OneUiAlbumCard(
              title: albumTitle,
              subtitle: '24',
              style: OneUiAlbumCardStyle.gallery,
              cover: ColoredBox(key: albumCover, color: Color(0xFF444444)),
              width: 120,
            ),
            SizedBox(width: 10),
            OneUiNoteCard(
              title: noteTitle,
              date: 'Today',
              squarePreview: true,
              cover: ColoredBox(key: noteCover, color: Color(0xFFEAEAEA)),
            ),
          ],
        ),
        scale: 2,
      ),
    );
    expect(tester.getSize(find.byKey(albumCover)), const Size(120, 144));
    expect(tester.getSize(find.byKey(noteCover)), const Size.square(165));
    final albumTitleRect = tester.getRect(find.text(albumTitle));
    final albumCoverRect = tester.getRect(find.byKey(albumCover));
    expect(albumTitleRect.height, closeTo(72, .01));
    expect(albumTitleRect.top, greaterThanOrEqualTo(albumCoverRect.top));
    expect(tester.getRect(find.text('24')).bottom, albumCoverRect.bottom - 6);
    expect(tester.getSize(find.text(noteTitle)).height, closeTo(72, .01));
    expect(
      tester.getTopLeft(find.text(noteTitle)).dy,
      tester.getBottomLeft(find.byKey(noteCover)).dy + 10,
    );
    expect(
      tester.getCenter(find.text('Today')).dx,
      tester.getCenter(find.byKey(noteCover)).dx,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('keyboard activates album and note in reading order', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final oldHighlight = FocusManager.instance.highlightStrategy;
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(() => FocusManager.instance.highlightStrategy = oldHighlight);
    final actions = <String>[];
    await tester.pumpWidget(
      _host(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            OneUiAlbumCard(
              title: 'Sample album',
              style: OneUiAlbumCardStyle.gallery,
              onTap: () => actions.add('album'),
            ),
            OneUiNoteCard(
              title: 'Sample note',
              date: 'Today',
              cover: Semantics(label: 'Cover sketch', child: const SizedBox()),
              semanticsLabel: 'Open synthetic note',
              onTap: () => actions.add('note'),
            ),
          ],
        ),
      ),
    );
    expect(find.bySemanticsLabel('Cover sketch'), findsNothing);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Open synthetic note')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final album = find.byType(OneUiAlbumCard);
    final feedback = tester.widget<AnimatedContainer>(
      find.descendant(of: album, matching: find.byType(AnimatedContainer)),
    );
    final ring = feedback.foregroundDecoration! as ShapeDecoration;
    expect((ring.shape as RoundedRectangleBorder).side.width, 2);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(actions, ['album', 'note']);
    semantics.dispose();
  });

  testWidgets('unread conversation exposes one action in a large RTL row', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    const title = 'Synthetic sender display name';
    const avatar = ValueKey('avatar');
    const time = '09:30';
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 190,
          child: OneUiConversationTile(
            avatar: const ColoredBox(key: avatar, color: Color(0xFF387AFF)),
            title: title,
            preview: 'Example message fragment',
            timestamp: time,
            unread: true,
            onTap: () => taps++,
          ),
        ),
        scale: 2,
        direction: TextDirection.rtl,
      ),
    );
    final tile = find.byType(OneUiConversationTile);
    final avatarClip = find.descendant(
      of: tile,
      matching: find.byType(ClipOval),
    );
    expect(tester.getSize(avatarClip), const Size.square(34));
    expect(
      tester.getTopRight(tile).dx - tester.getTopRight(find.byKey(avatar)).dx,
      18,
    );
    expect(
      tester.getTopLeft(find.text(time)).dy,
      tester.getBottomLeft(find.text(title)).dy,
    );
    final row = find.bySemanticsLabel(RegExp('Synthetic sender'));
    expect(row, findsOneWidget);
    expect(
      tester.getSemantics(row),
      isSemantics(isButton: true, hasTapAction: true, value: 'Unread'),
    );
    await tester.tap(find.text(title));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
