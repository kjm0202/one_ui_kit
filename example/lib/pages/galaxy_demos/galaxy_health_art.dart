part of 'galaxy_settings_health.dart';

// The Health home header is a 146 × 20 dp graphic. Its lettering has a
// fixed baseline and tracking, independent of the user's text scale.
class _HealthWordmark extends CustomPainter {
  const _HealthWordmark(this.color);

  final Color color;

  static const _letters = {
    'S':
        'M0.2 38.5 L6.7 33.2 C8.6 36.5 12 38.5 15.5 38.5'
        'C18.7 38.5 21.5 36.8 21.5 33.9 C21.5 31 19.5 29.4 13.4 27.6'
        'C5.9 25.4 2.1 22.5 2.1 16.7 C2.1 10.1 7.3 5 15.1 5'
        'C20.2 5 25 6.9 28.2 10.8 L22.5 15.3 Q19.3 11.6 15.1 11.6'
        'C11.7 11.6 9.7 13.5 9.7 16 C9.7 18.3 11.3 19.6 17.4 21.5'
        'C25.2 23.8 29.1 27.1 29.1 33.2 C29.1 40.5 23.4 45.5 15.4 45.5'
        'Q6 45.5 0.2 38.5 Z',
    'a':
        'M26.1 13.4 H33.4 V45 H26.1 V40.9 Q22.3 45.6 15.5 45.6'
        'C7 45.6 0.4 38.6 0.4 29.2 C0.4 19.7 7 12.8 15.6 12.8'
        'Q22.1 12.8 26.1 17.2 Z'
        'M26.5 29.2 C26.5 23.9 22.6 19.4 17 19.4'
        'C11.5 19.4 7.4 23.9 7.4 29.2 C7.4 34.5 11.5 39 17 39'
        'C22.6 39 26.5 34.5 26.5 29.2 Z',
    'm':
        'M0 13.4 H7 V17 Q10.7 12.8 16.7 12.8 Q22.9 12.8 26.3 18.1'
        'Q30.1 12.8 37 12.8 C45.1 12.8 49.6 18.1 49.6 26.1 V45 H42.1 V26.7'
        'C42.1 21.8 39.5 19.1 35.5 19.1 C31.4 19.1 28.3 22 28.3 27 V45'
        'H20.9 V26.7 C20.9 21.8 18.5 19.1 14.4 19.1'
        'C10.3 19.1 7.1 22 7.1 27 V45 H0 Z',
    's':
        'M-0.3 38.1 L6.3 34.8 Q9.2 39.3 14.1 39.3'
        'C17.2 39.3 19.3 37.9 19.3 35.8 C19.3 33.7 17.1 33 12.9 32.1'
        'C5.8 30.8 0.9 28.7 0.9 22.4 C0.9 16.9 6.2 12.7 13.3 12.7'
        'Q22.1 12.7 26.1 19.4 L19.8 22.2 Q17.7 18.8 13.2 18.8'
        'C10.2 18.8 8.3 20 8.3 22.2 C8.3 24 10.8 24.9 15.5 25.8'
        'C22.1 27.2 26.4 29.6 26.4 35.4 C26.4 41.7 20.7 45.7 13.7 45.7'
        'Q3.9 45.7 -0.3 38.1 Z',
    'u':
        'M0.4 13.4 H7.8 V31 C7.8 36 10 39.3 14.5 39.3'
        'C19 39.3 21.6 35.9 21.6 31 V13.4 H28.9 V45 H21.6 V41.2'
        'Q18.6 45.6 12.5 45.6 C4.7 45.6 0.4 40.3 0.4 32 Z',
    'n':
        'M0.4 13.4 H7.6 V17.3 Q11.1 12.8 17.1 12.8'
        'C24.9 12.8 29.6 18.1 29.6 26.1 V45 H22.2 V27.3'
        'C22.2 22.2 19.7 19.1 15.3 19.1 C10.9 19.1 7.6 22.2 7.6 27.3 V45'
        'H0.4 Z',
    'g':
        'M25.6 13.4 H32.9 V43.6 C32.9 54.1 26.5 60 16.4 60'
        'Q5.3 60 0.4 51.2 L6.8 47.5 Q10.1 53.5 16.4 53.5'
        'C22.4 53.5 25.6 49.8 25.6 43.8 V40.9 Q21.5 45.6 15.1 45.6'
        'C6.5 45.6 -0.2 38.4 -0.2 29.2 C-0.2 19.8 6.5 12.8 15.1 12.8'
        'Q21.8 12.8 25.6 17.5 Z'
        'M26 29.2 C26 23.7 21.9 19.4 16.4 19.4 C11 19.4 7 23.7 7 29.2'
        'C7 34.7 11.1 39 16.4 39 C21.8 39 26 34.7 26 29.2 Z',
    'H': 'M0.5 5.6 H7.9 V21.7 H23 V5.6 H30.3 V45 H23 V28.8 H7.9 V45 H0.5 Z',
    'e':
        'M32.3 31.8 H6.7 Q8.6 39.2 16.6 39.2 Q22.2 39.2 25 33.7 L31.1 37.1'
        'Q26.2 45.6 16.4 45.6 C6.7 45.6 -0.2 38.7 -0.2 29.3'
        'C-0.2 19.7 6.9 12.8 16.1 12.8 C26.1 12.8 32.9 19.9 32.3 31.8 Z'
        'M7.2 25.7 H25 Q23.2 19.3 16.1 19.3 Q9.2 19.3 7.2 25.7 Z',
    'l': 'M0 5 H7.2 V45 H0 Z',
    't':
        'M5.7 8.5 L13 3.6 V13.4 H19.4 V19.9 H13 V33'
        'C13 37.2 14.6 38.2 19.4 38.2 V45 H16.7 Q5.7 45 5.7 33.6 V19.9 H0.2'
        'V13.4 H5.7 Z',
    'h':
        'M0 5 H7.2 V17.2 Q10.7 12.8 16.8 12.8'
        'C24.5 12.8 29.2 18.1 29.2 26.1 V45 H21.7 V27.3'
        'C21.7 22.2 19.3 19.1 14.9 19.1 C10.5 19.1 7.2 22.2 7.2 27.3 V45 H0'
        'Z',
  };

