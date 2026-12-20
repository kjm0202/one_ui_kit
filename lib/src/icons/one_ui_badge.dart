import 'package:flutter/widgets.dart';

import '../foundation/one_ui_colors.dart';
import '../foundation/one_ui_motion.dart';
import '../foundation/one_ui_theme.dart';

/// A notification dot or a short count/text pill, optionally overlaid on a child.
class OneUiBadge extends StatelessWidget {
  /// Creates a dot, count, or short text indicator. Leave both [label] and
  /// [count] null for a dot.
  const OneUiBadge({
    super.key,
    this.child,
    this.count,
    this.maxCount = 99,
    this.label,
    this.backgroundColor = OneUiColors.badgeBackground,
    this.dotSize = 6,
    this.offset = Offset.zero,
    this.isVisible = true,
    this.semanticLabel,
  }) : _navigation = false,
       assert(count == null || count >= 0),
       assert(maxCount > 0),
       assert(dotSize > 0 && dotSize < double.infinity);

  /// A One UI 9 navigation dot or 9sp numeric pill.
  ///
  /// Use in a destination's badge slot. Counts above [maxCount] keep the
  /// original number in the accessibility label.
  const OneUiBadge.navigation({
    super.key,
    this.count,
    this.maxCount = 999,
    this.label,
    this.backgroundColor = OneUiColors.badgeBackground,
    this.dotSize = 6,
    this.isVisible = true,
    this.semanticLabel,
  }) : _navigation = true,
       child = null,
       offset = Offset.zero,
       assert(count == null || count >= 0),
       assert(maxCount > 0),
       assert(dotSize > 0 && dotSize < double.infinity);

  final bool _navigation;

  /// Optional widget beneath the badge. The badge anchors at its top
  /// reading-direction end.
  final Widget? child;

  /// Nonnegative count displayed when [label] is absent. May be capped
  /// visually by [maxCount].
  final int? count;

  /// Largest count displayed in full. Higher counts use a plus suffix and
  /// keep the original accessible number.
  final int maxCount;

  /// Short text that overrides the number derived from [count].
  final String? label;

  /// Fill color for the dot or pill.
  final Color backgroundColor;

  /// Diameter of a dot badge in logical pixels.
  final double dotSize;

  /// Positive x moves toward the reading-direction end, positive y downward.
  final Offset offset;

  /// Shows the badge. A hidden badge is excluded from accessibility while
  /// preserving its child.
  final bool isVisible;

  /// Localized accessible description of the badge's status or count.
  final String? semanticLabel;

  Widget _pill(
    BuildContext context,
    String text,
    Color color,
    TextDirection direction,
  ) {
    final label = Text(
      text,
      textAlign: TextAlign.center,
      // Keep a generated cap suffix after its digits.
      textDirection: direction,
      maxLines: 1,
      style: _navigation
          ? OneUiTheme.of(context).textTheme.caption.copyWith(
              inherit: false,
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.w400,
              height: 1.2,
            )
          : TextStyle(
              inherit: false,
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
      child: Padding(
        // The xxhdpi navigation nine-patch has 8px left and 9px right
        // content insets in its 51px box.
        padding: _navigation
            ? const EdgeInsets.only(left: 8 / 3, right: 3)
            : const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        child: _navigation
            ? Center(widthFactor: 1, heightFactor: 1, child: label)
            : label,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text =
        label ??
        (count == null
            ? null
            : count! > maxCount
            ? '$maxCount+'
            : '$count');
    final direction = Directionality.maybeOf(context) ?? TextDirection.ltr;
    final generatedCount = label == null && count != null;
    final duration = OneUiMotion.resolveDuration(context, OneUiMotion.fast);
    var textColor = _navigation ? OneUiColors.badgeText : OneUiColors.white;
    if (text != null && MediaQuery.highContrastOf(context)) {
      final fill = backgroundColor.a == 1
          ? backgroundColor
          : Color.alphaBlend(
              backgroundColor,
              OneUiTheme.of(context).colorScheme.background,
            );
      // Black and white offer equal contrast at a luminance of about 0.179.
      textColor = fill.computeLuminance() > .179
          ? OneUiColors.black
          : OneUiColors.white;
    }
    final badge = IgnorePointer(
      child: ExcludeSemantics(
        excluding: !isVisible,
        child: AnimatedScale(
          key: ValueKey(duration == Duration.zero),
          scale: isVisible ? 1 : 0,
          duration: duration,
          curve: OneUiMotion.standard,
          child: Semantics(
            textDirection: direction,
            label: isVisible
                ? semanticLabel ??
                      (text == null
                          ? 'New'
                          : generatedCount
                          ? '$count'
                          : text)
                : null,
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: text == null
                    ? SizedBox.square(dimension: dotSize)
                    : _pill(
                        context,
                        text,
                        textColor,
                        generatedCount ? TextDirection.ltr : direction,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
    if (child == null) return badge;
    final stack = Stack(
      clipBehavior: Clip.none,
      textDirection: direction,
      children: [
        child!,
        PositionedDirectional(top: offset.dy, end: -offset.dx, child: badge),
      ],
    );
    return Directionality.maybeOf(context) == null
        ? Directionality(textDirection: direction, child: stack)
        : stack;
  }
}
