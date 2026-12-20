part of 'galaxy_settings_health.dart';

// Coordinates are in the 3x artwork space. Keep the texture stable on repaint.
class _MindArtwork {
  _MindArtwork(this.canvas);
  final Canvas canvas;
  final _random = math.Random(25);
  final _paint = Paint();

  double jitter(double span) => _random.nextDouble() * span;

  Paint ink(int color) => _paint
    ..shader = null
    ..style = PaintingStyle.fill
    ..color = Color(color);

  void box(double x, double y, double w, double h, int color) =>
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), ink(color));

  void wash(
    Rect rect,
    List<int> colors, {
    List<double>? stops,
    bool horizontal = false,
  }) {
    canvas.drawRect(
      rect,
      ink(0xffffffff)
        ..shader = ui.Gradient.linear(
          rect.topLeft,
          horizontal ? rect.topRight : rect.bottomLeft,
          colors.map(Color.new).toList(),
          stops ?? _evenStops(colors.length),
        ),
    );
  }

  void oval(double x, double y, double rx, double ry, int color) =>
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
        ink(color),
      );

  void haze(
    double x,
    double y,
    double rx,
    double ry,
    int color, [
    double angle = 0,
  ]) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(angle);
    canvas.scale(rx, ry);
    canvas.drawCircle(
      Offset.zero,
      1,
      ink(0xffffffff)
        ..shader = ui.Gradient.radial(Offset.zero, 1, [
          Color(color),
          Color(color & 0xffffff),
        ]),
    );
    canvas.restore();
  }

  void line(double x, double y, double u, double v, double width, int color) =>
      canvas.drawLine(
        Offset(x, y),
        Offset(u, v),
        ink(color)..strokeWidth = width,
      );

  void vein(Path path, double width, int color) => canvas.drawPath(
    path,
    ink(color)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round,
  );
}