  static final _outline = _buildOutline();

  static Path _buildOutline() {
    const letters = 'SamsungHealth';
    const starts = <double>[
      0,
      32,
      70,
      122,
      151,
      184,
      217,
      267,
      301,
      335.6,
      373,
      383,
      406,
    ];
    final outline = Path()..fillType = PathFillType.evenOdd;
    for (var i = 0; i < letters.length; i++) {
      outline.addPath(
        parseOneUiSvgPath(_letters[letters[i]]!),
        Offset(starts[i], 0),
      );
    }
    return outline;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 438, size.height / 60);
    canvas.drawPath(_outline, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HealthWordmark oldDelegate) => color != oldDelegate.color;
}

// Decorative illustrations are drawn locally. Each tile uses the top-right
// 96 logical pixels, leaving the rest of its surface free for text.
enum _HealthArt {
  digestion,
  energy,
  sleep,
  food,
  heart,
  cycle,
  meds,
  records,
  hearing,
  vitals,
  training,
  mood,
  breath,
  meditation,
  more,
}

final _roundedHeart = Path()
  ..moveTo(0, -30)
  ..cubicTo(25, -60, 65, -23, 41, 5)
  ..lineTo(9, 39)
  ..quadraticBezierTo(0, 47, -9, 39)
  ..lineTo(-41, 5)
  ..cubicTo(-65, -23, -25, -60, 0, -30);

// Bounds of the image layer in the favorites tile, independent of card width.
// Each SeslRecoilDrawable bitmap here has autoMirrored=true. The energy
// ImageView uses end gravity but does not mirror home_m_energy_score.
class _FavoriteArtwork extends StatelessWidget {
  const _FavoriteArtwork(this.art);

  final _HealthArt art;

