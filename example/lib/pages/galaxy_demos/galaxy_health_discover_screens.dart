part of 'galaxy_settings_health.dart';

class _ServiceScreensPainter extends CustomPainter {
  const _ServiceScreensPainter();

  static const _ink = Color(0xff152040);
  static const _white = Color(0xffffffff);
  static const _blue = Color(0xff2049b9);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1020, size.height / 840);
    const bounds = Rect.fromLTWH(0, 0, 1020, 840);
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          const Offset(900, 0),
          const [Color(0xff3093d2), Color(0xff2c75bd), Color(0xff284294)],
          const [0, .54, .93],
        ),
    );
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, const Offset(0, 330), const [
          Color(0x002868c6),
          Color(0xff2866c3),
        ]),
    );
    _phone(canvas, const Offset(12, 287), front: false);
    _phone(canvas, const Offset(357, 250), front: true);
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          const Offset(0, 565),
          const [
            Color(0x002049b9),
            Color(0x002049b9),
            Color(0x172049b9),
            Color(0x362049b9),
            Color(0x842049b9),
            _blue,
          ],
          const [0, .29, .48, .65, .75, 1],
        ),
    );
    _badge(canvas);
    canvas.restore();
  }

  void _phone(Canvas canvas, Offset origin, {required bool front}) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    // The screen widens gently towards the viewer.
    final projection = Matrix4.identity()
      ..setEntry(0, 0, .924)
      ..setEntry(1, 0, -.38)
      ..setEntry(0, 1, .753)
      ..setEntry(1, 1, .636)
      ..setEntry(3, 1, -.00009);
    canvas.transform(projection.storage);
    const frame = Rect.fromLTWH(0, 0, 320, 660);
    final shell = RRect.fromRectAndRadius(frame, const Radius.circular(37));
    final edge = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        const Offset(50, 0),
        const [Color(0xffa0b0d6), Color(0xffd8dff3), Color(0xff93a4cd)],
        const [0, .5, 1],
      );
    for (var i = 12; i > 0; i--) {
      canvas.drawRRect(shell.shift(Offset(-i.toDouble(), i.toDouble())), edge);
    }
    for (final y in [52.0, 124.0]) {
      _box(canvas, -8, y, 5, y == 52 ? 43 : 69, 2, const Color(0xff9eafd3));
      _box(canvas, -8, y, 3, y == 52 ? 41 : 67, 2, const Color(0xffdbe0f4));
    }
    canvas.drawRRect(shell, Paint()..color = const Color(0xffd4ddf5));
    canvas.clipRRect(
      RRect.fromRectAndRadius(frame.deflate(11), const Radius.circular(26)),
    );
    canvas.drawRect(frame, Paint()..color = const Color(0xffcbd5ef));
    _marks(canvas, 25, 25, 88, _ink, weight: 3);
    canvas.drawCircle(const Offset(160, 25), 6, Paint()..color = _ink);
    canvas.drawCircle(
      const Offset(161, 26),
      3,
      Paint()..color = const Color(0xff8862b8),
    );
    canvas.drawCircle(const Offset(163, 25), 1.5, Paint()..color = _white);
    if (!front) {
      canvas.drawCircle(
        const Offset(285, 26),
        8,
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      canvas.drawLine(
        const Offset(291, 32),
        const Offset(296, 37),
        Paint()
          ..color = _ink
          ..strokeWidth = 2,
      );
      _marks(canvas, 244, 26, 28, _ink);
    }
    if (front) {
      _summary(canvas);
    } else {
      _score(canvas);
    }
    canvas.restore();
  }

  void _score(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(10, 45, 300, 600),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(44, 106),
          const Offset(250, 313),
          const [Color(0xff536ee9), Color(0xff425edf), Color(0xff1959b6)],
          const [0, .5, 1],
        ),
    );
    _tabs(canvas, const Color(0x99334fd3), _white);
    _marks(canvas, 28, 98, 132, _white);
    _marks(canvas, 28, 120, 89, _white, weight: 3);
    _box(canvas, 230, 111, 68, 19, 10, const Color(0xff2645cf));
    canvas.drawCircle(const Offset(241, 120), 8, Paint()..color = _white);
    _marks(canvas, 255, 120, 33, _white);
    const center = Offset(160, 234);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    for (var i = 0; i <= 54; i++) {
      final angle = math.pi * (.87 + 1.26 * i / 54);
      final delta = Offset.fromDirection(angle);
      canvas.drawLine(
        delta * 95,
        delta * 100,
        Paint()
          ..color = const Color(0x75a1dafa)
          ..strokeWidth = 1.2,
      );
    }
    final arc = Rect.fromCircle(center: Offset.zero, radius: 83);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 14
      ..color = const Color(0xff293ec7);
    canvas.drawArc(arc, .87 * math.pi, 1.26 * math.pi, false, stroke);
    stroke.shader = ui.Gradient.linear(
      const Offset(-85, 0),
      const Offset(0, -80),
      const [Color(0xff2ec0d6), Color(0xff1adad6)],
    );
    canvas.drawArc(arc, .87 * math.pi, .66 * math.pi, false, stroke);
    canvas.drawCircle(
      Offset.fromDirection(1.53 * math.pi, 83),
      6,
      Paint()..color = _white,
    );
    _marks(canvas, -43, -33, 88, _white);
    _number(canvas, 52, const Offset(-6, 6), 2.45, _white);
    _marks(canvas, 32, 10, 14, _white, weight: 3);
    canvas.restore();
    for (var i = 0; i < 3; i++) {
      final x = 103.0 + 40 * i;
      _box(
        canvas,
        x,
        301,
        36,
        19,
        5,
        i == 1 ? _white : const Color(0x32ffffff),
      );
      _marks(canvas, x + 6, 310, 24, i == 1 ? _blue : _white);
    }
    _marks(canvas, 36, 353, 240, _white, weight: 3);
    _marks(canvas, 36, 373, 227, _white);
    _marks(canvas, 36, 395, 203, const Color(0xff22ebcd));
    for (final x in [19.0, 163.0]) {
      _box(canvas, x, 422, 136, 145, 13, _white);
      _marks(canvas, x + 16, 443, 80, _ink);
      _gauge(canvas, Offset(x + 68, 500), 29, const Color(0xff3054ea));
    }
  }

  void _summary(Canvas canvas) {
    _tabs(canvas, const Color(0xffdce2f4), _ink);
    _marks(canvas, 82, 91, 79, _ink);
    _marks(canvas, 25, 111, 108, _ink, weight: 3);
    for (var i = 0; i < 3; i++) {
      final x = 205.0 + i * 31;
      _box(
        canvas,
        x,
        88,
        28,
        14,
        5,
        const [Color(0xff3763f9), Color(0xffff8031), Color(0xffe5304c)][i],
      );
      _marks(canvas, x + 6, 95, 16, _white);
    }
    _marks(canvas, 242, 115, 50, _ink);
    const orange = Color(0xffe37f32);
    const blue = Color(0xff3659f6);
    const red = Color(0xffdc374f);
    for (final (center, value, color) in const [
      (Offset(109, 152), 57, orange),
      (Offset(207, 152), 67, blue),
      (Offset(52, 236), 58, orange),
      (Offset(262, 235), 70, blue),
      (Offset(112, 325), 58, orange),
      (Offset(209, 324), 46, red),
    ]) {
      _gauge(canvas, center, value, color);
    }
    canvas.save();
    canvas.translate(161, 242);
    canvas.drawCircle(
      Offset.zero,
      60,
      Paint()..color = const Color(0x32ffffff),
    );
    final gold = Paint()
      ..color = const Color(0xffffb51a)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    const sun = Offset(16, -21);
    for (var i = 0; i < 8; i++) {
      final ray = Offset.fromDirection(i * math.pi / 4);
      canvas.drawLine(sun + ray * 15, sun + ray * 20, gold);
    }
    canvas.drawCircle(sun, 10, gold);
    _box(canvas, -26, 8, 47, 13, 6, const Color(0xffd83444));
    _box(canvas, -19, 4, 22, 29, 8, const Color(0xff2a4adc));
    canvas.drawCircle(const Offset(-17, -6), 17, Paint()..color = _ink);
    canvas.drawCircle(
      const Offset(-17, -2),
      14,
      Paint()..color = const Color(0xffffdac3),
    );
    for (final x in [-22.0, -12.0, 13.0, 19.0]) {
      canvas.drawCircle(
        Offset(x, x < 0 ? -3 : -22),
        1.6,
        Paint()..color = _ink,
      );
    }
    canvas.drawCircle(const Offset(-8, 17), 5, gold);
    canvas.restore();
    _marks(canvas, 42, 394, 235, _ink);
    _marks(canvas, 26, 441, 108, _ink);
    _marks(canvas, 26, 462, 204, _ink, weight: 3);
    _box(canvas, 24, 488, 272, 138, 12, const Color(0xff3155d9));
  }

  void _gauge(Canvas canvas, Offset center, int value, Color color) {
    final ring = Rect.fromCircle(center: center, radius: 23);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 6
      ..color = const Color(0xffb5c2de);
    canvas.drawOval(ring, paint);
    canvas.drawArc(
      ring,
      -math.pi / 2,
      math.pi * value / 50,
      false,
      paint..color = color,
    );
    _number(canvas, value, center, 1, _ink);
    _marks(canvas, center.dx - 18, center.dy + 37, 36, _ink);
  }

  void _number(
    Canvas canvas,
    int value,
    Offset center,
    double scale,
    Color color,
  ) {
    const segments = [
      (Offset(0, 0), Offset(7, 0)),
      (Offset(7, 0), Offset(7, 6)),
      (Offset(7, 6), Offset(7, 12)),
      (Offset(0, 12), Offset(7, 12)),
      (Offset(0, 6), Offset(0, 12)),
      (Offset(0, 0), Offset(0, 6)),
      (Offset(0, 6), Offset(7, 6)),
    ];
    const digits = [63, 6, 91, 79, 102, 109, 125, 7, 127, 111];
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    canvas.translate(-9, -6);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (final digit in [value ~/ 10, value % 10]) {
      for (var i = 0; i < segments.length; i++) {
        if ((digits[digit] & (1 << i)) != 0) {
          canvas.drawLine(segments[i].$1, segments[i].$2, paint);
        }
      }
      canvas.translate(11, 0);
    }
    canvas.restore();
  }

  void _tabs(Canvas canvas, Color bar, Color ink) {
    _box(canvas, 10, 45, 300, 31, 0, bar);
    for (var i = 0; i < 5; i++) {
      _marks(canvas, 23.0 + 57 * i, 60, 41, ink, weight: i == 0 ? 3 : 2);
    }
    _box(canvas, 22, 72, 43, 2, 1, ink);
  }

  void _marks(
    Canvas canvas,
    double x,
    double y,
    double width,
    Color color, {
    double weight = 2,
  }) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = weight
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i + 7 <= width; i += 10) {
      final start = Offset(x + i, y);
      canvas.drawLine(
        start + const Offset(0, -3),
        start + const Offset(0, 3),
        paint,
      );
      canvas.drawLine(
        start + const Offset(3, -2),
        start + const Offset(6, -2),
        paint,
      );
      canvas.drawLine(
        start + const Offset(3, 2),
        start + Offset(i % 30 == 0 ? 4 : 6, 2),
        paint,
      );
    }
  }

  void _box(
    Canvas canvas,
    double x,
    double y,
    double width,
    double height,
    double radius,
    Color color,
  ) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, width, height),
        Radius.circular(radius),
      ),
      Paint()..color = color,
    );
  }

  void _badge(Canvas canvas) {
    const center = Offset(891, 129);
    canvas.drawCircle(center, 75, Paint()..color = _white);
    final orange = Paint()..color = const Color(0xfff66e1d);
    canvas.drawCircle(const Offset(891, 123), 42, orange);
    canvas.drawPath(
      Path()
        ..moveTo(870, 159)
        ..quadraticBezierTo(876, 161, 874, 168)
        ..lineTo(871, 179)
        ..quadraticBezierTo(871, 183, 875, 181)
        ..lineTo(913, 159)
        ..close(),
      orange,
    );
    canvas.drawCircle(const Offset(891, 123), 27, Paint()..color = _white);
  }

  @override
  bool shouldRepaint(_ServiceScreensPainter oldDelegate) => false;
}