class _MistFlowerPainter extends CustomPainter {
  const _MistFlowerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1020, size.height / 840);
    const bounds = Rect.fromLTWH(0, 0, 1020, 840);
    canvas.clipRect(bounds);
    final a = _MindArtwork(canvas);
    a.wash(bounds, [0xff9e85e9, 0xffaa99e7, 0xff794bb0, 0xff563091]);
    a.haze(42, 28, 140, 290, 0xff7c48db);
    a.haze(470, 50, 450, 220, 0xffc8ceff, -.15);
    a.haze(730, 83, 205, 265, 0xffc4b5ec, .7);
    a.haze(80, 248, 245, 39, 0xaa59288e, .58);
    a.haze(105, 229, 215, 60, 0x88f8d6ff, .64);
    a.haze(205, 274, 105, 305, 0xff502293, -.35);
    a.haze(490, 293, 416, 56, 0x887052b9, -.86);
    a.haze(636, 350, 308, 88, 0xffead1fa, -.44);
    a.haze(879, 349, 237, 285, 0xff781c8c, -.6);
    a.haze(1001, 25, 170, 93, 0xff1a183c);

    // Curled, translucent petal edge and the folds radiating away from it.
    for (var i = 0; i < 36; i++) {
      final x = 78 + a.jitter(58);
      final y = 185 + a.jitter(125);
      final light = i.isEven;
      a.haze(
        x + 64,
        49,
        193,
        8 + a.jitter(20),
        light ? 0x377138c6 : 0x38cbe8ff,
        -1.48 + a.jitter(.98),
      );
      a.vein(
        Path()
          ..moveTo(x + a.jitter(45), -20)
          ..cubicTo(x - 50, 52, x + 9, 129, x + 7, y)
          ..quadraticBezierTo(x - 80, 313, x - 80, 448),
        .8 + a.jitter(5),
        light ? 0x20fbeaff : 0x19611a98,
      );
    }
    for (var i = 0; i < 18; i++) {
      a.haze(
        167 + a.jitter(376),
        a.jitter(112),
        198,
        10 + a.jitter(37),
        i.isEven ? 0x42d9e4ff : 0x247a4ac2,
        -.47 + a.jitter(.42),
      );
    }
    a.haze(120, 97, 26, 148, 0x9c552196, -.08);
    a.haze(102, 28, 8, 101, 0x8c330b85, .4);
    a.haze(1000, 386, 272, 216, 0xff350652);
    for (var i = 0; i < 30; i++) {
      final angle = a.jitter(math.pi);
      a.haze(
        987 + 184 * math.cos(angle),
        422 + 184 * math.sin(angle),
        207,
        7 + a.jitter(20),
        0x52bf7bed,
        angle,
      );
    }
    for (var i = 0; i < 17; i++) {
      a.haze(
        849 + a.jitter(197),
        a.jitter(180),
        22,
        60,
        0x99061136,
        a.jitter(1.7),
      );
    }

    const buds = [
      (616, 350, -.1),
      (595, 393, -.35),
      (675, 416, -.28),
      (688, 325, .2),
      (729, 390, .33),
      (803, 303, .52),
      (891, 66, 1.4),
      (915, 115, -.78),
      (971, 86, -.67),
      (997, 129, -1.12),
      (1021, 107, -1.46),
      (940, 158, 1.25),
      (903, 143, 1.02),
      (860, 169, -.76),
      (818, 172, .88),
      (924, 189, 1.5),
      (986, 186, -.42),
      (914, 234, 1.18),
      (1001, 226, -1.25),
      (952, 254, 1.26),
      (943, 292, -.63),
      (986, 311, .24),
      (985, 435, -.16),
      (874, 449, -.26),
    ];
    for (final (x, y, _) in buds) {
      final stem = Path()
        ..moveTo(1016, 453)
        ..quadraticBezierTo(
          x * .85 + 151,
          y * .26 + 303,
          x.toDouble(),
          y.toDouble(),
        );
      a.vein(stem, 24, 0x227c157c);
      a.vein(stem, 13, 0x69531781);
      a.vein(stem, 6, 0x779355cb);
      a.vein(stem, 2, 0x7094b5ff);
    }
    for (final (i, (x, y, angle)) in buds.indexed) {
      canvas.save();
      canvas.translate(x.toDouble(), y.toDouble());
      canvas.rotate(angle);
      a.haze(0, 3, 54, 31, 0xff100631);
      if (i > 1 && i != 6) {
        a.oval(0, 0, 31, 15, 0xff100632);
        a.oval(1, -6, 27, 9, 0xff252059);
        a.oval(-2, -2, 29, 6, 0xff100b3c);
        a.haze(-8, -14, 29, 7, 0xff96c7ef);
        for (var k = 0; k < 45; k++) {
          final t = a.jitter(6.283);
          final r = .71 + a.jitter(.45);
          a.oval(
            30 * r * math.cos(t),
            15 * r * math.sin(t),
            1 + a.jitter(3),
            1 + a.jitter(2),
            math.sin(t) < -.6 ? 0x669eade4 : 0x77502885,
          );
        }
      }
      canvas.restore();
    }
    a.wash(
      bounds,
      [
        0x00553196,
        0x00553196,
        0x26553196,
        0xed593395,
        0xff593395,
        0xff593395,
        0xff593395,
      ],
      stops: [0, .27, .39, .635, .756, .87, 1],
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MistFlowerPainter oldDelegate) => false;
}

