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

  /// Preview background; defaults to the theme container background.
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
                color: backgroundColor ?? colors.containerBackground,
                child: cover,
              ),
            ),
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: squarePreview
                    ? CrossAxisAlignment.center
                    : CrossAxisAlignment.start,
                children: [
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
                  if (supportingText != null) ...[
                    const SizedBox(height: 2),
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
