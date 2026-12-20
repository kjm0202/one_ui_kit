import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The edge of a scrollable category strip follows the toolbar as it floats.
/// The rest of the control group stays clear of this fade.
class CategoryToolbar extends InheritedWidget {
  const CategoryToolbar({
    super.key,
    required this.edgeColor,
    required super.child,
  });

  static const dark = Color(0xFF3A3A3D);
  static const light = Color(0xFFFCFCFF);

  final Color edgeColor;

  static Color? edgeColorOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CategoryToolbar>()?.edgeColor;

  @override
  bool updateShouldNotify(CategoryToolbar oldWidget) =>
      oldWidget.edgeColor != edgeColor;
}

/// Paint over the hidden end of the tabs, including their badges. The S25
/// fades over 48 dp, up to the rounded outer edge of the floating surface.
class CategoryEdgePainter extends CustomPainter {
  CategoryEdgePainter(this.controller, this.color) : super(repaint: controller);

  final ScrollController controller;
  final Color color;

  static double extent(double width) => math.min(48, width / 4);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || controller.positions.length != 1) return;
    final position = controller.position;
    if (!position.hasContentDimensions) return;
    final reversed = position.axisDirection == AxisDirection.left;
    final width = extent(size.width);
    void fade(bool left, double hidden) {
      if (hidden <= 0) return;
      final rect = Rect.fromLTWH(
        left ? 0 : size.width - width,
        0,
        width,
        size.height,
      );
      final gradient = LinearGradient(
        begin: left ? Alignment.centerRight : Alignment.centerLeft,
        end: left ? Alignment.centerLeft : Alignment.centerRight,
        colors: [
          color.withValues(alpha: 0),
          color.withValues(alpha: color.a * math.min(1, hidden / 4)),
        ],
      );
      canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
    }

    fade(!reversed, position.extentBefore);
    fade(reversed, position.extentAfter);
  }

  @override
  bool shouldRepaint(CategoryEdgePainter oldDelegate) =>
      oldDelegate.controller != controller || oldDelegate.color != color;
}
