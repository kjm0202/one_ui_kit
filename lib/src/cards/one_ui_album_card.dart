import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../foundation/pixel_aligned_label.dart';

/// Visual treatments for album covers and captions.
enum OneUiAlbumCardStyle {
  /// Cover image with a blurred caption overlay.
  modern,

  /// Square cover with a caption underneath.
  legacy,

  /// Galaxy Gallery's portrait grid (MX_ALBUM_BLUR). Disabling filter effects
  /// in the theme keeps the same grid geometry.
  gallery,

  /// A Gallery collection such as Recent or Favorites. Use a neutral cover
  /// with room at the bottom for the unshaded title and count.
  galleryCollection,
}

/// Album card size variants.
enum OneUiAlbumCardSize {
  /// 186 logical pixels wide.
  big,

  /// 124 logical pixels wide.
  small,
}

/// An album thumbnail with a modern overlay or a separate legacy caption.
class OneUiAlbumCard extends StatelessWidget {
  /// Creates an album card. With neither [cover] nor [coverImage] the card
  /// uses the theme surface color.
  const OneUiAlbumCard({
    super.key,
    required this.title,
    this.subtitle,
    this.cover,
    this.coverImage,
    this.emptyCover,
    this.style = OneUiAlbumCardStyle.legacy,
    this.size = OneUiAlbumCardSize.big,
    this.width,
    this.onTap,
    this.semanticsLabel,
  }) : assert(cover == null || coverImage == null),
       assert(
         emptyCover == null ||
             (style == OneUiAlbumCardStyle.gallery &&
                 cover == null &&
                 coverImage == null),
       ),
       assert(width == null || (width > 0 && width < double.infinity));

  /// The album name.
  final String title;

  /// Optional supporting text such as the year or item count.
  final String? subtitle;

  /// A custom cover or preview widget. Mutually exclusive with [coverImage].
  final Widget? cover;

  /// A centered photo fitted with [BoxFit.cover]. For a still photo in
  /// [OneUiAlbumCardStyle.gallery], the card reuses the blurred caption strip
  /// while scrolling. Use [cover] for a custom crop or a composite preview.
  final ImageProvider<Object>? coverImage;

  /// Placeholder for an empty [OneUiAlbumCardStyle.gallery] album. It fills
  /// only the area above the caption. Use instead of [cover] or [coverImage].
  final Widget? emptyCover;

  /// Whether the caption overlays or follows the cover.
  final OneUiAlbumCardStyle style;

  /// The nominal card size.
  final OneUiAlbumCardSize size;

  /// Overrides the nominal width. The Gallery grid defaults to 165 dp.
  final double? width;

  /// Invoked when the album is tapped or activated with the keyboard.
  final VoidCallback? onTap;

  /// Optional accessible label.
  final String? semanticsLabel;

