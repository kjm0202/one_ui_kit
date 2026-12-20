import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

class _PhotoStream extends ImageStreamCompleter {
  void emit(Color color) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawColor(color, BlendMode.src);
    final picture = recorder.endRecording();
    setImage(ImageInfo(image: picture.toImageSync(64, 32)));
    picture.dispose();
  }
}

class _Photo extends ImageProvider<_Photo> {
  final frames = _PhotoStream();
  late final handle = frames.keepAlive();

  _Photo() {
    final keep = handle;
    addTearDown(keep.dispose);
  }

  @override
  Future<_Photo> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  void resolveStreamForKey(
    ImageConfiguration configuration,
    ImageStream stream,
    _Photo key,
    ImageErrorListener handleError,
  ) {
    stream.setCompleter(frames);
  }
}

Widget _card(
  _Photo photo, {
  double width = 165,
  bool dark = false,
  bool blur = true,
  String name = 'Autumn',
  OneUiAlbumCardStyle style = OneUiAlbumCardStyle.gallery,
  VoidCallback? onTap,
}) => OneUiApp(
  home: Center(
    child: OneUiTheme(
      data: dark
          ? OneUiThemeData.dark(blurEnabled: blur)
          : OneUiThemeData.light(blurEnabled: blur),
      child: OneUiAlbumCard(
        title: name,
        subtitle: '3',
        coverImage: photo,
        semanticsLabel: '$name, 3 photos',
        width: width,
        style: style,
        onTap: onTap,
      ),
    ),
  ),
);

void main() {
  final layers = find.descendant(
    of: find.byType(OneUiAlbumCard),
    matching: find.byType(RawImage),
  );
  ui.Image strip(WidgetTester t) {
    expect(layers, findsNWidgets(2));
    return t.widget<RawImage>(layers.last).image!;
  }

  testWidgets('a still photo reuses only the caption strip across rebuilds', (
    t,
  ) async {
    final photo = _Photo();
    var taps = 0;
    void tap() => taps++;
    await t.pumpWidget(_card(photo, onTap: tap));
    photo.frames.emit(const Color(0xff3366cc));
    await t.pump();
    expect(find.byType(BackdropFilter), findsNothing);
    final first = strip(t);
    expect(
      Size(first.width.toDouble(), first.height.toDouble()),
      const Size(165, 71),
    );
    expect(t.getSize(layers.first), const Size(165, 198));
    expect(t.getBottomLeft(layers.first), t.getBottomLeft(layers.last));
    await t.pumpWidget(_card(photo, name: 'Sky', onTap: tap));
    expect(strip(t), same(first));
    expect(find.bySemanticsLabel('Sky, 3 photos'), findsOneWidget);
    await t.tap(find.text('Sky'));
    await t.pumpAndSettle();
    expect(taps, 1);
    expect(strip(t), same(first));
    await t.pumpWidget(_card(photo, width: 140, onTap: tap));
    final resized = strip(t);
    expect(resized.width, 140);
    expect(first.debugDisposed, isTrue);
    await t.pumpWidget(_card(photo, width: 140, dark: true, onTap: tap));
    expect(resized.debugDisposed, isTrue);
    final dark = strip(t);
    await t.pumpWidget(const SizedBox.shrink());
    expect(dark.debugDisposed, isTrue);
  });
  testWidgets(
    'a replacement photo invalidates the strip and animations use a live blur',
    (t) async {
      final first = _Photo()..frames.emit(const Color(0xff557799));
      final second = _Photo()..frames.emit(const Color(0xffb4833a));
      await t.pumpWidget(_card(first));
      final old = strip(t);
      await t.pumpWidget(_card(second));
      final replacement = strip(t);
      expect(old.debugDisposed, isTrue);
      expect(replacement, isNot(same(old)));
      second.frames.emit(const Color(0xff33dd22));
      await t.pump();
      expect(layers, findsOneWidget);
      expect(replacement.debugDisposed, isTrue);
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'other styles, disabled blur and a custom cover retain their own rendering',
    (t) async {
      final photo = _Photo()..frames.emit(const Color(0xff4488ee));
      await t.pumpWidget(_card(photo, blur: false));
      // Turning off the effect does not select Gallery's other grid layout.
      expect(
        t.widget<ClipRRect>(find.byType(ClipRRect)).borderRadius,
        const BorderRadius.all(Radius.circular(12)),
      );
      expect(layers, findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);
      for (final style in [
        OneUiAlbumCardStyle.legacy,
        OneUiAlbumCardStyle.galleryCollection,
        OneUiAlbumCardStyle.modern,
      ]) {
        await t.pumpWidget(_card(photo, style: style));
        expect(layers, findsOneWidget);
        expect(
          find.byType(BackdropFilter),
          style == OneUiAlbumCardStyle.modern ? findsOneWidget : findsNothing,
        );
      }
      expect(
        () => OneUiAlbumCard(
          title: 'Conflict',
          coverImage: photo,
          cover: const SizedBox(),
        ),
        throwsAssertionError,
      );
      expect(t.takeException(), isNull);
    },
  );
}
