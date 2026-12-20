part of 'galaxy_settings_health.dart';

class _TrainingPainter extends CustomPainter {
  const _TrainingPainter(this.series, this.index);

  final int series;
  final int index;

  Paint _tone(int light, int dark, Offset from, Offset to) =>
      Paint()
        ..shader = ui.Gradient.linear(from, to, [Color(light), Color(dark)]);

  @override
  void paint(Canvas canvas, Size size) {
    final height = series == 0 || series == 3 ? 130.0 : 154.0;
    final width = size.width * height / size.height;
    final area = Rect.fromLTWH(0, 0, width, height);
    canvas.save();
    canvas.scale(size.height / height);
    canvas.clipRect(area);
    final (light, dark) = switch (series) {
      0 => index == 0 ? (0xffaaa9a9, 0xff999896) : (0xff747475, 0xff605f60),
      1 => index == 0 ? (0xfff5e6df, 0xffcadfd3) : (0xff122e40, 0xff449bae),
      2 => index == 0 ? (0xfff5f7f7, 0xffe5ebeb) : (0xff2ce5ed, 0xffabedfa),
      3 => (0xfff8f6f2, 0xffdfddda),
      4 => index == 0 ? (0xff98a7f6, 0xffdab8fa) : (0xfffae9ef, 0xffe9bddc),
      _ => index == 0 ? (0xff331943, 0xff47586d) : (0xffed4245, 0xfffda951),
    };
    canvas.drawRect(area, _tone(light, dark, area.bottomLeft, area.topRight));
    if (series == 4) {
      for (var i = 0.0; i < 72; i++) {
        canvas.drawPath(
          Path()
            ..moveTo(64 + i, -10)
            ..cubicTo(158, 12 + i, 229, 144 - i, width, 88 - i),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .6
            ..color = Color(i < 45 ? 0x36fff6ff : 0x66ffb8f9),
        );
      }
    } else if (series == 5) {
      _stage(canvas, width);
    }
    if (series == 0) {
      canvas.translate(index == 0 ? 33 : 12, 21);
      canvas.scale(.85);
      _WorkoutPainter(index == 1 ? 0 : 1)._paintAthlete(canvas, Paint());
    } else if (series == 5) {
      _figure(canvas, width * .16, 16, .95, 1);
      _figure(canvas, width * .78, 10, 1, 2);
      _figure(canvas, width * .47, 8, 1.07, 0);
    } else {
      final (x, y, zoom) = switch (series) {
        1 => (.63, 1.0, 1.16),
        2 => (.5, 7.0, 1.1),
        3 => ([.45, .16, .77][index % 3], -10.0, 2.25),
        _ => (.71, 11.0, 2.2),
      };
      _figure(canvas, width * x, y, zoom, 0);
    }
    canvas.restore();
    if (series != 0) _WorkoutPainter._playIcon(canvas, size);
  }

  void _stage(Canvas c, double width) {
    final cx = width / 2;
    c.drawRect(
      Rect.fromLTWH(0, 85, width, 69),
      _tone(0xff576278, 0xff21112b, const Offset(0, 85), const Offset(0, 151)),
    );
    for (final side in [-1.0, 1.0]) {
      c.save();
      c.translate(cx, 0);
      c.scale(side, 1);
      for (var i = 0.0; i < 9; i++) {
        c.drawRect(
          Rect.fromLTWH(6 + i * 7, 0, 4, i.toInt().isEven ? 68 : 85),
          _tone(
            0xff0c1520,
            0xffea45be,
            const Offset(0, 48),
            const Offset(0, 98),
          ),
        );
      }
      for (var i = 0.0; i < 5; i++) {
        c.drawLine(
          Offset(72, i * 19),
          Offset(cx, i * 29 - 36),
          Paint()
            ..color = const Color(0xff141929)
            ..strokeWidth = 10,
        );
      }
      for (final glow in [true, false]) {
        final p = Paint()
          ..color = const Color(0xffff5ed4)
          ..strokeWidth = glow ? 9 : 1.5;
        if (glow) p.maskFilter = const ui.MaskFilter.blur(BlurStyle.normal, 7);
        c.drawLine(const Offset(0, 85), const Offset(67, 85), p);
        c.drawLine(const Offset(67, 85), Offset(cx, 109), p);
      }
      c.restore();
    }
  }

