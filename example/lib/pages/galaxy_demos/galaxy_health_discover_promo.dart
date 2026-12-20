part of 'galaxy_settings_health.dart';

class _MovementBannerPainter extends CustomPainter {
  const _MovementBannerPainter();

  Paint _ink(int color) => Paint()..color = Color(color);

  Paint _wash(
    double x,
    double y,
    double u,
    double v,
    List<int> colors, [
    List<double>? stops,
  ]) => Paint()
    ..shader = ui.Gradient.linear(
      Offset(x, y),
      Offset(u, v),
      colors.map(Color.new).toList(),
      stops ?? _evenStops(colors.length),
    );

  void _line(Canvas c, Path path, int color, double width) {
    c.drawPath(
      path,
      _ink(color)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 310, size.height / 175);
    const frame = Rect.fromLTWH(0, 0, 310, 175);
    canvas.clipRect(frame);
    canvas.drawRect(
      frame,
      _wash(186, 0, 217, 148, [0xff4ba5db, 0xff84c1ea, 0xffcee5f5]),
    );
    canvas.drawRect(frame, _wash(233, 6, 307, 3, [0x00b0d7f6, 0x4db0d7f6]));
    _shore(canvas);
    _legs(canvas);
    _farArm(canvas);
    _torso(canvas);
    _nearArm(canvas);
    _portrait(canvas);
    canvas.drawRect(
      frame,
      _wash(
        17,
        90,
        245,
        66,
        [0xff063f62, 0xcd09456b, 0x80134f73, 0x44195a80, 0x00054167],
        [0, .22, .5, .72, 1],
      ),
    );
    canvas.restore();
  }