  @override
  Widget build(BuildContext context) {
    final frame = switch (art) {
      _HealthArt.energy => const Size(94, 90),
      _HealthArt.food => const Size(62, 80),
      _HealthArt.cycle => const Size(80, 90),
      _HealthArt.records => const Size(68, 92),
      _HealthArt.hearing => const Size(112, 96),
      _HealthArt.training => const Size(92, 130),
      _ => null,
    };
    if (frame == null) return CustomPaint(painter: _HealthPainter(art));
    final layer = SizedBox.fromSize(
      size: frame,
      child: ClipRect(
        child: CustomPaint(painter: _HealthPainter(art, tileLayer: true)),
      ),
    );
    Widget image =
        art != _HealthArt.energy &&
            Directionality.of(context) == TextDirection.rtl
        ? Transform.flip(flipX: true, child: layer)
        : layer;
    // bj (food) applies alpha to its view and f3t (records) to the drawable.
    // _DashboardTile already composites the corresponding base color at 80%.
    if (art == _HealthArt.food || art == _HealthArt.records) {
      image = Opacity(opacity: .8, child: image);
    }
    return Align(alignment: AlignmentDirectional.topEnd, child: image);
  }
}

class _HealthPainter extends CustomPainter {
  const _HealthPainter(this.art, {this.tileLayer = false});
  final _HealthArt art;
  final bool tileLayer;

