import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../app/route_motion.dart';

/// Only the glass changes. The popup's text, focus and hit targets stay live.
class PopupBackdrop extends StatusTransitionWidget {
  const PopupBackdrop._({
    required super.animation,
    required this.route,
    required this.sigma,
    required this.live,
  });

  final MotionPopupRoute<dynamic> route;
  final double sigma;
  final Widget live;

  static Widget wrap(BuildContext context, double sigma, Widget live) {
    // Avoid rebuilding an offscreen image on every keyboard animation tick.
    if (kIsWeb ||
        sigma < 8 ||
        MediaQuery.highContrastOf(context) ||
        MediaQuery.viewInsetsOf(context) != EdgeInsets.zero) {
      return live;
    }
    final route = ModalRoute.of(context);
    if (route is! MotionPopupRoute ||
        route.backdropPage == null ||
        route.transitionDuration == Duration.zero) {
      return live;
    }
    return PopupBackdrop._(
      animation: route.animation!,
      route: route,
      sigma: sigma,
      live: live,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!animation.isAnimating) return live;
    // Invalidate for rotation, display scale and appearance changes.
    final media = MediaQuery.of(context);
    return _MovingGlass(
      key: ValueKey((
        media.size,
        media.padding,
        media.devicePixelRatio,
        media.platformBrightness,
        sigma,
      )),
      popup: this,
    );
  }
}

class _MovingGlass extends StatefulWidget {
  const _MovingGlass({required super.key, required this.popup});
  final PopupBackdrop popup;

  @override
  State<_MovingGlass> createState() => _MovingGlassState();
}

class _MovingGlassState extends State<_MovingGlass> {
  ui.Image? _image;
  RenderRepaintBoundary? _page;

  @override
  void initState() {
    super.initState();
    // Read the page only after paint. The first frame still has live blur.
    WidgetsBinding.instance.addPostFrameCallback((_) => _capture());
  }

  void _capture() {
    if (!mounted || !widget.popup.animation.isAnimating) return;
    final source = widget.popup.route.backdropPage;
    if (source == null ||
        !source.isActive ||
        source.navigator != widget.popup.route.navigator ||
        source.animation?.isCompleted != true) {
      return;
    }
    // Never walk up from the trigger: the nearest boundary might be a list
    // tile. If the route does not expose a full page, retain the live filter.
    final page = source.subtreeContext?.findRenderObject();
    final overlay = source.navigator?.overlay?.context.findRenderObject();
    if (page is! RenderRepaintBoundary ||
        !page.attached ||
        !page.hasSize ||
        page.size.isEmpty ||
        overlay is! RenderBox ||
        !overlay.hasSize ||
        page.size != overlay.size ||
        !_canCapture(page)) {
      return;
    }
    try {
      final image = _blurPage(page, widget.popup.sigma);
      setState(() {
        _page = page;
        _image = image;
      });
    } on UnsupportedError {
      // Some embedders cannot rasterize an offscreen scene.
    } on StateError {
      // An unavailable image must not interrupt the route transition.
    }
  }

  static bool _canCapture(RenderObject root) {
    if (root is TextureBox ||
        root is PlatformViewRenderBox ||
        root is RenderDarwinPlatformView) {
      return false;
    }
    var safe = true;
    root.visitChildren((child) {
      if (safe) safe = _canCapture(child);
    });
    return safe;
  }

  static ui.Image _blurPage(RenderRepaintBoundary page, double sigma) {
    // At sigma 24, six samples per standard deviation suffice. Never scale
    // text or icons: only the background is rasterized at this resolution.
    const ratio = .25;
    final source = page.toImageSync(pixelRatio: ratio);
    try {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawImage(
        source,
        Offset.zero,
        Paint()
          ..imageFilter = ui.ImageFilter.blur(
            sigmaX: sigma * ratio,
            sigmaY: sigma * ratio,
            tileMode: ui.TileMode.clamp,
          ),
      );
      final picture = recorder.endRecording();
      try {
        return picture.toImageSync(source.width, source.height);
      } finally {
        picture.dispose();
      }
    } finally {
      source.dispose();
    }
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    if (image == null || !_page!.attached) return widget.popup.live;
    return CustomPaint(
      painter: _GlassPainter(context, _page!, image, widget.popup.route),
    );
  }
}

class _GlassPainter extends CustomPainter {
  _GlassPainter(this.panel, this.page, this.image, this.route)
    : super(repaint: route.animation);

  final BuildContext panel;
  final RenderRepaintBoundary page;
  final ui.Image image;
  final MotionPopupRoute<dynamic> route;

  @override
  void paint(Canvas canvas, Size size) {
    final box = panel.findRenderObject();
    if (box is! RenderBox ||
        !box.attached ||
        !page.attached ||
        page.owner != box.owner) {
      return;
    }
    // The panel moves and scales, but the pixels behind it stay page-aligned.
    final transform = box.getTransformTo(page);
    if (transform.invert() == 0 ||
        !transform.storage.every((v) => v.isFinite)) {
      return;
    }
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.transform(transform.storage);
    final bounds = Offset.zero & page.size;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      bounds,
      Paint()..filterQuality = FilterQuality.low,
    );
    // The source page excludes the popup barrier. Match its animated tint.
    final dim = route.barrierColor;
    if (dim != null && dim.a > 0) {
      final progress = route.barrierCurve.transform(route.animation!.value);
      canvas.drawRect(
        bounds,
        Paint()..color = dim.withValues(alpha: dim.a * progress),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlassPainter oldDelegate) =>
      oldDelegate.image != image || oldDelegate.route != route;
}
