import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/one_ui_theme.dart';
import 'one_ui_icon_data.dart';
import 'one_ui_icon_theme.dart';
import 'one_ui_icons.dart';

/// Paints a One UI vector icon without an icon font or SVG dependency.
class OneUiIcon extends StatelessWidget {
  /// Paints a glyph using an explicit size and color when supplied, otherwise
  /// resolving them from the surrounding icon themes.
  const OneUiIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
    this.textDirection,
    this.matchTextDirection,
  }) : assert(size == null || (size >= 0 && size < double.infinity));

  /// Vector glyph to paint, such as a shape from [OneUiIcons].
  final OneUiIconData icon;

  /// Side length of the square icon box in logical pixels.
  final double? size;

  /// Tint applied to the vector paths. Inherited icon opacity also applies.
  final Color? color;

  /// Accessible description for a meaningful standalone icon.
  final String? semanticLabel;

  /// Overrides ambient direction for glyph mirroring and the semantic label.
  final TextDirection? textDirection;

  /// Overrides the glyph's default RTL mirroring policy.
  final bool? matchTextDirection;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiIconTheme.maybeOf(context);
    // IconTheme.of fills absent fields with black/24. Read the ambient
    // data before those defaults mask the One UI color scheme.
    final flutterTheme = context
        .dependOnInheritedWidgetOfExactType<IconTheme>()
        ?.data
        .resolve(context);
    final resolvedSize = size ?? theme?.size ?? flutterTheme?.size ?? 24.0;
    final baseColor =
        color ??
        theme?.color ??
        flutterTheme?.color ??
        OneUiTheme.of(context).colorScheme.onSurface;
    final opacity = theme?.opacity ?? flutterTheme?.opacity ?? 1.0;
    final resolvedColor = baseColor.withValues(alpha: baseColor.a * opacity);
    final direction = textDirection ?? Directionality.maybeOf(context);
    final mirror =
        (matchTextDirection ?? icon.matchTextDirection) &&
        direction == TextDirection.rtl;
    return Semantics(
      label: semanticLabel,
      textDirection: direction ?? TextDirection.ltr,
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: resolvedSize,
          child: CustomPaint(
            painter: _OneUiIconPainter(icon, resolvedColor, mirror),
          ),
        ),
      ),
    );
  }
}

class _OneUiIconPainter extends CustomPainter {
  const _OneUiIconPainter(this.icon, this.color, this.mirror);
  final OneUiIconData icon;
  final Color color;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || color.a == 0) return;
    final scale = math.min(
      size.width / icon.viewBoxWidth,
      size.height / icon.viewBoxHeight,
    );
    canvas.save();
    canvas.translate(
      (size.width - icon.viewBoxWidth * scale) / 2,
      (size.height - icon.viewBoxHeight * scale) / 2,
    );
    canvas.scale(scale);
    if (mirror) {
      canvas.translate(icon.viewBoxWidth, 0);
      canvas.scale(-1, 1);
    }
    // Apply alpha to the composited glyph, so overlapping pieces do not
    // become darker than the rest of the icon.
    final translucent = color.a < 1;
    if (translucent) {
      canvas.saveLayer(null, Paint()..color = color);
    }
    final fill = Paint()..color = color.withValues(alpha: 1);
    final stroke = Paint()
      ..color = fill.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = icon.strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final paths = icon.parsedPaths;
    for (var i = 0; i < paths.length; i++) {
      canvas.drawPath(
        paths[i],
        icon.strokePathIndices.contains(i) ? stroke : fill,
      );
    }
    if (translucent) canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OneUiIconPainter oldDelegate) =>
      icon != oldDelegate.icon ||
      color != oldDelegate.color ||
      mirror != oldDelegate.mirror;
}

/// A trailing disclosure chevron that follows reading direction.
class OneUiChevron extends StatelessWidget {
  /// Creates a directional disclosure indicator, commonly placed at the end
  /// of a row that opens a detail page.
  const OneUiChevron({
    super.key,
    this.size = 16,
    this.color,
    this.semanticLabel,
  });

  /// Side length of the chevron's icon box in logical pixels.
  final double size;

  /// Optional tint. Defaults to the theme's secondary surface foreground.
  final Color? color;

  /// Accessible description when the chevron itself conveys information.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => OneUiIcon(
    OneUiIcons.chevronRight,
    size: size,
    color: color ?? OneUiTheme.of(context).colorScheme.onSurfaceVariant,
    semanticLabel: semanticLabel,
    matchTextDirection: true,
  );
}
