part of 'galaxy_settings_health.dart';

// The fixed illustrations in Discover and Fitness can contain thousands of
// strokes. Keep one raster for the lifetime of a visible list item. Text,
// badges and buttons stay live and scale independently of the illustration.
class _HealthArtwork extends StatefulWidget {
  const _HealthArtwork({required this.painter, this.child});

  final CustomPainter painter;
  final Widget? child;

  @override
  State<_HealthArtwork> createState() => _HealthArtworkState();
}

class _HealthArtworkState extends State<_HealthArtwork> {
  ui.Image? _image;
  (Size, double)? _key;

  @override
  void didUpdateWidget(_HealthArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    final painter = widget.painter;
    final previous = oldWidget.painter;
    if (painter.runtimeType != previous.runtimeType ||
        painter.shouldRepaint(previous)) {
      _key = null;
    }
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  ui.Image _raster(Size size, double density) {
    final key = (size, density);
    if (_key == key && _image != null) return _image!;
    final scale = math.min(density, 1200 / size.longestSide);
    final width = (size.width * scale).ceil();
    final height = (size.height * scale).ceil();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(width / size.width, height / size.height);
    widget.painter.paint(canvas, size);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width, height);
    picture.dispose();
    _image?.dispose();
    _key = key;
    return _image = image;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      if (size.isEmpty) return const SizedBox.shrink();
      final image = RawImage(
        image: _raster(size, MediaQuery.devicePixelRatioOf(context)),
        fit: BoxFit.fill,
        filterQuality: FilterQuality.low,
      );
      if (widget.child == null) return image;
      return Stack(fit: StackFit.expand, children: [image, widget.child!]);
    },
  );
}

// The four six-hour periods are based on the device's local clock. The
// dashboard shows the final frame of the light, even when the list scrolls.
class _HealthBackdrop extends StatefulWidget {
  const _HealthBackdrop({required this.builder});

  final Widget Function(Color top, Color bottom) builder;

  @override
  State<_HealthBackdrop> createState() => _HealthBackdropState();
}

class _HealthBackdropState extends State<_HealthBackdrop>
    with WidgetsBindingObserver {
  // The sky is stationary. Composite it once at logical resolution, keeping
  // one texture per visible dashboard even while the feed moves at 120 Hz.
  ui.Image? _sky;
  (Size, int, bool)? _skyKey;

  ui.Image _texture(Size size, bool dark, Gradient base, Gradient light) {
    final key = (size, _period, dark);
    if (_skyKey == key && _sky != null) return _sky!;
    final width = size.width.ceil().clamp(1, 1024);
    final height = size.height.ceil().clamp(1, 1024);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(width / size.width, height / size.height);
    final bounds = Offset.zero & size;
    for (final effect in [base, light]) {
      canvas.drawRect(bounds, Paint()..shader = effect.createShader(bounds));
    }
    final picture = recorder.endRecording();
    final texture = picture.toImageSync(width, height);
    picture.dispose();
    _sky?.dispose();
    _sky = texture;
    _skyKey = key;
    return texture;
  }

  Timer? _boundary;
  late int _period;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _schedule();
  }

  void _schedule() {
    final now = WidgetsBinding.instance.samplingClock.now().toLocal();
    _period = now.hour ~/ 6;
    final next = DateTime(now.year, now.month, now.day, (_period + 1) * 6);
    _boundary?.cancel();
    _boundary = Timer(next.difference(now), () => setState(_schedule));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(_schedule);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _boundary?.cancel();
    _sky?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    if (MediaQuery.highContrastOf(context)) {
      return ColoredBox(
        color: theme.colorScheme.background,
        child: widget.builder(
          theme.colorScheme.background,
          theme.colorScheme.background,
        ),
      );
    }
    final dark = theme.isDark;
    final (start, end, light) = switch ((_period, dark)) {
      (0, true) => (0xff0d0c28, 0xff5e264c, 0xffa4830c),
      (0, false) => (0xffd2d2ff, 0xffffddf4, 0xffffec8e),
      (1, true) => (0xff0f3b5b, 0xff18232c, 0xff7e5e1c),
      (1, false) => (0xffd6f5ff, 0xffd6f5ff, 0xffffec8e),
      (2, true) => (0xff2d3836, 0xff13221c, 0xff936912),
      (2, false) => (0xfff3eebd, 0xffd6f5ff, 0xffffec8e),
      (_, true) => (0xff0d264c, 0xff2a1d0b, 0xff974f04),
      (_, false) => (0xffbfd9ff, 0xffffe09e, 0xfffec375),
    };
    // The night glow remains visible behind the dock even at the end
    // of the feed. Use the same warm stop for its lower fade.
    final bottom = _period == 0 && dark
        ? Color.lerp(Color(end), Color(light), .075)!
        : Color(end);
    final child = widget.builder(Color(start), bottom);
    final base = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(start), Color(end), Color(end)],
      stops: [0, _period == 2 ? .65 : 1, 1],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        if (size.isEmpty) return child;
        final x = size.width / 2;
        final y = size.height / 2;
        final (center, radius, opacity) = switch (_period) {
          0 when dark => (Offset(x - 4, size.height - 1), 265.0, .2),
          0 => (Offset(x - 6, size.height + 14), 292.0, .9),
          1 => (Offset(35.5, y - 10), 239.0, .9),
          2 => (Offset(x + (dark ? 4 : 6), dark ? -2 : 19), 225.7, .9),
          _ => (Offset(x + 1, y + 93), 212.4, .72),
        };
        final stops = dark
            ? const [0.0, .22, .45, .72, 1.0]
            : _period == 0
            ? const [0.0, .2, .4, .7, 1.0]
            : const [.045, .272, .5, .75, 1.0];
        final glow = RadialGradient(
          center: Alignment(center.dx / x - 1, center.dy / y - 1),
          radius: radius / size.shortestSide,
          stops: stops,
          colors: [
            for (final strength in const [1.0, .8, .6, .3, 0.0])
              Color(light).withValues(alpha: opacity * strength),
          ],
        );

        return Stack(
          fit: StackFit.expand,
          children: [
            RawImage(
              image: _texture(size, dark, base, glow),
              fit: BoxFit.fill,
              filterQuality: FilterQuality.low,
            ),
            child,
          ],
        );
      },
    );
  }
}
