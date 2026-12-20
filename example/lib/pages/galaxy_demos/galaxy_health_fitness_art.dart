part of 'galaxy_settings_health.dart';

class _PodiumPainter extends CustomPainter {
  const _PodiumPainter();

  // The tread is clipped to the sole, with alternate rows offset half a stud.
  static final _tread = _studs();

  static Path _studs() {
    final path = Path();
    for (var row = 0; row < 23; row++) {
      for (var col = 0; col < 7 + row; col++) {
        path.addOval(
          Rect.fromCircle(
            center: Offset(
              78 + col * 3.4 + (row.isOdd ? 1.7 : 0),
              7 + row * 3.0,
            ),
            radius: 1.28,
          ),
        );
      }
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    const blue = 0xff004afc;
    const sky = 0xff039fff;
    const cyan = 0xff65d0ff;
    const gold = 0xffffbb00;
    const pink = 0xffff69d1;
    const violet = 0xffab72f5;
    final brush = Paint()..strokeCap = StrokeCap.round;

    Path start(double x, double y) => Path()..moveTo(x, y);

    void fill(
      Path shape,
      int color, [
      int? shade,
      Alignment end = Alignment.bottomRight,
    ]) {
      brush
        ..style = PaintingStyle.fill
        ..color = shade == null ? Color(color) : const Color(0xffffffff)
        ..shader = shade == null
            ? null
            : LinearGradient(
                begin: -end,
                end: end,
                colors: [Color(color), Color(shade)],
              ).createShader(shape.getBounds());
      canvas.drawPath(shape, brush);
    }

    void lace(Path path, int color, double width) {
      canvas.drawPath(
        path,
        brush
          ..shader = null
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = Color(color),
      );
    }

    void podium(double x, double y, double width, int color) {
      fill(
        Path()..addRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTRB(x, y, x + width, 228),
            topLeft: const Radius.circular(4),
            topRight: const Radius.circular(4),
          ),
        ),
        color,
      );
    }

    // The two lower steps show the heel and toe of a pair of trainers.
    podium(7, 160, 73, 0xff008afb);
    podium(173, 198.5, 48, cyan);
    fill(
      start(19, 160)
        ..cubicTo(17, 154, 26, 150, 27, 140)
        ..quadraticBezierTo(27, 130, 31, 135)
        ..quadraticBezierTo(40, 122, 47, 141)
        ..quadraticBezierTo(56, 151, 43, 160),
      cyan,
      sky,
    );
    fill(
      start(19, 160)
        ..cubicTo(32, 151, 24, 137, 47, 139)
        ..quadraticBezierTo(56, 150, 43, 160),
      sky,
    );
    fill(
      start(25, 160)
        ..cubicTo(37, 153, 29, 143, 50, 146)
        ..quadraticBezierTo(54, 151, 43, 160),
      0xff3053f1,
      blue,
    );
    fill(
      start(36, 133)
        ..quadraticBezierTo(40, 127, 37, 125)
        ..lineTo(41, 125)
        ..quadraticBezierTo(44, 127, 40, 133),
      blue,
    );
    fill(
      start(187, 198.5)
        ..quadraticBezierTo(183, 198, 186, 191)
        ..lineTo(190, 175)
        ..cubicTo(191, 167, 201, 167, 202, 175)
        ..cubicTo(203, 183, 216, 196, 205, 198.5),
      sky,
    );
    fill(
      start(187, 188)
        ..lineTo(190, 175)
        ..cubicTo(191, 167, 201, 167, 202, 175)
        ..lineTo(207, 186)
        ..quadraticBezierTo(207, 195, 196, 193)
        ..quadraticBezierTo(187, 195, 187, 188),
      cyan,
    );
    fill(
      Path()..addRRect(
        RRect.fromLTRBR(192, 169, 200, 184, const Radius.circular(2)),
      ),
      sky,
    );
    fill(
      start(188, 198.5)
        ..cubicTo(194, 198, 192, 190, 196, 190)
        ..cubicTo(201, 190, 199, 198, 205, 198.5),
      blue,
      0xff3254f8,
    );
    final tie = Path()
      ..moveTo(182, 184)
      ..quadraticBezierTo(183, 175, 196, 174)
      ..cubicTo(212, 162, 212, 177, 203, 174)
      ..lineTo(192, 174);
    for (var i = 1; i <= 3; i++) {
      tie
        ..moveTo(191.5, 174 + i * 2.7)
        ..relativeLineTo(9, 0);
    }
    lace(tie, blue, 1);