  @override
  void paint(Canvas canvas, Size size) {
    final brush = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void line(double x, double y, double u, double v, int color, double width) {
      brush
        ..style = PaintingStyle.stroke
        ..shader = null
        ..color = Color(color)
        ..strokeWidth = width;
      canvas.drawLine(Offset(x, y), Offset(u, v), brush);
    }

    void orb(double x, double y, double radius, int light, int shadow) {
      final rect = Rect.fromCircle(center: Offset(x, y), radius: radius);
      brush
        ..style = PaintingStyle.fill
        ..shader = RadialGradient(
          center: const Alignment(-.44, -.55),
          radius: .88,
          colors: [Color(light), Color(shadow)],
        ).createShader(rect);
      canvas.drawOval(rect, brush);
    }

    void disk(double x, double y, double radius, int color) {
      brush
        ..style = PaintingStyle.fill
        ..shader = null
        ..color = Color(color);
      canvas.drawCircle(Offset(x, y), radius, brush);
    }

    final wide = size.width > 220;
    canvas.save();
    if (tileLayer) {
      canvas.translate(size.width - 96, 0);
    } else {
      if (size.width == 60) canvas.translate(14, 2);
      canvas.translate((size.width - 96).clamp(0, double.infinity), 0);
      if (size.width < 96) canvas.scale(size.width / 96);
    }
    switch (art) {
      case _HealthArt.digestion:
        for (final (x, y) in const [(13.0, 61.0), (81.0, 23.0), (83.0, 75.0)]) {
          canvas.save();
          canvas.translate(x, y);
          canvas.rotate(x < 50 ? -.14 : .1);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(-11, -13, 22, 26),
              const Radius.circular(4),
            ),
            Paint()..color = const Color(0xfff5f1f0),
          );
          for (final dy in [-7.0, 0.0, 7.0]) {
            disk(-6, dy, 1.5, 0xffe7b993);
            line(-2, dy, 6, dy, 0xffd7dfeb, 2);
          }
          canvas.restore();
        }
        final fold = Path()
          ..moveTo(35, 31)
          ..cubicTo(40, 48, 60, 30, 61, 42)
          ..cubicTo(62, 51, 31, 35, 31, 46)
          ..cubicTo(31, 55, 59, 44, 61, 53)
          ..cubicTo(62, 62, 35, 47, 34, 57)
          ..cubicTo(33, 63, 48, 58, 48, 66);
        for (final (width, tint, lift) in const [
          (8.0, 0xffde7049, 1.0),
          (6.6, 0xfff8825d, 0.0),
          (4.1, 0xffffa579, -.7),
          (1.3, 0xffffb085, -1.4),
        ]) {
          brush
            ..shader = null
            ..color = Color(tint)
            ..style = PaintingStyle.stroke
            ..strokeWidth = width;
          canvas.drawPath(fold.shift(Offset(0, lift)), brush);
        }
        final gut = Path()
          ..moveTo(45, 88)
          ..cubicTo(45, 59, 71, 85, 73, 56)
          ..cubicTo(75, 34, 68, 10, 64, 23)
          ..cubicTo(56, 35, 36, 28, 28, 19)
          ..cubicTo(21, 10, 17, 36, 19, 48)
          ..quadraticBezierTo(19, 61, 27, 64);
        final outline = gut.computeMetrics().first;
        for (var t = 0.0; t < outline.length; t += t < 14 ? 3 : 7.6) {
          final center = outline.getTangentForOffset(t)!.position;
          final radius = (1.8 + t * .37).clamp(1.8, 7.2);
          final cell = Rect.fromCircle(center: center, radius: radius);
          const grad = RadialGradient(
            center: Alignment(-.20, -.26),
            radius: .64,
            colors: [Color(0xffffbc94), Color(0xffffa37a), Color(0xffee876b)],
            stops: [0, .64, 1],
          );
          canvas.drawOval(cell, Paint()..shader = grad.createShader(cell));
          if (radius > 5) {
            _glow(
              canvas,
              Rect.fromCenter(
                center: center + const Offset(2, -4),
                width: 7,
                height: 5,
              ),
              0xe6ffffff,
            );
            _glow(
              canvas,
              Rect.fromCenter(
                center: center + const Offset(-5, 1),
                width: 3,
                height: 6,
              ),
              0x99fff1db,
            );
          }
        }
        line(27, 65, 31, 72, 0xffffae95, 2);
      case _HealthArt.energy:
        final flame = Path()
          ..moveTo(45.5, -4)
          ..cubicTo(47.5, 16, 68.75, 19, 68.4, 40)
          ..cubicTo(68.25, 45, 71, 45.5, 71.5, 42.5)
          ..cubicTo(72, 40, 74.5, 40.5, 75, 43)
          ..quadraticBezierTo(76, 46, 76, 52)
          ..cubicTo(76, 72, 61.5, 87, 41.5, 87)
          ..cubicTo(22, 87, 6, 72, 6, 52)
          ..cubicTo(6, 41, 10, 31, 16, 25.25)
          ..quadraticBezierTo(17.5, 24, 16.75, 27)
          ..cubicTo(12.5, 40.75, 29.75, 39, 26.25, 28)
          ..cubicTo(21.5, 13, 26, 5, 45.5, -4)
          ..close();
        // A warm core fades into the blue rim and the fold below the tip.
        brush.shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xffbefe00),
            Color(0xff9ade1f),
            Color(0xffbdc622),
            Color(0xffedb609),
            Color(0xfffaa60e),
            Color(0xfff48a32),
            Color(0xffed7248),
            Color(0xffa4edff),
          ],
          stops: [0, .3, .46, .6, .7, .82, .9, 1],
        ).createShader(const Rect.fromLTRB(6, 6, 76, 87));
        canvas.drawPath(flame, brush);
        canvas.save();
        canvas.clipPath(flame);
        final rim = Rect.fromCircle(center: const Offset(38, 52), radius: 44);
        brush.shader = const RadialGradient(
          colors: [
            Color(0x002b8def),
            Color(0x0a2b8def),
            Color(0x662b8def),
            Color(0xba388dfb),
            Color(0xe84baaff),
            Color(0xff44a8ff),
          ],
          stops: [.2, .42, .61, .75, .84, 1],
        ).createShader(rim);
        canvas.drawRect(const Rect.fromLTWH(0, -4, 80, 92), brush);
        _glow(canvas, const Rect.fromLTWH(2, 10, 38, 38), 0xff429fff);
        _glow(canvas, const Rect.fromLTWH(-9, 12, 32, 89), 0xff67cdff);
        _glow(canvas, const Rect.fromLTWH(15, -6, 33, 49), 0x809aeaff);
        _glow(canvas, const Rect.fromLTWH(-11, 62, 50, 42), 0xde89daff);
        canvas.restore();
        final spark = Path()
          ..moveTo(0, .5)
          ..cubicTo(6, 7, -1, 6, 1.25, 11)
          ..quadraticBezierTo(1.5, 13, 0, 11.5)
          ..cubicTo(-5, 5.5, 1, 6, -.75, 1)
          ..quadraticBezierTo(-1, -.5, 0, .5);
        brush.shader = const LinearGradient(
          colors: [Color(0xff5db4ff), Color(0xff449ffc)],
        ).createShader(spark.getBounds());
        for (final (x, y, scale) in const [
          (18.0, 5.0, 1.0),
          (74.75, 19.0, -1.15),
        ]) {
          canvas.save();
          canvas.translate(x, y);
          canvas.scale(scale, scale.abs());
          canvas.drawPath(spark, brush);
          canvas.restore();
        }
      case _HealthArt.sleep:
        canvas.translate(96 - size.width, 0);
        _nightSky(canvas, size, coaching: false);
      case _HealthArt.food:
        canvas.translate(wide ? 18 : 71, 5);
        canvas.rotate(.52);
        // Let the cut edge run into the top of the tile.
        final slice = Rect.fromCircle(center: Offset.zero, radius: 69);
        final pulp = Path();
        for (final (inset, color) in const [
          (0.0, 0xffd1660d),
          (5.0, 0xffea7703),
          (10.0, 0xfff5b333),
          (14.0, 0xffefb958),
        ]) {
          canvas.drawArc(
            slice.deflate(inset),
            -1.58,
            3.14,
            true,
            Paint()..color = Color(color),
          );
        }
        for (var i = 0; i < 5; i++) {
          final angle = 1.55 - .59 * (i + 1);
          pulp
            ..moveTo(0, 2)
            ..arcTo(slice.deflate(17), angle, .565, false)
            ..close();
        }
        canvas.drawPath(
          pulp,
          Paint()
            ..shader = const RadialGradient(
              colors: [Color(0xffffba29), Color(0xffed7e08), Color(0xffc8450c)],
            ).createShader(slice),
        );
        canvas.save();
        canvas.clipPath(pulp);
        _grain(canvas, const Rect.fromLTWH(-2, -32, 72, 110), 560, [
          0x29ffff98,
          0x44c83f0b,
          0x36ffdb62,
        ], .86);
        canvas.restore();
        final edge = Path()
          ..moveTo(0, 0)
          ..arcTo(slice, -1.58, 3.14, false)
          ..close();
        canvas.clipPath(edge);
        canvas.drawRect(
          slice,
          Paint()
            ..shader = const RadialGradient(
              colors: [Color(0x77ffc049), Color(0x10ba5c00), Color(0x66852f00)],
              stops: [0, .76, 1],
            ).createShader(slice),
        );

      case _HealthArt.heart:
        const center = Offset(52, 32);
        for (final radius in [53.0, 40.0]) {
          final bounds = Rect.fromCircle(center: center, radius: radius);
          canvas.drawOval(
            bounds,
            Paint()
              ..shader = const LinearGradient(
                colors: [Color(0x44e82bdd), Color(0x44ffa5ff)],
              ).createShader(bounds),
          );
          canvas.drawOval(
            bounds,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = .8
              ..color = const Color(0x44ffcaff),
          );
        }
        final gem = Rect.fromCircle(center: center, radius: 27.5);
        canvas.drawOval(
          gem,
          Paint()
            ..shader = const RadialGradient(
              colors: [Color(0xffde2cdd), Color(0xffee4be4), Color(0xffcd22c2)],
              stops: [.25, .84, 1],
            ).createShader(gem),
        );
        _glow(canvas, const Rect.fromLTWH(34, 15, 38, 35), 0x66800088);
        canvas.translate(52, 32);
        canvas.scale(.25);
        canvas.drawPath(
          _roundedHeart,
          Paint()..color = const Color(0xffeb78df),
        );
      case _HealthArt.cycle:
        canvas.translate(62, 39);
        for (var i = 0; i < 6; i++) {
          final petal = Rect.fromCircle(
            center: const Offset(0, -27),
            radius: 17,
          );
          canvas.drawOval(
            petal,
            Paint()
              ..shader = const RadialGradient(
                colors: [
                  Color(0xffff49ab),
                  Color(0xffea117b),
                  Color(0xffc90d66),
                ],
                stops: [0, .73, 1],
              ).createShader(petal),
          );
          _glow(canvas, const Rect.fromLTWH(-16, -41, 19, 17), 0x77ffb1da);
          canvas.rotate(1.0472);
        }
        disk(0, 0, 21, 0xffef2283);
        _glow(canvas, const Rect.fromLTWH(-37, -36, 74, 72), 0xffff42a6);
        _glow(canvas, const Rect.fromLTWH(-30, -27, 54, 48), 0xaaff4bb8);
      case _HealthArt.meds:
        orb(99, 27, 16, 0xff86ff33, 0xff2c9200);
        orb(62, 54, 22, 0xff86ff33, 0xff197500);
        orb(64, 52, 19, 0xff208a0b, 0xff64d80d);
        line(49, 41, 75, 67, 0xff388c0e, 5);
        line(48, 43, 74, 69, 0xff68cd1e, 2);
      case _HealthArt.records:
        for (final (x, y) in const [
          (36.0, 51.0),
          (88.0, -10.0),
          (102.0, 72.0),
        ]) {
          line(74, 40, x, y, 0xff607789, 4);
          orb(x, y, 8, 0xff819bb0, 0xff527085);
        }
        orb(74, 40, 13, 0xff819bb0, 0xff527085);
      case _HealthArt.hearing:
        for (final radius in [48.0, 30.0, 13.0]) {
          orb(35, 40, radius, 0x44864727, 0x11e9b393);
        }
        for (final (i, h) in [3.0, 8.0, 14.0, 22.0, 34.0, 22.0].indexed) {
          line(36 + i * 11, 40 - h, 36 + i * 11, 40 + h, 0xaa814525, 4);
        }
      case _HealthArt.vitals:
        canvas.translate(wide ? 12 : 69, 20);
        for (final radius in [60.0, 44.0, 28.0]) {
          final face = Rect.fromCircle(center: Offset.zero, radius: radius);
          canvas.drawOval(
            face,
            Paint()
              ..shader = const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xff009cc1),
                  Color(0xff08c5ef),
                  Color(0xff44deff),
                ],
              ).createShader(face),
          );
          canvas.drawArc(
            face,
            -2.55,
            3.33,
            true,
            Paint()
              ..shader = const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x000292b9),
                  Color(0x99008aca),
                  Color(0xff007398),
                ],
              ).createShader(face),
          );
          canvas.drawOval(
            face,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = .8
              ..color = const Color(0x5093faff),
          );
        }
        canvas.drawLine(
          Offset.zero,
          const Offset(42, 42),
          Paint()
            ..color = const Color(0x89c7ffff)
            ..strokeWidth = 1,
        );
        _glow(canvas, const Rect.fromLTWH(-32, -25, 60, 57), 0x7763ecff);
        for (final (x, y) in const [
          (-42.0, 30.0),
          (9.0, 51.0),
          (-7.0, 35.0),
          (16.0, 32.0),
          (-1.0, 15.0),
        ]) {
          disk(x + .25, y + .8, 3.1, 0x330450a4);
          orb(x, y, 2.9, 0xffeaffff, 0xff006fc0);
          disk(x - .85, y - 1, .92, 0xaae3faff);
        }
      case _HealthArt.training:
        canvas.translate(wide ? 42 : 84, 46);
        for (final r in [85.0, 63.0, 51.0]) {
          disk(0, 0, r, 0x1a003973);
          canvas.drawCircle(
            Offset.zero,
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..color = const Color(0x22bbf3ff),
          );
        }
        final dial = Rect.fromCircle(center: Offset.zero, radius: 30);
        canvas.drawArc(
          dial,
          -3.94,
          5.6,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 16
            ..strokeCap = StrokeCap.round
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xff56b6ff), Color(0xff1579ee), Color(0xff50a3ff)],
            ).createShader(dial),
        );
        line(0, 0, 15, -14, 0xff0d426c, 3);
        disk(0, 0, 5, 0xff0d426c);
      case _HealthArt.mood:
        final base = RRect.fromRectAndRadius(
          const Rect.fromLTWH(7, 54, 82, 26),
          const Radius.circular(14),
        );
        canvas.drawRRect(
          base,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xffffc39f), Color(0xffd55922), Color(0xffffa07b)],
            ).createShader(base.outerRect),
        );
        for (final (x, y) in const [(15.0, 36.0), (22.0, 21.0)]) {
          final bowl = Path()
            ..moveTo(x, y + 6)
            ..quadraticBezierTo(x, y - 8, x + 11, y)
            ..quadraticBezierTo(48, y + 11, 85 - x, y)
            ..quadraticBezierTo(96 - x, y - 8, 96 - x, y + 6)
            ..cubicTo(96 - x, y + 45, x, y + 45, x, y + 6);
          final tint = size.width == 60 ? 0xffbb450a : 0xffe96847;
          canvas.drawPath(
            bowl,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xffffbe92),
                  Color(tint),
                  Color(tint),
                  const Color(0xffffa271),
                ],
                stops: const [0, .31, .53, 1],
              ).createShader(bowl.getBounds()),
          );
          canvas.drawPath(
            Path()
              ..moveTo(x + 7, y + 4)
              ..quadraticBezierTo(48, y + 18, 89 - x, y + 4),
            Paint()
              ..color = Color(size.width == 60 ? 0xffee9152 : 0xffffb99a)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 13
              ..strokeCap = StrokeCap.round,
          );
        }
      case _HealthArt.breath:
        orb(48, 48, 39, 0xffc1bafc, 0xff8274cb);
        orb(39, 43, 21, 0xff705bbc, 0x99604ab6);
        orb(55, 54, 29, 0x996754b2, 0x998377cc);
      case _HealthArt.meditation:
        final lotus = Path()
          ..moveTo(20, 63)
          ..quadraticBezierTo(46, 91, 76, 59);
        canvas.drawPath(
          lotus,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 21
            ..strokeCap = StrokeCap.round
            ..shader = const LinearGradient(
              colors: [Color(0xff62c39d), Color(0xff2d9972), Color(0xff56b58d)],
            ).createShader(const Rect.fromLTWH(10, 40, 76, 38)),
        );
        for (final (y, r) in const [(47.0, 20.0), (25.0, 13.0)]) {
          final oval = Rect.fromCenter(
            center: Offset(48, y),
            width: r * 2,
            height: r * 1.47,
          );
          canvas.drawOval(
            oval,
            Paint()
              ..shader = const RadialGradient(
                center: Alignment(-.46, -.66),
                radius: .95,
                colors: [
                  Color(0xff93dab5),
                  Color(0xff3cab80),
                  Color(0xff2d9168),
                ],
              ).createShader(oval),
          );
        }
      case _HealthArt.more:
        for (final y in [31.0, 48.0, 65.0]) {
          disk(22, y, 4, 0xffaaaab0);
          line(36, y, 75, y, 0xffaaaab0, 6);
        }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HealthPainter oldDelegate) =>
      art != oldDelegate.art || tileLayer != oldDelegate.tileLayer;
}