  // AlbumsViewHolderFactory uses MX_ALBUM_BLUR for both the grid layout and
  // setThumbnailShape. The 22dp radius belongs to a separate grid layout.
  static const _galleryRadius = BorderRadius.all(Radius.circular(12));
  static const _gallerySigma = 7.0;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(16) >= 16 * 1.5;
    final big = size == OneUiAlbumCardSize.big;
    final gallery =
        style == OneUiAlbumCardStyle.gallery ||
        style == OneUiAlbumCardStyle.galleryCollection;
    final width =
        this.width ??
        (gallery
            ? 165.0
            : big
            ? 186.0
            : 124.0);
    final radius = BorderRadius.circular(big ? 24 : 16);
    final shape = gallery
        ? const RoundedRectangleBorder(borderRadius: _galleryRadius)
        : OneUiSquircleBorder(borderRadius: radius, smoothing: 0.8);
    final provider = coverImage;
    final background = gallery
        ? Color(theme.isDark ? 0xFF3A3A3D : 0xFFE4E4E7)
        : theme.colorScheme.containerBackground;
    Widget artwork({ImageFrameBuilder? frameBuilder}) => ColoredBox(
      color: background,
      child: provider == null
          ? cover
          : Image(
              image: provider,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              frameBuilder: frameBuilder,
            ),
    );
    final Widget card;
    if (style == OneUiAlbumCardStyle.modern || gallery) {
      // Resolve the inherited theme here, before the optional image frame
      // builder runs. A new image frame should only rebuild the blur.
      final captionStyle = _captionTitleStyle(context, theme, big, gallery);
      Widget composite(Widget image, {Widget? cachedBlur}) => Stack(
        fit: StackFit.expand,
        children: [
          image,
          PositionedDirectional(
            start: 0,
            end: 0,
            top: emptyCover == null ? null : 0,
            bottom: 0,
            child: _modernCaption(
              captionStyle,
              theme,
              big,
              gallery,
              largeText,
              cachedBlur,
            ),
          ),
        ],
      );
      // Share the actual decoded frame with the caption. Animated images,
      // platform views and arbitrary widget covers keep the live filter.
      final overlay =
          provider != null &&
              style == OneUiAlbumCardStyle.gallery &&
              theme.blurEnabled
          ? LayoutBuilder(
              builder: (context, box) => artwork(
                frameBuilder: (context, child, frame, _) {
                  final source = child is RawImage ? child.image : null;
                  if (frame != 0 || source == null) return composite(child);
                  return composite(
                    child,
                    cachedBlur: LayoutBuilder(
                      builder: (context, strip) => _GalleryCaptionBlur(
                        photo: source,
                        background: background,
                        coverSize: box.biggest,
                        size: strip.biggest,
                      ),
                    ),
                  );
                },
              ),
            )
          : composite(artwork());
      card = SizedBox(
        width: width,
        child: AspectRatio(
          aspectRatio: gallery ? 5 / 6 : (big ? 186 / 220 : 124 / 146),
          child: gallery
              ? ClipRRect(borderRadius: _galleryRadius, child: overlay)
              : OneUiClipSquircle(
                  borderRadius: radius,
                  smoothing: 0.8,
                  child: overlay,
                ),
        ),
      );
    } else {
      // Small cards use the same 2/3 scale in both styles.
      final factor = big ? 1.0 : 2 / 3;
      card = SizedBox(
        width: width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: OneUiClipSquircle(
                borderRadius: radius,
                smoothing: 0.8,
                child: artwork(),
              ),
            ),
            SizedBox(height: 9 * factor),
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: 43 * factor),
              child: _caption(
                titleStyle: theme.textTheme.subheadingEmphasised.copyWith(
                  fontSize: 17 * factor,
                  height: 23 / 17,
                  color: theme.colorScheme.onSurface,
                ),
                subtitleStyle: theme.textTheme.body.copyWith(
                  fontSize: 14 * factor,
                  height: 18 / 14,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                gap: 2 * factor,
                alignment: CrossAxisAlignment.start,
                largeText: largeText,
              ),
            ),
          ],
        ),
      );
    }
    if (onTap != null) {
      return OneUiTappable(
        shape: shape,
        onTap: onTap,
        semanticsLabel: semanticsLabel,
        child: semanticsLabel == null ? card : ExcludeSemantics(child: card),
      );
    }
    if (semanticsLabel != null) {
      return Semantics(
        label: semanticsLabel,
        excludeSemantics: true,
        child: card,
      );
    }
    return card;
  }

  TextStyle _captionTitleStyle(
    BuildContext context,
    OneUiThemeData theme,
    bool big,
    bool gallery,
  ) {
    final factor = big ? 1.0 : 2 / 3;
    final collection = style == OneUiAlbumCardStyle.galleryCollection;
    final titleStyle = theme.textTheme.subheadingEmphasised.copyWith(
      fontSize: gallery ? 13 : 16 * factor,
      // The One UI 9 grid uses OneUiRobotoMedium for all album titles.
      // The stacked preview changes the background, not the typeface.
      fontWeight: gallery ? FontWeight.w500 : null,
      height: gallery ? 18 / 13 : 1.25,
      color: collection ? theme.colorScheme.onSurface : OneUiColors.white,
    );
    return gallery
        ? OneUiTheme.withDeviceContrast(context, titleStyle, text: title)
        : titleStyle;
  }

  Widget _modernCaption(
    TextStyle titleStyle,
    OneUiThemeData theme,
    bool big,
    bool gallery,
    bool largeText,
    Widget? cachedBlur,
  ) {
    final factor = big ? 1.0 : 2 / 3;
    final inset = gallery ? 6.0 : 8 * factor;
    final collection = style == OneUiAlbumCardStyle.galleryCollection;
    const shade = BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x00000000), Color(0xCC000000)],
      ),
    );
    final padding = EdgeInsets.fromLTRB(
      inset,
      0,
      inset,
      gallery ? 6 : 6 * factor,
    );
    // S25 Gallery insets the caption by 6 dp and uses a 100 px two-line
    // title area at 3 px/dp. Larger fonts can grow upward into the cover.
    final labels = SizedBox(
      width: double.infinity,
      child: _caption(
        titleStyle: titleStyle,
        alignTitle:
            gallery &&
            !largeText &&
            OneUiTypography.usesNarrowHangul(titleStyle, text: title),
        subtitleStyle: theme.textTheme.body.copyWith(
          fontSize: gallery ? 10 : 12 * factor,
          height: gallery ? 14 / 10 : 4 / 3,
          color: collection
              ? theme.colorScheme.onSurfaceVariant
              : OneUiColors.white,
        ),
        gap: gallery ? 4 / 3 : 3 * factor,
        alignment: CrossAxisAlignment.center,
        largeText: largeText,
      ),
    );
    final minimum = big ? 71.0 : 47.0;
    if (emptyCover case final placeholder?) {
      // emptyAlbumViewStub is constrained above title_container. Measure
      // the caption first so large text leaves less space for the artwork.
      return Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: minimum,
            child: const DecoratedBox(decoration: shade),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: placeholder),
              Padding(padding: padding, child: labels),
            ],
          ),
        ],
      );
    }
    final caption = Container(
      constraints: BoxConstraints(minHeight: minimum),
      padding: padding,
      alignment: Alignment.bottomCenter,
      decoration: collection ? null : shade,
      child: labels,
    );
    if (collection || !theme.blurEnabled) return caption;
    if (cachedBlur != null) {
      return Stack(
        children: [
          Positioned.fill(child: cachedBlur),
          caption,
        ],
      );
    }
    // Gallery captions use a lighter blur than modern covers.
    final sigma = gallery ? _gallerySigma : (big ? 23.25 : 15.5);
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: gallery
            ? CustomPaint(painter: const _CaptionFade(), child: caption)
            : caption,
      ),
    );
  }

  Widget _caption({
    required TextStyle titleStyle,
    required TextStyle subtitleStyle,
    required double gap,
    required CrossAxisAlignment alignment,
    required bool largeText,
    bool alignTitle = false,
  }) {
    final heading = Text(
      title,
      style: titleStyle,
      textAlign: alignment == CrossAxisAlignment.center
          ? TextAlign.center
          : TextAlign.start,
      maxLines: largeText ? 2 : 1,
      overflow: TextOverflow.ellipsis,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment,
      children: [
        if (alignTitle) PixelAlignedLabel.center(child: heading) else heading,
        if (subtitle != null) ...[
          SizedBox(height: gap),
          Text(
            subtitle!,
            style: subtitleStyle,
            textAlign: alignment == CrossAxisAlignment.center
                ? TextAlign.center
                : TextAlign.start,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }
}

// Mask the live filtered layer before painting the caption.
class _CaptionFade extends CustomPainter {
  const _CaptionFade();

  static const _fade = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x00000000), Color(0x20000000), Color(0xFF000000)],
    stops: [0, .18, .8],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = _fade.createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(_CaptionFade oldDelegate) => false;
}

// Only the caption strip needs a texture. One pixel per logical pixel is
// sufficient for a 7dp blur. The full-resolution cover and text stay sharp.
class _GalleryCaptionBlur extends StatefulWidget {
  const _GalleryCaptionBlur({
    required this.photo,
    required this.background,
    required this.coverSize,
    required this.size,
  });

  final ui.Image photo;
  final Color background;
  final Size coverSize;
  final Size size;

  @override
  State<_GalleryCaptionBlur> createState() => _GalleryCaptionBlurState();
}

class _GalleryCaptionBlurState extends State<_GalleryCaptionBlur> {
  ui.Image? _strip;

  @override
  void didUpdateWidget(_GalleryCaptionBlur oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.photo != oldWidget.photo ||
        widget.background != oldWidget.background ||
        widget.coverSize != oldWidget.coverSize ||
        widget.size != oldWidget.size) {
      _strip?.dispose();
      _strip = null;
    }
  }

  @override
  void dispose() {
    _strip?.dispose();
    super.dispose();
  }

  ui.Image _renderStrip() {
    const sigma = OneUiAlbumCard._gallerySigma;
    final bounds = Offset.zero & widget.size;
    final cover = Alignment.bottomCenter.inscribe(widget.coverSize, bounds);
    // Sample past the caption and around the bottom corners so the blur
    // contains the same photo crop and surrounding color as the card.
    final padded = bounds.inflate(3 * sigma);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.saveLayer(
      padded,
      Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
    );
    canvas.drawRect(padded, Paint()..color = widget.background);
    canvas.clipRRect(OneUiAlbumCard._galleryRadius.toRRect(cover));
    paintImage(
      canvas: canvas,
      rect: cover,
      image: widget.photo,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
    );
    canvas.restore();
    const _CaptionFade().paint(canvas, widget.size);
    final picture = recorder.endRecording();
    try {
      return picture.toImageSync(bounds.width.ceil(), bounds.height.ceil());
    } finally {
      picture.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.size.isEmpty) return const SizedBox.shrink();
    return RawImage(
      image: _strip ??= _renderStrip(),
      fit: BoxFit.fill,
      filterQuality: FilterQuality.low,
    );
  }
}