    // Far side of the gold streamer, behind the winning shoe.
    fill(
      start(79, 73)
        ..lineTo(88, 60)
        ..cubicTo(99, 56, 147, 70, 161, 45)
        ..quadraticBezierTo(161, 49, 157, 54)
        ..cubicTo(175, 50, 181, 55, 192, 35)
        ..cubicTo(195, 60, 169, 61, 163, 73),
      0xffff9800,
      0xffffd20b,
      Alignment.topRight,
    );

    // Sidewall, mesh upper and laces overlap the exposed tread.
    final sole = Path()
      ..moveTo(89, 7)
      ..lineTo(98, 6)
      ..lineTo(157, 73)
      ..lineTo(108, 73)
      ..cubicTo(71, 61, 74, 34, 87, 9)
      ..quadraticBezierTo(88, 7, 89, 7);
    fill(sole, 0xffff328b, 0xff1610ac, const Alignment(.61, .7));
    canvas.save();
    canvas.clipPath(sole, doAntiAlias: false);
    fill(_tread, 0x401f1179);
    canvas.restore();
    fill(
      start(96, 6)
        ..lineTo(105, 6)
        ..cubicTo(109, 6, 111, 11, 116, 14)
        ..lineTo(137, 10)
        ..quadraticBezierTo(148, 12, 145, 20)
        ..lineTo(153, 58)
        ..lineTo(132, 48)
        ..quadraticBezierTo(98, 23, 96, 6),
      pink,
    );
    fill(
      start(135, 49)
        ..quadraticBezierTo(136, 33, 147, 32)
        ..lineTo(153, 59),
      0xffbf71f8,
      0xffea61da,
    );
    fill(
      start(115, 14)
        ..lineTo(129, 9)
        ..lineTo(131, 5)
        ..quadraticBezierTo(134, 5, 137, 6)
        ..lineTo(136, 11)
        ..lineTo(142, 19)
        ..quadraticBezierTo(131, 26, 127, 24),
      violet,
      0xffc976f6,
    );
    fill(
      start(136, 8)
        ..quadraticBezierTo(148, 6, 143, 17)
        ..quadraticBezierTo(140, 22, 138, 11)
        ..lineTo(136, 10),
      blue,
    );
    fill(
      start(96, 6)
        ..cubicTo(102, 8, 99, 16, 134, 45)
        ..lineTo(153, 58)
        ..quadraticBezierTo(159, 66, 161, 73)
        ..lineTo(155, 73)
        ..cubicTo(102, 33, 99, 31, 97, 10),
      0xffffffff,
    );
    final bow = Path()
      ..moveTo(129, 12)
      ..cubicTo(125, 10, 123, 1, 119, 2)
      ..cubicTo(115, 3, 116, 8, 120, 9)
      ..lineTo(130, 13);
    for (var i = 0; i < 3; i++) {
      final eyelet = Offset(126.5 + i * 3.6, 21 - i * 2.2);
      fill(
        Path()..addOval(Rect.fromCircle(center: eyelet, radius: 1.25)),
        0xffffffff,
      );
      bow
        ..moveTo(eyelet.dx, eyelet.dy)
        ..relativeQuadraticBezierTo(-2, -4, -7, -6);
    }
    lace(bow, 0xff0b129d, 1.45);

    // The near turn of the streamer curls around the first-place step.
    fill(
      start(175, 163)
        ..lineTo(182, 170)
        ..lineTo(175, 180),
      0xffff9a00,
      0xffffcc00,
    );
    podium(72, 72, 104, blue);
    fill(
      start(88, 60)
        ..cubicTo(73, 75, 102, 94, 122, 99)
        ..lineTo(118, 93)
        ..cubicTo(144, 103, 170, 104, 184, 121)
        ..lineTo(183, 115)
        ..cubicTo(200, 131, 194, 165, 176, 180)
        ..quadraticBezierTo(181, 172, 176, 166)
        ..cubicTo(166, 154, 138, 159, 129, 148)
        ..lineTo(144, 145)
        ..cubicTo(99, 138, 43, 108, 64, 68)
        ..lineTo(64, 74)
        ..quadraticBezierTo(73, 63, 88, 60),
      gold,
      0xffffac00,
      const Alignment(.69, .57),
    );
    fill(
      start(47, 228)
        ..quadraticBezierTo(19, 195, 44, 168)
        ..lineTo(47, 176)
        ..quadraticBezierTo(51, 154, 72, 147)
        ..cubicTo(68, 170, 104, 162, 116, 182)
        ..quadraticBezierTo(116, 176, 113, 170)
        ..quadraticBezierTo(139, 180, 144, 201)
        ..lineTo(145, 191)
        ..quadraticBezierTo(161, 203, 159, 228),
      0xffffc400,
      0xffff7100,
      const Alignment(0, .73),
    );
    fill(
      start(85, 228)
        ..quadraticBezierTo(60, 216, 65, 190)
        ..cubicTo(84, 206, 131, 184, 138, 228),
      0xffffd315,
      0xffff8324,
      const Alignment(.25, .45),
    );
  }

  @override
  bool shouldRepaint(_PodiumPainter oldDelegate) => false;
}

