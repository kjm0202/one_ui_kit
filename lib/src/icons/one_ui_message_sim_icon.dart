import 'package:flutter/widgets.dart';

/// The colored SIM marker shown beside a conversation title.
class OneUiMessageSimIcon extends StatelessWidget {
  /// Creates the SIM marker used beside a conversation title or in the
  /// message composer.
  const OneUiMessageSimIcon({super.key, this.sim = 1, this.color});

  /// SIM identifier used to choose a default tint. Identifier 1 is blue,
  /// other values are teal.
  final int sim;

  /// Overrides the tint chosen from [sim].
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(16),
    painter: _SimPainter(
      color ?? (sim == 1 ? const Color(0xFF387AFF) : const Color(0xFF00A287)),
    ),
  );
}

class _SimPainter extends CustomPainter {
  const _SimPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 16, size.height / 16);
    final outline = Path()
      ..moveTo(3.5, .25)
      ..lineTo(10, .25)
      ..quadraticBezierTo(10.8, .25, 11.4, .85)
      ..lineTo(14.1, 3.55)
      ..quadraticBezierTo(14.75, 4.2, 14.75, 5)
      ..lineTo(14.75, 13.6)
      ..quadraticBezierTo(14.75, 15.75, 12.5, 15.75)
      ..lineTo(3.5, 15.75)
      ..quadraticBezierTo(1.25, 15.75, 1.25, 13.6)
      ..lineTo(1.25, 2.4)
      ..quadraticBezierTo(1.25, .25, 3.5, .25)
      ..close();
    canvas.drawPath(outline, Paint()..color = color);
    canvas.drawPath(
      outline,
      Paint()
        ..color = const Color(0xFF999999)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .5,
    );
    final ink = Paint()..color = const Color(0xFFFAFAFF);
    canvas.drawCircle(const Offset(8, 5.85), 1.85, ink);
    canvas.drawPath(
      Path()
        ..moveTo(4.7, 11.3)
        ..cubicTo(4.7, 7.65, 11.3, 7.65, 11.3, 11.3)
        ..quadraticBezierTo(11.3, 12, 10.6, 12)
        ..lineTo(5.4, 12)
        ..quadraticBezierTo(4.7, 12, 4.7, 11.3),
      ink,
    );
  }

  @override
  bool shouldRepaint(_SimPainter oldDelegate) => oldDelegate.color != color;
}
