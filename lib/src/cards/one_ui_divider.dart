import 'package:flutter/widgets.dart';

import '../foundation/one_ui_theme.dart';

/// A themed horizontal or vertical separator.
class OneUiDivider extends StatelessWidget {
  /// Creates a separator along [axis].
  const OneUiDivider({
    super.key,
    this.axis = Axis.horizontal,
    this.height,
    this.width,
    this.thickness,
    this.indent = 0,
    this.endIndent = 0,
    this.color,
  }) : assert(height == null || height >= 0),
       assert(width == null || width >= 0),
       assert(thickness == null || thickness >= 0),
       assert(indent >= 0),
       assert(endIndent >= 0);

  /// Creates a vertical separator, optionally constrained to [height].
  const OneUiDivider.vertical({
    Key? key,
    double? height,
    double? width,
    double? thickness,
    double indent = 0,
    double endIndent = 0,
    Color? color,
  }) : this(
         key: key,
         axis: Axis.vertical,
         height: height,
         width: width,
         thickness: thickness,
         indent: indent,
         endIndent: endIndent,
         color: color,
       );

  /// Direction in which the line extends.
  final Axis axis;

  /// Total height, including any space around the line.
  final double? height;

  /// Total width, including any space around the line.
  final double? width;

  /// Logical thickness; null uses one physical pixel.
  final double? thickness;

  /// Leading inset, or top inset for a vertical divider.
  final double indent;

  /// Trailing inset, or bottom inset for a vertical divider.
  final double endIndent;

  /// Line color; defaults to the theme divider color.
  final Color? color;

  @override
  Widget build(BuildContext context) => _divider(
    context,
    horizontal: axis == Axis.horizontal,
    height: height,
    width: width,
    thickness: thickness,
    indent: indent,
    endIndent: endIndent,
    color: color,
  );
}

/// A themed vertical separator between adjacent regions.
class OneUiVerticalDivider extends StatelessWidget {
  /// Creates a vertical divider, optionally constraining its height.
  const OneUiVerticalDivider({
    super.key,
    this.height,
    this.width,
    this.thickness,
    this.indent = 0,
    this.endIndent = 0,
    this.color,
  }) : assert(height == null || height >= 0),
       assert(width == null || width >= 0),
       assert(thickness == null || thickness >= 0),
       assert(indent >= 0),
       assert(endIndent >= 0);

  /// Total height of the separator, or the available height by default.
  final double? height;

  /// Total width, including any space around the line.
  final double? width;

  /// Logical thickness; null uses one physical pixel.
  final double? thickness;

  /// Top inset of the line.
  final double indent;

  /// Bottom inset of the line.
  final double endIndent;

  /// Line color; defaults to the theme divider color.
  final Color? color;

  @override
  Widget build(BuildContext context) => _divider(
    context,
    horizontal: false,
    height: height,
    width: width,
    thickness: thickness,
    indent: indent,
    endIndent: endIndent,
    color: color,
  );
}

Widget _divider(
  BuildContext context, {
  required bool horizontal,
  required double? height,
  required double? width,
  required double? thickness,
  required double indent,
  required double endIndent,
  required Color? color,
}) {
  final line =
      thickness ?? 1 / (MediaQuery.maybeDevicePixelRatioOf(context) ?? 1);
  return SizedBox(
    height: height ?? (horizontal ? line : null),
    width: width ?? (horizontal ? null : line),
    child: Padding(
      padding: horizontal
          ? EdgeInsetsDirectional.only(start: indent, end: endIndent)
          : EdgeInsets.only(top: indent, bottom: endIndent),
      child: Center(
        child: Container(
          height: horizontal ? line : null,
          width: horizontal ? null : line,
          color: color ?? OneUiTheme.of(context).colorScheme.divider,
        ),
      ),
    ),
  );
}