class _WorkoutPainter extends CustomPainter {
  const _WorkoutPainter(this.pose);
  final int pose;

  @override
  void paint(Canvas canvas, Size size) {
    final raised = pose.isOdd;
    final wide = size.width > size.height * 1.3;
    final surface = Offset.zero & size;
    final paint = Paint();
    final floor = raised
        ? .82
        : wide
        ? .76
        : .66;
    // Light from the cyclorama and a broad, cool key light from above.
    canvas.drawRect(
      surface,
      paint
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0, floor - .18, floor - .04, floor + .03, .86, 1],
          colors: [
            Color(wide ? 0xff80a9d2 : 0xffa8bedc),
            const Color(0xffbbceea),
            const Color(0xffa2b9d9),
            const Color(0xffeff4ff),
            const Color(0xfff5f8ff),
            Color(raised ? 0xffecf2fc : 0xffc2cde2),
          ],
        ).createShader(surface),
    );
    canvas.drawRect(
      surface,
      paint
        ..shader = const RadialGradient(
          center: Alignment(.2, -.1),
          radius: .71,
          colors: [Color(0xffdde4f4), Color(0xccdee5f3), Color(0x00eff4ff)],
          stops: [0, .32, 1],
        ).createShader(surface),
    );

    // Keep the figure at a fixed aspect ratio in square and wide cards.
    canvas.save();
    canvas.clipRect(surface);
    canvas.translate((size.width - size.height) / 2, 0);
    canvas.scale(size.height / 130);
    if (wide && !raised) canvas.translate(-1, 10);
    if (pose == 2) {
      canvas.translate(130, 0);
      canvas.scale(-1, 1);
    }

    _paintAthlete(canvas, paint);
    canvas.restore();

    _playIcon(canvas, size);
  }

  static void _playIcon(Canvas canvas, Size size) {
    final paint = Paint();
    canvas.save();
    canvas.translate(10, size.height - 27);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 23, 16),
        const Radius.circular(4),
      ),
      paint..color = const Color(0xffff0000),
    );
    canvas.drawPath(
      Path()
        ..moveTo(9.5, 4.5)
        ..lineTo(15.5, 8)
        ..lineTo(9.5, 11.5)
        ..close(),
      paint..color = OneUiColors.white,
    );
    canvas.restore();
  }

  void _paintAthlete(Canvas canvas, Paint paint) {
    final raised = pose.isOdd;
    const dark = 0xff070913;
    const ink = 0xff272b38;
    const rim = 0xffffebd8;
    const tan = 0xffc88d70;
    const shade = 0xff704235;
    const ice = 0xfff8faff;
    const steel = 0xff9da9c4;

    Path start(double x, double y) => Path()..moveTo(x, y);

    void fill(
      Path path,
      int light, [
      int? shadow,
      Alignment end = Alignment.bottomRight,
    ]) {
      paint
        ..color = shadow == null ? Color(light) : const Color(0xffffffff)
        ..shader = shadow == null
            ? null
            : LinearGradient(
                begin: -end,
                end: end,
                colors: [Color(light), Color(shadow)],
              ).createShader(path.getBounds());
      canvas.drawPath(path, paint);
    }

    void oval(double x, double y, double rx, double ry, int color) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
        paint
          ..shader = null
          ..color = Color(color),
      );
    }

    void dumbbell(double x, double y, double tilt) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(tilt);
      fill(
        Path()..addRect(const Rect.fromLTRB(-5, -.8, 5, .8)),
        steel,
        dark,
        Alignment.bottomCenter,
      );
      for (final dx in const [-5.0, 5.0]) {
        fill(
          Path()..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(dx, 0), width: 3.9, height: 5.6),
              const Radius.circular(1.1),
            ),
          ),
          ink,
          dark,
        );
      }
      fill(
        Path()..addRRect(
          RRect.fromLTRBR(-2.2, -2.3, 2.2, 1.3, const Radius.circular(1.2)),
        ),
        tan,
        shade,
      );
      for (var i = 0; i < 3; i++) {
        oval(i * 1.1 - 1.1, .5, .12, .8, 0x88442928);
      }
      canvas.restore();
    }

    // Perspective mat and narrow contact edge.
    final y = raised ? 122.0 : 99.5;
    final edge = raised ? 8.0 : 14.0;

    fill(
      start(edge, y)
        ..lineTo(edge + 3, y - 6)
        ..lineTo(126 - edge, y - 6)
        ..lineTo(130 - edge, y),
      0xff676c7c,
      0xff9699a6,
      Alignment.centerRight,
    );
    fill(Path()..addRect(Rect.fromLTRB(edge, y, 130 - edge, y + .45)), ink);
    fill(
      start(edge + 3, y - .7)
        ..relativeLineTo(.7, -1.5)
        ..relativeLineTo(2, 0)
        ..relativeLineTo(-.7, 1.5),
      0x99ffffff,
    );

    if (!raised) {
      // Forward lunge in profile. The near arm crosses the leading thigh.
      oval(56, 96.5, 25, .9, 0xaa090e21);
      oval(72, 98, 14, 1, 0x99090e21);
      fill(
        start(54, 96)
          ..quadraticBezierTo(60, 94, 72, 98)
          ..cubicTo(83, 98, 85, 104, 96, 103)
          ..cubicTo(108, 103, 110, 108, 96, 107)
          ..quadraticBezierTo(44, 103, 54, 96),
        0x99091026,
        0x44325187,
      );
      // Rear foot, calf and knee.
      fill(
        start(38, 85)
          ..lineTo(40, 91)
          ..cubicTo(44, 96, 37, 98, 36, 95)
          ..lineTo(33.5, 87)
          ..quadraticBezierTo(33, 85, 38, 85),
        ink,
        dark,
      );
      fill(
        start(39, 86)
          ..quadraticBezierTo(51, 86, 57, 90)
          ..quadraticBezierTo(57, 86, 56, 81)
          ..lineTo(65, 82)
          ..quadraticBezierTo(65, 97, 58, 95)
          ..lineTo(39, 90),
        rim,
        shade,
        const Alignment(.2, .43),
      );
      fill(
        start(38, 85.5)
          ..lineTo(47.5, 87)
          ..lineTo(46.5, 91.6)
          ..lineTo(38, 90)
          ..quadraticBezierTo(37, 88, 38, 85.5),
        ice,
        steel,
        Alignment.bottomCenter,
      );
      // Bent front knee, white crew sock and shoe.
      fill(
        start(73, 69)
          ..cubicTo(85, 69, 90, 71, 85, 79)
          ..lineTo(78.75, 88.5)
          ..lineTo(74.3, 86)
          ..quadraticBezierTo(76, 79, 80, 76)
          ..lineTo(72, 77),
        0xffdda58a,
        shade,
        const Alignment(.2, .47),
      );
      fill(
        start(74.5, 84.8)
          ..lineTo(80, 87.2)
          ..lineTo(77, 94.6)
          ..lineTo(72, 93.5),
        steel,
        ice,
        Alignment.centerRight,
      );
      fill(
        start(74, 86)
          ..lineTo(79, 88.5)
          ..lineTo(78.5, 89),
        0x88485770,
      );
      fill(
        start(72, 92.5)
          ..quadraticBezierTo(74, 95, 77, 93)
          ..cubicTo(79, 96, 87, 95, 86, 97.5)
          ..quadraticBezierTo(85, 99, 71, 98)
          ..quadraticBezierTo(70, 97, 72, 92.5),
        ink,
        dark,
      );

      // Torso, shorts and racerback.
      fill(
        start(61, 62)
          ..quadraticBezierTo(68, 54, 72, 47)
          ..quadraticBezierTo(78, 39, 80, 49)
          ..lineTo(70, 67),
        rim,
        shade,
        Alignment.centerRight,
      );
      fill(
        start(61, 60)
          ..quadraticBezierTo(68, 61, 72, 65)
          ..lineTo(72, 69)
          ..lineTo(77, 69.5)
          ..lineTo(75, 77)
          ..quadraticBezierTo(69, 77, 66, 80)
          ..lineTo(65, 85)
          ..lineTo(56.5, 84)
          ..cubicTo(57, 77, 51, 70, 61, 60),
        ink,
        dark,
        const Alignment(.4, .25),
      );
      fill(
        start(61, 60)
          ..quadraticBezierTo(67, 61, 72, 65)
          ..quadraticBezierTo(67, 63, 60, 61),
        0xff646a7b,
      );
      fill(
        start(56, 72)
          ..quadraticBezierTo(58, 79, 67, 77)
          ..quadraticBezierTo(58, 80, 56, 72),
        0x22a2a8c4,
      );
      fill(
        start(69, 50)
          ..lineTo(79, 45)
          ..quadraticBezierTo(83, 60, 73, 60)
          ..quadraticBezierTo(68, 58, 66, 55),
        ink,
        dark,
      );

      // Profile, ponytail and headband.
      fill(
        start(75, 44)
          ..quadraticBezierTo(77, 41, 77, 37)
          ..quadraticBezierTo(82, 29, 87, 37)
          ..lineTo(88.5, 42)
          ..lineTo(87.5, 42)
          ..quadraticBezierTo(86, 48, 83, 45)
          ..lineTo(79, 48),
        0xffe8b18b,
        shade,
      );
      fill(
        start(75, 44)
          ..cubicTo(78, 38, 75, 29, 80, 29)
          ..quadraticBezierTo(81, 29, 82, 32)
          ..quadraticBezierTo(87, 31, 88, 37)
          ..lineTo(83, 38)
          ..lineTo(81, 42)
          ..quadraticBezierTo(79, 39, 80, 45)
          ..lineTo(81, 49)
          ..quadraticBezierTo(78, 45, 75, 44),
        ink,
        dark,
      );
      fill(
        start(79, 38.5)
          ..quadraticBezierTo(82, 34, 87, 34)
          ..lineTo(88, 37)
          ..quadraticBezierTo(85, 37, 79, 38.5),
        ice,
        steel,
      );
      oval(80, 31.2, .6, .8, steel);
      oval(81.5, 40, 1, 1.4, tan);
      fill(
        start(85, 37)
          ..quadraticBezierTo(87, 39, 83, 44)
          ..quadraticBezierTo(86, 39, 84, 37),
        ink,
      );
      oval(86, 40, .45, .3, dark);
      oval(86, 39, .85, .2, shade);
      oval(85.8, 43.5, .8, .35, 0xff763d36);
      // Shoulder, forearm, wrist strap and weight.
      fill(
        start(69, 51)
          ..cubicTo(74, 40, 82, 43, 78, 54)
          ..lineTo(74.7, 64)
          ..quadraticBezierTo(75.5, 69, 73, 82)
          ..lineTo(70, 82)
          ..quadraticBezierTo(69, 71, 70.5, 64)
          ..lineTo(73, 53),
        0xffe8b293,
        shade,
        const Alignment(.9, .08),
      );
      fill(
        start(73, 52)
          ..quadraticBezierTo(72, 59, 71, 66)
          ..quadraticBezierTo(75, 56, 73, 52),
        0x33733923,
      );
      fill(
        start(70, 49)
          ..quadraticBezierTo(76, 41, 78, 48)
          ..quadraticBezierTo(74, 44, 70, 49),
        rim,
      );
      fill(Path()..addRect(const Rect.fromLTRB(69, 78, 74, 79.2)), dark);
      dumbbell(71.5, 83, .07);
    } else {
      // Upright row. Mirror each leg and arm about the spine.
      oval(64, 121, 15, 1.7, 0xaa090e21);
      fill(
        start(55, 120)
          ..lineTo(73, 120)
          ..quadraticBezierTo(72, 127, 83, 130)
          ..lineTo(46, 130)
          ..quadraticBezierTo(55, 127, 55, 120),
        0x55315187,
        0x22315187,
      );
      fill(
        start(55, 37)
          ..lineTo(61, 35)
          ..lineTo(62, 30)
          ..lineTo(67, 30)
          ..lineTo(68, 35)
          ..lineTo(73, 37)
          ..lineTo(71, 59)
          ..lineTo(57, 59),
        0xffefba92,
        shade,
        Alignment.centerRight,
      );
      fill(
        start(60, 35)
          ..quadraticBezierTo(63, 37, 64, 40)
          ..lineTo(66, 36)
          ..lineTo(64, 37),
        0x31663625,
      );
      fill(
        start(55, 36)
          ..lineTo(59, 35)
          ..cubicTo(60, 43, 69, 43, 69, 35)
          ..lineTo(73, 36)
          ..lineTo(72, 51)
          ..lineTo(56, 51),
        ice,
        steel,
      );
      fill(
        start(55, 42)
          ..lineTo(55, 44)
          ..quadraticBezierTo(60, 51, 72, 48)
          ..lineTo(72, 51)
          ..lineTo(56, 51),
        0x77ffffff,
      );
      for (final side in const [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(64, 0);
        canvas.scale(side, 1);
        fill(
          start(1, 79)
            ..lineTo(10, 79)
            ..quadraticBezierTo(9, 87, 11, 94)
            ..quadraticBezierTo(12, 99, 10, 108)
            ..lineTo(6.5, 108)
            ..quadraticBezierTo(4, 101, 5, 94)
            ..lineTo(4, 92),
          tan,
          shade,
          Alignment.centerRight,
        );
        fill(
          start(7, 90)
            ..quadraticBezierTo(8, 94, 10, 93)
            ..quadraticBezierTo(7, 96, 7, 90),
          0x2b321828,
        );
        fill(
          start(5.5, 105)
            ..lineTo(11, 105)
            ..lineTo(11.5, 116)
            ..lineTo(7, 116),
          steel,
          ice,
          Alignment.centerRight,
        );
        oval(9.5, 107, .7, .25, ink);
        fill(
          start(6, 116)
            ..quadraticBezierTo(8, 113, 11.5, 115)
            ..cubicTo(18, 122, 9, 122, 6, 120)
            ..quadraticBezierTo(5, 119, 6, 116),
          ink,
          dark,
        );
        fill(
          start(-.1, 57)
            ..lineTo(7, 57)
            ..quadraticBezierTo(12, 62, 10, 81)
            ..lineTo(1.5, 82)
            ..lineTo(-.1, 77),
          dark,
          0xff151824,
          Alignment.centerRight,
        );
        canvas.translate(9, 37);
        if (pose == 3) canvas.rotate(.85);
        fill(
          start(0, -1)
            ..quadraticBezierTo(6, -4, 16, -5)
            ..cubicTo(21, -6, 20, -2, 16, -1)
            ..lineTo(5, 4)
            ..lineTo(-.25, 5),
          rim,
          shade,
          const Alignment(.1, .75),
        );
        fill(
          start(17, -5)
            ..cubicTo(9, -4, 6, 0, 3, 4)
            ..lineTo(5, 6)
            ..quadraticBezierTo(11, 2, 16, -1)
            ..quadraticBezierTo(19, -4, 17, -5),
          rim,
          shade,
          Alignment.bottomCenter,
        );
        fill(
          start(5, 2)
            ..quadraticBezierTo(10, -4, 17, -5)
            ..quadraticBezierTo(9, -4, 5, 2),
          rim,
        );
        dumbbell(4.5, 5, .08);
        canvas.restore();
      }

      fill(Path()..addRect(const Rect.fromLTRB(57, 57, 71, 59)), ink);
      oval(64, 25, 5.4, 6.3, dark);
      oval(64, 20, 3.2, 1.8, ink);
      fill(
        Path()..addOval(const Rect.fromLTRB(59, 22, 69, 34)),
        0xfff8c4a0,
        shade,
      );
      fill(
        start(59, 25)
          ..quadraticBezierTo(64, 22, 69, 25)
          ..lineTo(68, 21)
          ..quadraticBezierTo(64, 19, 60, 21),
        ice,
        steel,
      );
      for (final x in const [62.0, 66.0]) {
        oval(x, 25.5, 1, .2, shade);
        oval(x, 26.5, .6, .4, dark);
      }
      oval(64, 28.5, .65, .3, shade);
      oval(64, 27.6, .25, .65, 0x77ffeadb);
      fill(start(62, 30)..quadraticBezierTo(64, 33, 66, 30), 0xff9c2742);
      oval(64, 30, 1.25, .35, ice);
    }
  }

  @override
  bool shouldRepaint(_WorkoutPainter oldDelegate) => pose != oldDelegate.pose;
}