// Deterministic grain keeps small highlights in place while scrolling.
// Batch the specks into paths rather than issuing a draw per point.
void _grain(
  Canvas canvas,
  Rect area,
  int count,
  List<int> colors,
  double radius,
) {
  var seed = 47;
  double sample() {
    seed = (seed * 16807) % 2147483647;
    return seed / 2147483647;
  }

  final ink = Paint();
  for (final tint in colors) {
    final dots = Path();
    for (var i = 0; i < count; i++) {
      final p = Offset(
        area.left + sample() * area.width,
        area.top + sample() * area.height,
      );
      dots.addOval(
        Rect.fromCircle(center: p, radius: radius * (.42 + .58 * sample())),
      );
    }
    canvas.drawPath(dots, ink..color = Color(tint));
  }
}

void _glow(Canvas canvas, Rect oval, int tint) {
  final color = Color(tint);
  canvas.save();
  canvas.translate(oval.center.dx, oval.center.dy);
  canvas.scale(oval.width / 2, oval.height / 2);
  const bounds = Rect.fromLTRB(-1, -1, 1, 1);
  canvas.drawOval(
    bounds,
    Paint()
      ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
          .createShader(bounds),
  );
  canvas.restore();
}

void _nightSky(Canvas canvas, Size size, {required bool coaching}) {
  final wide = size.width > 220;
  final bounds = Offset.zero & size;
  canvas.save();
  canvas.clipRect(bounds);
  if (size.height > 100) {
    final sky = coaching
        ? const LinearGradient(
            colors: [Color(0xff303680), Color(0xff262975), Color(0xff282b78)],
          )
        : const LinearGradient(
            colors: [Color(0xff2c2d7a), Color(0xff2e2e83), Color(0xff2b2b80)],
            stops: [0, .4, 1],
          );
    canvas.drawRect(bounds, Paint()..shader = sky.createShader(bounds));
    final count = size.width.round();
    _grain(canvas, bounds, count, [0x577a86fd, 0x487f8cf1, 0x333663bf], .8);
    _grain(canvas, bounds, count ~/ 8, [0xaaa2aaff, 0x88a3a1ff], 1.15);
    for (final (x, y) in const [
      (.12, .38),
      (.35, .52),
      (.47, .77),
      (.63, .25),
      (.7, .65),
      (.96, .87),
      (.82, .33),
      (.53, .12),
      (.21, .91),
    ]) {
      final p = Offset(size.width * x, size.height * y);
      _glow(canvas, Rect.fromCircle(center: p, radius: 3.6), 0x884b7aff);
      canvas.drawCircle(p, .83, Paint()..color = const Color(0xccf1faff));
    }
    final trail = Paint()
      ..strokeWidth = .7
      ..shader = const LinearGradient(
        colors: [Color(0x66a2c4ff), Color(0x007989ff)],
      ).createShader(Rect.fromLTWH(size.width - 80, 0, 76, 16));
    canvas.drawLine(
      Offset(size.width - 80, size.height - 13),
      Offset(size.width, size.height + 6),
      trail,
    );
  }
  canvas.translate(size.width, 0);
  void sparkle(double x, double y, double radius, double tilt) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(tilt);
    final ray = Path()
      ..moveTo(-1.7, 0)
      ..lineTo(0, -radius)
      ..lineTo(1.7, 0)
      ..lineTo(0, radius)
      ..close();
    final paint = Paint()
      ..color = coaching ? const Color(0xff8888ff) : const Color(0xff7774ec);
    for (var i = 0; i < 4; i++) {
      canvas.drawPath(ray, paint);
      if (i == 1) {
        canvas.scale(.63);
        canvas.rotate(.7854);
      }
      canvas.rotate(1.5708);
    }
    canvas.restore();
  }

  if (coaching) {
    sparkle(-23, 51, 17, -.36);
    sparkle(-73, 13, 11, -.4);
    canvas.translate(-79, 57);
    canvas.rotate(-.33);
    canvas.scale(3.85);
    canvas.translate(-12, -12);
    final star = OneUiIcons.star.parsedPaths.first;
    canvas.drawPath(
      star,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff98b3ff), Color(0xff716ae8), Color(0xff4d2ad3)],
        ).createShader(star.getBounds()),
    );
    canvas.clipPath(star);
    _glow(canvas, const Rect.fromLTWH(2, 1, 19, 12), 0x556ea5ff);
  } else {
    sparkle(wide ? -43 : -12, 18, 18, 0);
    canvas.translate(wide ? -72 : -29.5, 51);
    final outer = Rect.fromCircle(center: Offset.zero, radius: 40.5);
    final inner = Rect.fromCircle(center: const Offset(23, -28), radius: 33);
    final moon = Path.combine(
      PathOperation.difference,
      Path()..addOval(outer),
      Path()..addOval(inner),
    );
    canvas.drawPath(
      moon,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, .82),
          radius: .93,
          colors: [Color(0xff562ed7), Color(0xff6b61e3), Color(0xff7a82ed)],
          stops: [.05, .52, 1],
        ).createShader(outer),
    );
    canvas.clipPath(moon);
    for (final rim in [outer, inner]) {
      canvas.drawRect(
        outer,
        Paint()
          ..shader = const RadialGradient(
            radius: .6,
            colors: [Color(0x008ba5ff), Color(0x408ba5ff), Color(0x008ba5ff)],
            stops: [.75, .835, 1],
          ).createShader(rim),
      );
    }
  }
  canvas.restore();
}