  // All poses share a hip origin. Rotate the upper body independently for
  // side bends, keeping the knees and feet anchored to the studio floor.
  void _figure(Canvas c, double x, double y, double scale, int dancer) {
    const ink = 0xff14141c;
    const skin = 0xffffc99b;
    const tan = 0xffaf6749;
    const white = 0xfffffcf9;
    const slate = 0xff43414c;
    final dance = series == 5;
    final stretch = series == 3;
    final back = series == 2;
    final pink = dance && dancer != 2;
    final top = pink
        ? 0xfffe4279
        : stretch || dance
        ? 0xff22222a
        : series == 1
        ? 0xffe5efab
        : white;
    final pants = series == 4
        ? 0xffeee8e2
        : dancer == 1
        ? 0xffec2169
        : slate;
    final turn = (index + dancer) % 3;
    c.save();
    c.translate(x, y);
    c.scale(scale);
    c.drawOval(
      Rect.fromCenter(
        center: const Offset(0, 124),
        width: dance ? 86 : 71,
        height: 5,
      ),
      Paint()
        ..color = const Color(0x61201c34)
        ..maskFilter = const ui.MaskFilter.blur(BlurStyle.normal, 2.3),
    );

    void oval(double x, double y, double w, double h, int color, [int? shade]) {
      final box = Rect.fromCenter(center: Offset(x, y), width: w, height: h);
      c.drawOval(
        box,
        _tone(color, shade ?? color, box.topLeft, box.bottomRight),
      );
    }

    void limb(
      Offset a,
      Offset b,
      double start,
      double end,
      int color,
      int dark,
    ) {
      final normal = Offset.fromDirection((b - a).direction + math.pi / 2);
      final p = _tone(color, dark, a - normal * start, a + normal * start);
      c.drawPath(
        Path()
          ..moveTo((a - normal * start).dx, (a - normal * start).dy)
          ..lineTo((b - normal * end).dx, (b - normal * end).dy)
          ..lineTo((b + normal * end).dx, (b + normal * end).dy)
          ..lineTo((a + normal * start).dx, (a + normal * start).dy)
          ..close(),
        p,
      );
      c.drawCircle(a, start, p);
      c.drawCircle(b, end, p);
    }

    final hem = series == 4
        ? 0xffbcb1af
        : dancer == 1
        ? 0xff8d0e51
        : ink;
    oval(0, 58, 24, 20, pants, hem);
    for (final s in [-1.0, 1.0]) {
      final knee = Offset(s * (dance ? 18 : 8), 89);
      final foot = Offset(s * (dance ? 26 : 10), 119);
      limb(Offset(s * 6, 60), knee, 6.8, dance ? 7 : 4.3, pants, hem);
      limb(knee, foot, dance ? 7 : 4.5, dance ? 5 : 3, pants, hem);
      oval(foot.dx + s * 1.7, 122, 10, 5, white, slate);
    }
    c.translate(0, 57);
    c.rotate(
      stretch
          ? [.19, .94, -.75][turn]
          : dance
          ? (turn - 1) * .19
          : (index - 1) * .055,
    );
    c.translate(0, -57);
    if (series == 4 || back) oval(-1, 19, back ? 13 : 23, 31, 0xff724631, ink);
    limb(const Offset(0, 18), const Offset(0, 25), 3.3, 5, skin, tan);
    limb(const Offset(0, 33), const Offset(0, 49), 11, 9, skin, tan);
    final long = stretch || dance && dancer != 1;
    final shadow = long ? (pink ? 0xff911536 : 0xff070811) : 0xff9996a1;
    final shirt = back ? slate : top;
    limb(
      const Offset(0, 32),
      Offset(0, long ? 48 : 33),
      stretch ? 14 : 11,
      long ? 12 : 10,
      shirt,
      back ? ink : shadow,
    );

    c.drawPath(
      Path()
        ..moveTo(-11, 32)
        ..lineTo(11, 32)
        ..lineTo(10, long ? 58 : 43)
        ..lineTo(-10, long ? 58 : 43)
        ..close(),
      _tone(
        shirt,
        back ? ink : shadow,
        const Offset(11, 32),
        const Offset(-11, 32),
      ),
    );
    for (final s in [-1.0, 1.0]) {
      c.save();
      c.scale(s, 1);
      final raised = dance && (turn == 2 ? s > 0 : s < 0);
      final (elbow, hand) = switch (series) {
        1 => (Offset(27, 16.0 + turn * 4), Offset(10, 8.0 + turn * 3)),
        2 => (const Offset(30, 28), Offset(26.0 + turn * 4, 11)),
        3 when turn == 1 && s < 0 || turn == 2 && s > 0 => (
          const Offset(29, 17),
          const Offset(47, 6),
        ),
        5 when raised => (const Offset(18, 9), const Offset(8, 2)),
        5 => (const Offset(18, 41), const Offset(-6, 48)),
        _ => (const Offset(16, 44), Offset(stretch ? 6 : 13, 62)),
      };
      final shoulder = Offset(stretch ? 12 : 10, 27);
      limb(shoulder, elbow, stretch ? 4.9 : 3.6, 2.6, skin, tan);
      limb(elbow, hand, 2.7, 1.7, skin, tan);
      if (long) {
        limb(shoulder, Offset.lerp(shoulder, elbow, .52)!, 5.6, 5, top, shadow);
      }
      if (back) {
        limb(const Offset(4, 32), const Offset(9, 23), 1, 1, slate, ink);
        c.save();
        c.translate(hand.dx, hand.dy);
        c.rotate(-.3);
        c.drawRect(
          const Rect.fromLTWH(-6, -1, 12, 2),
          Paint()..color = const Color(ink),
        );
        for (final dx in [-5.0, 5.0]) {
          oval(dx, 0, 3.8, 6, 0xff308c7e, 0xff093931);
        }
        c.restore();
      }
      oval(hand.dx, hand.dy, 4.6, 5.4, skin, tan);
      c.restore();
    }

    c.translate(0, 13);
    c.rotate(stretch ? .25 : -.1);
    oval(0, -2, 14, 17, 0xff573934, ink);
    if (back) {
      oval(-3, -8, 8, 10, slate, ink);
    } else {
      oval(.5, 1, 12, 15, skin, tan);
      oval(-1, -5, 13, 6, 0xff493128, ink);
      for (final dx in [-2.0, 3.0]) {
        oval(dx, 1, 1.6, .8, ink);
        oval(dx, .05, 2, .4, 0xff643933);
      }
      oval(.6, 3, 1.2, .55, tan);
      c.drawPath(
        Path()
          ..moveTo(-1.5, 4.4)
          ..quadraticBezierTo(.6, stretch ? 5 : 7.5, 2.6, 4.4),
        Paint()..color = Color(stretch ? tan : white),
      );
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_TrainingPainter oldDelegate) =>
      series != oldDelegate.series || index != oldDelegate.index;
}