class _MindScenePainter extends CustomPainter {
  const _MindScenePainter(this.index);
  final int index;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 210, size.height / 210);
    canvas.clipRect(const Rect.fromLTWH(0, 0, 210, 210));
    final art = _MindArtwork(canvas);
    switch (index) {
      case 0:
        _lake(art);
      case 1:
        _bedroom(art);
      default:
        _garden(art);
    }
    canvas.restore();
  }

  void _lake(_MindArtwork a) {
    a.wash(
      const Rect.fromLTWH(0, 0, 210, 210),
      [0xffb3afc8, 0xfff7e8e6, 0xffffbc96, 0xff56496a, 0xff02384b, 0xff01536b],
      stops: [0, .23, .38, .49, .69, 1],
    );
    a.haze(155, 199, 113, 30, 0xffafb3bd, -.37);
    a.haze(190, 155, 60, 14, 0xffa9adb4, -.15);
    for (var i = 0; i < 26; i++) {
      a.haze(30 + a.jitter(70), 6 + a.jitter(29), 18, 7, 0x70805d73, .52);
      a.line(150, 62 + a.jitter(30), 210, 65 + a.jitter(25), 1, 0x33ae6484);
      final x = 47 + a.jitter(130);
      a.haze(x, 225 - .4 * x + a.jitter(19), 4, 13, 0x6900293f, .36);
    }

    const ridge = [
      46,
      39,
      40,
      34,
      29,
      34,
      28,
      35,
      26,
      33,
      39,
      52,
      51,
      47,
      54,
      62,
      74,
      91,
      95,
      103,
    ];
    final mountain = Path()..moveTo(0, 173);
    for (var i = 0; i <= 210; i++) {
      final f = i / 210 * (ridge.length - 1);
      final k = f.floor();
      final y = ridge[k] + (ridge[f.ceil()] - ridge[k]) * (f - k) + a.jitter(3);
      mountain.lineTo(i.toDouble(), y);
    }
    mountain
      ..lineTo(210, 143)
      ..cubicTo(118, 146, 124, 158, 0, 173)
      ..close();
    a.canvas.save();
    a.canvas.clipPath(mountain);
    a.wash(const Rect.fromLTWH(0, 0, 210, 175), [
      0xff465068,
      0xff1e2736,
      0xff0c141f,
      0xff090f16,
    ]);
    for (var i = 0; i < ridge.length; i++) {
      final x = i * 11.1;
      final y = ridge[i].toDouble();
      a.canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..relativeLineTo(24, 34)
          ..relativeLineTo(22, 9)
          ..relativeLineTo(-22, -4)
          ..close(),
        a.ink(0x64202a3b),
      );
      for (var j = 0; j < 29; j++) {
        final u = x - a.jitter(42);
        final v = y + (x - u) * .48 + a.jitter(31);
        a.line(
          u,
          v,
          u - 3 - a.jitter(9),
          v + 2 + a.jitter(4),
          .3 + a.jitter(1.5),
          j % 3 == 0 ? 0x770c1422 : 0x52bbc3d3,
        );
      }
    }
    a.haze(22, 132, 104, 46, 0xff090e15, .4);
    a.canvas.restore();
    for (var i = 90; i < 210; i++) {
      final y = 213 - (i - 90) * .32;
      a.line(i.toDouble(), 211, i.toDouble(), y - a.jitter(7), 1.6, 0xff111419);
    }
  }

  void _bedroom(_MindArtwork a) {
    a.wash(const Rect.fromLTWH(0, 0, 210, 210), [
      0xff2a193c,
      0xff4c3352,
      0xff18122e,
      0xff100c21,
    ], horizontal: true);
    a.box(44, 4, 124, 119, 0xff110d27);
    a.wash(
      const Rect.fromLTWH(57, 14, 104, 97),
      [0xff05112b, 0xff0b3145, 0xff705071, 0xff080718, 0xff020614],
      stops: [0, .23, .59, .66, 1],
    );
    a.haze(113, 65, 30, 25, 0xffefa265);
    a.oval(113, 65, 2.5, 2.5, 0xfffffbd8);
    for (var i = 0; i < 120; i++) {
      a.oval(57 + a.jitter(104), 15 + a.jitter(38), .6, .6, 0x77bddeec);
      a.oval(
        57 + a.jitter(104),
        81 + a.jitter(28),
        .4 + a.jitter(1.8),
        .7,
        i % 3 == 0 ? 0x99f79a35 : 0x667e423e,
      );
    }
    for (final x in [51.0, 86.0, 123.0, 160.0]) {
      a.box(x, 11, 7, 109, 0xff221b3a);
      a.box(x, 16, 1, 99, 0xff423657);
    }
    a.box(53, 46, 112, 6, 0xff1e1734);
    a.box(48, 117, 120, 6, 0xff34305a);
    a.box(181, 28, 23, 29, 0xff07081c);
    a.box(184, 31, 17, 22, 0xff1c1731);
    a.box(187, 35, 11, 14, 0xff0f1027);
    for (var i = 0; i < 16; i++) {
      final x = 140 + a.jitter(29);
      final y = 37 + a.jitter(57);
      a.line(155, 104, x, y, 1, 0xff111329);
      a.haze(x, y, 12, 6, 0xff3a426b);
      a.oval(x, y, 5, 7, 0xff0a0d21);
    }
    a.box(148, 102, 15, 17, 0xff060821);
    a.haze(57, 100, 56, 55, 0xc3fa9b56);
    a.haze(35, 89, 6, 64, 0x88f7bc85);
    a.box(65, 104, 3, 12, 0xff452341);
    a.box(59, 115, 15, 2, 0xff271628);
    a.oval(66, 98, 10, 10, 0xffffe9d6);
    a.haze(66, 98, 24, 23, 0xffe7eafa);
    a.wash(const Rect.fromLTWH(0, 139, 210, 71), [
      0xff17112e,
      0xff07091e,
      0xff030516,
    ]);
    a.oval(58, 148, 30, 20, 0xff201734);
    for (var i = 0; i < 165; i++) {
      final x = a.jitter(185);
      final y = 140 + a.jitter(32) + x * .04 - (x > 30 && x < 78 ? 9 : 0);
      a.haze(
        x,
        y,
        8 + a.jitter(18),
        2 + a.jitter(4),
        i.isEven ? 0x99483676 : 0xc7080518,
        a.jitter(.8) - .4,
      );
    }
  }

  void _garden(_MindArtwork a) {
    a.wash(const Rect.fromLTWH(0, 0, 210, 210), [
      0xffd6edef,
      0xfffaf9ee,
      0xff9297a2,
      0xfffcf3de,
      0xffd2c3aa,
    ], horizontal: true);
    for (var i = 0; i < 6; i++) {
      final x = 35.0 * i;
      a.box(x, 0, 2, 166, 0x77646b72);
      a.box(x + 3, 0, 1, 166, 0xbaffffff);
      for (var j = 0; j < 4; j++) {
        final y = 27.0 + j * 40;
        a.box(x, y, 35, 3, 0x7798a3a8);
        a.line(x, y, x + 35, y - 31, 3, 0xaaffffff);
        if (i < 2) a.line(x, y, x + 35, y + 35, 3, 0xddffffff);
      }
    }
    for (var i = 0; i < 52; i++) {
      a.line(128, 8 + i * 2.5, 210, i * 2.5, 1, 0x558b776a);
    }
    a.haze(170, 32, 104, 110, 0xfffff1ce);
    a.haze(182, 14, 61, 90, 0xffffffff);
    a.box(0, 133, 210, 35, 0xff48531e);
    for (var i = 0; i < 40; i++) {
      final x = a.jitter(210);
      final y = 122 + a.jitter(27);
      a.oval(x, y + 7, 13, 17, 0xff2e3a0b);
      for (var j = 0; j < 19; j++) {
        a.oval(
          x + a.jitter(22) - 11,
          y + a.jitter(24) - 12,
          1 + a.jitter(3),
          1 + a.jitter(3),
          const [0xaabacf22, 0xbb53670c, 0xff253607, 0x9969860c][j % 4],
        );
      }
    }
    a.haze(199, 121, 100, 98, 0xb5ffffec);
    a.wash(const Rect.fromLTWH(0, 167, 210, 43), [
      0xffdcdfcf,
      0xff99937a,
      0xff685c41,
    ]);
    a.box(100, 167, 8, 43, 0x91fffbee);
    for (var i = 0; i < 6; i++) {
      final x = 6 + i * 33.0;
      a.box(x, 0, 1, 168, 0x99141e26);
      a.box(x + 1, 0, 1, 168, 0x99eeeede);
      for (var j = 0; j < 4; j++) {
        a.oval(x, 37.0 + j * 37, 2, 2, 0x88514d42);
      }
    }
    for (final x in [-2.0, 146.0]) {
      final y = x < 0 ? 174.0 : 183.0;
      a.haze(x + 22, y + 11, 61, 7, 0xe7332515);
      a.box(x, y, 72, 5, 0xff18140e);
      a.box(x + 15, y + 4, 3, 8, 0xff22150a);
      a.box(x + 53, y + 4, 3, 8, 0xff241a12);
    }
  }

  @override
  bool shouldRepaint(_MindScenePainter oldDelegate) =>
      oldDelegate.index != index;
}
