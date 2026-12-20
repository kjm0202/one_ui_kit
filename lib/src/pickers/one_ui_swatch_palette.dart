import 'dart:math' as math;
import 'dart:ui' show ColorSpace;

import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/icons.dart';

/// A compact color grid with a check mark or a Calendar selection ring.
class OneUiSwatchPalette extends StatelessWidget {
  /// Creates a controlled color grid. Rebuild with the reported color to move
  /// the selection indicator.
  const OneUiSwatchPalette({
    super.key,
    required this.colors,
    required this.value,
    required this.onChanged,
    this.columns = 6,
    this.semanticLabelFor,
  }) : _calendar = false,
       assert(columns > 0);

  /// The Galaxy Calendar event palette. Pass a null [value] for no selection.
  ///
  /// The parent controls the selection and whether to close its popup on tap.
  const OneUiSwatchPalette.calendar({
    super.key,
    this.colors = calendarColors,
    required this.value,
    required this.onChanged,
    this.columns = 6,
    this.semanticLabelFor,
  }) : _calendar = true,
       assert(columns > 0);

  /// Event colors in Calendar's default reading order.
  static const List<Color> calendarColors = [
    Color(0xFF1AA8EE),
    Color(0xFFF14E4E),
    Color(0xFFF36A95),
    Color(0xFFFC871D),
    Color(0xFFFFC001),
    Color(0xFF17CD87),
    Color(0xFF5AC516),
    Color(0xFF2ED0D4),
    Color(0xFF649EF5),
    Color(0xFF3068E2),
    Color(0xFF9E6BF8),
    Color(0xFFB1B1B1),
  ];

  final bool _calendar;

  /// Swatches in display order.
  final List<Color> colors;

  /// Currently selected color. Null displays a palette without a selection.
  final Color? value;

  /// Reports the selected swatch. A null callback disables selection.
  final ValueChanged<Color>? onChanged;

  /// Positive number of swatches per row.
  final int columns;

  /// Provides an accessible name for a swatch. Defaults to a label derived
  /// from its color value.
  final String Function(Color color)? semanticLabelFor;

  @override
  Widget build(BuildContext context) {
    if (colors.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = math.min(
          columns,
          math.max(
            1,
            (constraints.maxWidth.isFinite
                    ? constraints.maxWidth / 44
                    : columns.toDouble())
                .floor(),
          ),
        );
        return Align(
          heightFactor: 1,
          child: SizedBox(
            width: math.min(count, colors.length) * 44.0,
            child: Wrap(
              children: [
                for (final color in colors)
                  OneUiTappable(
                    shape: const CircleBorder(),
                    semanticsLabel:
                        semanticLabelFor?.call(color) ??
                        '#${color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}',
                    semanticsSelected: color == value,
                    onTap: onChanged == null ? null : () => onChanged!(color),
                    child: SizedBox(
                      width: 44,
                      height: 40,
                      child: Center(
                        child: _calendar
                            ? _calendarSwatch(context, color)
                            : _checkedSwatch(context, color),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _calendarSwatch(BuildContext context, Color color) {
    final theme = OneUiTheme.of(context);
    final outline = theme.isDark
        ? const Color(0x26FFFFFF)
        : const Color(0x26252525);
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: color == value
            ? Border.all(color: theme.colorScheme.primary, width: 5 / 3)
            : null,
      ),
      // The centered 1 dp outline brings the outer diameter to 24 dp.
      child: Container(
        width: 23,
        height: 23,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: outline,
            strokeAlign: BorderSide.strokeAlignCenter,
          ),
        ),
      ),
    );
  }

  Widget _checkedSwatch(BuildContext context, Color color) {
    final background = OneUiTheme.of(context).colorScheme.containerBackground
        .withValues(colorSpace: ColorSpace.sRGB);
    // Black and white have equal contrast at this relative luminance.
    const contrastThreshold = .179;
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: color == value
          ? OneUiIcon(
              OneUiIcons.check,
              size: 16,
              color:
                  Color.alphaBlend(
                        color.withValues(colorSpace: ColorSpace.sRGB),
                        background,
                      ).computeLuminance() >
                      contrastThreshold
                  ? const Color(0xFF000000)
                  : const Color(0xFFFFFFFF),
            )
          : null,
    );
  }
}
