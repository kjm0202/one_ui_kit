import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';

/// A note preview with a title and caption.
class OneUiNoteCard extends StatelessWidget {
  /// Creates a note card. [date] is an alternative to [subtitle].
  const OneUiNoteCard({
    super.key,
    required this.title,
    this.subtitle,
    this.date,
    this.cover,
    double? width,
    this.squarePreview = false,
    this.backgroundColor,
    this.onTap,
    this.semanticsLabel,
  }) : width = width ?? (squarePreview ? 165 : 117),
       assert(subtitle == null || date == null),
       assert(width == null || (width > 0 && width < double.infinity));

  /// The note title.
  final String title;

  /// Supporting text displayed below the title.
  final String? subtitle;

  /// Alternative supporting text for a formatted date.
  final String? date;

  /// The note cover, clipped to the preview surface.
  final Widget? cover;

  /// Centers the caption below a square preview as in the Notes grid.
  final bool squarePreview;

  /// Nominal width of the preview.
  final double width;

  /// Preview background. Square previews use the Notes grid surface by default.
  final Color? backgroundColor;

  /// Invoked when the card is tapped or activated with the keyboard.
  final VoidCallback? onTap;

  /// Optional accessible label.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final supportingText = subtitle ?? date;
    final highContrast = MediaQuery.highContrastOf(context);
    final titleSize = squarePreview ? 14.0 : 17.0;
    const previewRadius = BorderRadius.all(Radius.circular(12));
    final largeText =
        MediaQuery.textScalerOf(context).scale(titleSize) >= titleSize * 1.5;
    final defaultContainer = theme.isDark
        ? OneUiColors.darkContainerBackground
        : OneUiColors.lightContainerBackground;
    final useGridColor =
        squarePreview &&
        !highContrast &&
        colors.containerBackground == defaultContainer;
    final preview = useGridColor
        ? Color(theme.isDark ? 0xFF171717 : 0xFFFCFCFC)
        : colors.containerBackground;
    // notes_grid_item measures title and extra relative to the cell.
    // The cover already excludes 5 dp of cell margin at both edges.
    Widget gridLine(Widget child, {bool extra = false}) {
      if (!squarePreview) return child;
      final inset = extra
          ? 4.0
          : MediaQuery.sizeOf(context).shortestSide >= 600
          ? 11.0
          : 8.0;
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: inset),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 20),
          child: Center(heightFactor: 1, child: child),
        ),
      );
    }

    Widget card = SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: squarePreview ? 1 : 117 / 165,
            child: OneUiClipSquircle(
              borderRadius: previewRadius,
              child: ColoredBox(
                color: backgroundColor ?? preview,
                child: cover,
              ),
            ),
          ),
          SizedBox(height: squarePreview ? 8 : 6),
          ConstrainedBox(
            // Keep the measured S25 row pitch including whitespace below the date.
            constraints: BoxConstraints(minHeight: squarePreview ? 50 : 52),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: squarePreview ? 0 : 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: squarePreview
                    ? CrossAxisAlignment.center
                    : CrossAxisAlignment.start,
                children: [
                  gridLine(
                    Text(
                      title,
                      textAlign: squarePreview
                          ? TextAlign.center
                          : TextAlign.start,
                      maxLines: largeText ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.subheadingEmphasised.copyWith(
                        fontSize: titleSize,
                        height: (titleSize + 4) / titleSize,
                        color: highContrast
                            ? colors.onSurface
                            : theme.isDark
                            ? const Color(0xFFFCFCFF)
                            : const Color(0xFF010102),
                      ),
                    ),
                  ),
                  if (supportingText != null) ...[
                    SizedBox(height: squarePreview ? 1 : 2),
                    gridLine(
                      Text(
                        supportingText,
                        textAlign: squarePreview
                            ? TextAlign.center
                            : TextAlign.start,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.body.copyWith(
                          fontSize: squarePreview ? 11 : 14,
                          height: squarePreview ? 19 / 11 : 19 / 14,
                          color: highContrast
                              ? colors.onSurfaceVariant
                              : theme.isDark
                              ? const Color(0xFF99999E)
                              : const Color(0xFF848487),
                        ),
                      ),
                      extra: true,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
    if (onTap != null) {
      card = OneUiTappable(
        borderRadius: previewRadius,
        onTap: onTap,
        semanticsLabel: semanticsLabel,
        child: semanticsLabel == null ? card : ExcludeSemantics(child: card),
      );
    } else if (semanticsLabel != null) {
      card = Semantics(
        label: semanticsLabel,
        excludeSemantics: true,
        child: card,
      );
    }
    return card;
  }
}