  void _shore(Canvas c) {
    c.drawRect(
      const Rect.fromLTRB(0, 134, 310, 151),
      _wash(0, 134, 0, 148, [0xff91c9df, 0xffc8e6e9, 0xfff8fafa]),
    );
    for (var i = 0; i < 20; i++) {
      final x = (i * 53 % 151) + 158.0;
      final y = 135.0 + i % 7;
      c.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: 3.0 + i % 9, height: .6),
        _ink(0x90ffffff),
      );
    }
    c.drawPath(
      Path()
        ..moveTo(0, 146)
        ..quadraticBezierTo(210, 156, 310, 143)
        ..lineTo(310, 175)
        ..lineTo(0, 175)
        ..close(),
      _wash(0, 145, 0, 175, [0xfff5e9da, 0xffd7c5af]),
    );
    c.drawPath(
      Path()
        ..moveTo(80, 145)
        ..lineTo(310, 155)
        ..lineTo(310, 175)
        ..lineTo(157, 175)
        ..close(),
      _wash(135, 167, 302, 147, [0xff344d5e, 0xff86929b, 0xffb7bdc1]),
    );
    for (var x = 164.0; x < 310; x += 2) {
      c.drawLine(
        Offset(x - 25, 155),
        Offset(x, 175),
        _ink(0x25ffffff)..strokeWidth = .4,
      );
    }
    c.drawOval(
      const Rect.fromLTWH(88, 144, 176, 17),
      _ink(0xc20e2b40)
        ..maskFilter = const ui.MaskFilter.blur(BlurStyle.normal, 4),
    );
    c.drawPath(
      Path()
        ..moveTo(128, 153)
        ..lineTo(310, 161)
        ..lineTo(310, 179)
        ..lineTo(176, 168)
        ..close(),
      _ink(0xb6152634)
        ..maskFilter = const ui.MaskFilter.blur(BlurStyle.normal, 1.7),
    );
  }

  void _legs(Canvas c) {
    c.drawPath(
      Path()
        ..moveTo(146, 146)
        ..quadraticBezierTo(128, 139, 122, 149)
        ..lineTo(110, 146)
        ..quadraticBezierTo(115, 125, 148, 135)
        ..close(),
      _ink(0xffb38771),
    );
    c.drawPath(
      Path()
        ..moveTo(165, 130)
        ..quadraticBezierTo(168, 119, 157, 94)
        ..lineTo(167, 93)
        ..lineTo(185, 130)
        ..close(),
      _wash(161, 113, 175, 108, [0xff985d47, 0xfff6c5a5]),
    );
    c.drawPath(
      Path()
        ..moveTo(158, 99)
        ..lineTo(148, 81)
        ..cubicTo(147, 74, 158, 73, 162, 81)
        ..lineTo(171, 89)
        ..quadraticBezierTo(173, 93, 167, 99)
        ..close(),
      _wash(154, 91, 164, 82, [0xff586e7b, 0xffd5dedf, 0xffffffff]),
    );
    c.drawPath(
      Path()
        ..moveTo(125, 141)
        ..cubicTo(145, 139, 151, 113, 184, 122)
        ..lineTo(192, 154)
        ..quadraticBezierTo(154, 160, 125, 148)
        ..close(),
      _wash(153, 125, 162, 154, [0xff6695aa, 0xff234864, 0xff112e46]),
    );
    c.drawPath(
      Path()
        ..moveTo(170, 120)
        ..quadraticBezierTo(158, 141, 177, 155)
        ..lineTo(189, 155)
        ..lineTo(183, 121)
        ..close(),
      _ink(0xff5594ad),
    );
  }

  void _farArm(Canvas c) {
    c.drawPath(
      Path()
        ..moveTo(247, 107)
        ..lineTo(253, 84)
        ..cubicTo(276, 83, 276, 98, 278, 114)
        ..lineTo(287, 144)
        ..quadraticBezierTo(289, 151, 302, 151)
        ..lineTo(316, 156)
        ..lineTo(316, 161)
        ..lineTo(302, 158)
        ..quadraticBezierTo(304, 166, 297, 163)
        ..lineTo(278, 159)
        ..quadraticBezierTo(271, 158, 269, 151)
        ..lineTo(256, 112)
        ..close(),
      _wash(260, 133, 285, 123, [
        0xff8c4937,
        0xffca8161,
        0xfffabf99,
        0xffffe2c8,
      ]),
    );
    c.drawPath(
      Path()
        ..moveTo(271, 155)
        ..quadraticBezierTo(277, 146, 288, 146)
        ..quadraticBezierTo(288, 151, 299, 151)
        ..lineTo(308, 161)
        ..lineTo(300, 160)
        ..quadraticBezierTo(301, 165, 295, 163)
        ..lineTo(278, 159)
        ..close(),
      _wash(285, 148, 282, 161, [0xffefab85, 0xff8c4f3f]),
    );
    _line(
      c,
      Path()
        ..moveTo(291, 155)
        ..quadraticBezierTo(296, 155, 300, 161),
      0xffb26b55,
      1.4,
    );
  }

  void _torso(Canvas c) {
    c.drawPath(
      Path()
        ..moveTo(172, 128)
        ..lineTo(211, 84)
        ..lineTo(230, 76)
        ..lineTo(252, 80)
        ..lineTo(253, 110)
        ..lineTo(218, 154)
        ..quadraticBezierTo(175, 162, 172, 128),
      _wash(218, 88, 235, 147, [
        0xff763e34,
        0xffe2966d,
        0xffa2543e,
        0xff733e34,
      ]),
    );
    c.drawPath(
      Path()
        ..moveTo(222, 97)
        ..quadraticBezierTo(230, 81, 228, 66)
        ..lineTo(253, 82)
        ..lineTo(244, 108)
        ..quadraticBezierTo(225, 109, 222, 97),
      _wash(238, 84, 231, 111, [0xff94432f, 0xffc37658, 0x00e19b77]),
    );
    _line(
      c,
      Path()
        ..moveTo(236, 110)
        ..quadraticBezierTo(239, 106, 246, 104),
      0x88ffdab4,
      1.8,
    );
    c.drawPath(
      Path()
        ..moveTo(176, 125)
        ..quadraticBezierTo(207, 114, 215, 80)
        ..lineTo(224, 79)
        ..cubicTo(221, 104, 208, 135, 232, 132)
        ..quadraticBezierTo(251, 129, 253, 85)
        ..lineTo(258, 85)
        ..lineTo(260, 111)
        ..cubicTo(245, 123, 246, 150, 212, 151)
        ..quadraticBezierTo(185, 151, 176, 125),
      _wash(220, 90, 237, 148, [
        0xff193446,
        0xff435b69,
        0xff607480,
        0xff223744,
      ]),
    );
    _line(
      c,
      Path()
        ..moveTo(224, 81)
        ..cubicTo(221, 104, 208, 135, 232, 132)
        ..quadraticBezierTo(251, 129, 253, 86),
      0xffd2dbd9,
      1.6,
    );
    _line(
      c,
      Path()
        ..moveTo(221, 82)
        ..cubicTo(218, 106, 202, 141, 235, 135),
      0x77405a65,
      1.3,
    );
    _line(
      c,
      Path()
        ..moveTo(256, 87)
        ..lineTo(258, 109),
      0x99f5f6ee,
      1.4,
    );
  }

  void _nearArm(Canvas c) {
    c.drawPath(
      Path()
        ..moveTo(208, 114)
        ..cubicTo(219, 100, 216, 79, 199, 80)
        ..cubicTo(181, 80, 185, 104, 181, 118)
        ..quadraticBezierTo(177, 128, 179, 150)
        ..quadraticBezierTo(178, 166, 190, 167)
        ..lineTo(203, 148)
        ..quadraticBezierTo(208, 127, 208, 114),
      _wash(177, 115, 212, 121, [
        0xffa45540,
        0xffd08964,
        0xfff5b48b,
        0xffffd0a9,
      ]),
    );
    c.drawPath(
      Path()
        ..moveTo(180, 131)
        ..quadraticBezierTo(192, 120, 202, 121)
        ..quadraticBezierTo(203, 125, 207, 126)
        ..lineTo(202, 151)
        ..lineTo(181, 158)
        ..close(),
      _wash(183, 145, 206, 136, [0x00ffe6c8, 0xd0ffe6c8]),
    );
    c.drawPath(
      Path()
        ..moveTo(179, 150)
        ..quadraticBezierTo(188, 140, 205, 148)
        ..cubicTo(224, 156, 239, 151, 259, 158)
        ..quadraticBezierTo(278, 158, 304, 178)
        ..lineTo(246, 178)
        ..lineTo(235, 171)
        ..lineTo(192, 168)
        ..quadraticBezierTo(179, 168, 179, 150),
      _wash(229, 150, 226, 171, [
        0xffffd7b8,
        0xffecac88,
        0xffbe7658,
        0xff894534,
      ]),
    );
    for (var i = 0; i < 4; i++) {
      final x = 240.0 + i * 8;
      final y = 166.0 - i * 1.5;
      _line(
        c,
        Path()
          ..moveTo(x, y)
          ..quadraticBezierTo(x + 10, y, x + 21 + 3 * i, 177),
        0xffb46c56,
        6,
      );
      _line(
        c,
        Path()
          ..moveTo(x, y - 1)
          ..quadraticBezierTo(x + 10, y - 1, x + 23 + 3 * i, 177),
        0xffffc6a3,
        5.4,
      );
    }
  }

  void _portrait(Canvas c) {
    c.save();
    c.translate(246, 63);
    c.rotate(.1);
    // Windblown hair tied back above the nape.
    c.drawOval(
      const Rect.fromLTWH(-36, -30, 25, 26),
      _wash(-32, -29, -27, -9, [0xff465465, 0xff152133]),
    );
    c.drawPath(
      Path()
        ..moveTo(-21, 19)
        ..cubicTo(-33, 11, -39, -11, -22, -25)
        ..quadraticBezierTo(-8, -43, 8, -34)
        ..cubicTo(24, -36, 31, -20, 30, -10)
        ..quadraticBezierTo(31, -6, 36, -7)
        ..quadraticBezierTo(33, -4, 29, -5)
        ..quadraticBezierTo(30, 7, 19, 16)
        ..close(),
      _wash(-20, -7, 23, -27, [0xff111c29, 0xff1c2434, 0xff4c3938, 0xff946859]),
    );
    c.drawOval(const Rect.fromLTWH(-26, -1, 10, 15), _ink(0xffd78465));
    c.drawOval(const Rect.fromLTWH(17, -3, 9, 14), _ink(0xffffc4a0));
    c.drawPath(
      Path()
        ..moveTo(-21, -4)
        ..quadraticBezierTo(-21, -28, 1, -27)
        ..quadraticBezierTo(22, -25, 22, -5)
        ..cubicTo(23, 12, 13, 30, 3, 30)
        ..cubicTo(-7, 30, -21, 16, -21, -4),
      _wash(-20, 9, 21, 0, [0xffbb6852, 0xffed9f7c, 0xffffbe96, 0xffffddbc]),
    );
    c.drawPath(
      Path()
        ..moveTo(-23, 0)
        ..lineTo(-25, -20)
        ..lineTo(-6, -31)
        ..lineTo(11, -31)
        ..quadraticBezierTo(24, -26, 24, -2)
        ..quadraticBezierTo(20, -7, 16, -16)
        ..lineTo(18, -11)
        ..quadraticBezierTo(10, -15, 6, -24)
        ..quadraticBezierTo(-1, -13, -11, -13)
        ..quadraticBezierTo(-6, -16, -5, -22)
        ..quadraticBezierTo(-9, -15, -16, -12)
        ..quadraticBezierTo(-21, -6, -21, 4)
        ..close(),
      _wash(-16, -17, 20, -24, [0xff14202d, 0xff272434, 0xff634337]),
    );
    _line(
      c,
      Path()
        ..moveTo(-29, -3)
        ..cubicTo(-28, -26, -5, -39, 6, -31)
        ..moveTo(-21, -15)
        ..quadraticBezierTo(-9, -25, -9, -29),
      0x665c6679,
      1.4,
    );
    _line(
      c,
      Path()
        ..moveTo(5, -30)
        ..cubicTo(9, -44, 26, -34, 27, -24)
        ..moveTo(4, -28)
        ..quadraticBezierTo(3, -16, -5, -11)
        ..moveTo(-19, -21)
        ..quadraticBezierTo(-27, -10, -37, -10),
      0xff302635,
      .85,
    );
    _line(
      c,
      Path()
        ..moveTo(10, -31)
        ..quadraticBezierTo(23, -29, 27, -15)
        ..moveTo(14, -26)
        ..quadraticBezierTo(20, -12, 34, -11),
      0x99ffcb99,
      1,
    );
    for (final side in [-1.0, 1.0]) {
      c.save();
      c.translate(1, 0);
      c.scale(side, 1);
      c.drawCircle(
        const Offset(13, 5),
        8,
        Paint()
          ..shader = ui.Gradient.radial(const Offset(13, 5), 8, const [
            Color(0x88f47669),
            Color(0x00f47669),
          ]),
      );
      _line(
        c,
        Path()
          ..moveTo(5, -9)
          ..quadraticBezierTo(11, -13, 16, -9),
        0xff603b36,
        1.7,
      );
      c.drawPath(
        Path()
          ..moveTo(4, -1)
          ..quadraticBezierTo(10, -9, 17, -3)
          ..lineTo(15, -3)
          ..quadraticBezierTo(10, -5, 4, -1),
        _ink(0xff33222a),
      );
      _line(
        c,
        Path()
          ..moveTo(7, -.5)
          ..quadraticBezierTo(10, -2, 13, -1),
        0x85fff1ce,
        1.2,
      );
      _line(
        c,
        Path()
          ..moveTo(12, 8)
          ..quadraticBezierTo(14, 10, 13, 14),
        0x77b95f4b,
        .9,
      );
      c.restore();
    }
    c.drawPath(
      Path()
        ..moveTo(0, -3)
        ..lineTo(4, 5)
        ..quadraticBezierTo(0, 8, -3, 5)
        ..close(),
      _wash(0, 3, 0, 7, [0x00b35641, 0xffbe634c]),
    );
    _line(
      c,
      Path()
        ..moveTo(2, -2)
        ..lineTo(4, 3),
      0x99fff2d8,
      1.7,
    );
    c.drawPath(
      Path()
        ..moveTo(-10, 10)
        ..quadraticBezierTo(-1, 8, 2, 9)
        ..quadraticBezierTo(6, 8, 13, 10)
        ..cubicTo(9, 26, -4, 26, -10, 10),
      _ink(0xffc24e43),
    );
    c.drawPath(
      Path()
        ..moveTo(-9, 10)
        ..quadraticBezierTo(1, 9, 12, 10)
        ..cubicTo(8, 23, -4, 23, -9, 10),
      _ink(0xff55222a),
    );
    c.drawPath(
      Path()
        ..moveTo(-7, 10)
        ..quadraticBezierTo(2, 9, 10, 10)
        ..lineTo(8, 13.5)
        ..quadraticBezierTo(2, 15, -5, 13.5)
        ..close(),
      _ink(0xfffff9eb),
    );
    c.drawPath(
      Path()
        ..moveTo(-3, 18)
        ..quadraticBezierTo(2, 15, 6, 18)
        ..quadraticBezierTo(2, 21, -3, 18),
      _ink(0xffe57c75),
    );
    _line(
      c,
      Path()
        ..moveTo(0, 24)
        ..quadraticBezierTo(4, 25, 7, 23),
      0x66ffebd7,
      2,
    );
    c.drawCircle(const Offset(-22, 11), 1.5, _ink(0xffffe9ad));
    c.restore();
  }

  @override
  bool shouldRepaint(_MovementBannerPainter oldDelegate) => false;
}
