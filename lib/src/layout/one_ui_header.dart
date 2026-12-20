import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../foundation/pixel_aligned_label.dart';

/// A spacious page header with an optional icon, description and action.
class OneUiEnlargedHeader extends StatelessWidget {
  /// Creates an enlarged header; supply either [title] or [titleWidget].
  const OneUiEnlargedHeader({
    super.key,
    this.icon,
    this.iconSize,
    this.title,
    this.titleWidget,
    this.titleStyle,
    this.subtitle,
    this.subtitleWidget,
    this.subtitleStyle,
    this.subtitleSpacing = OneUiSpacing.appBarExtendedTitleSubtitleGap,
    this.action,
    this.actionLabel,
    this.onActionPressed,
    this.actionPill,
    this.alignment = Alignment.center,
    this.minHeight = OneUiSpacing.enlargedHeaderHeight,
    this.padding = const EdgeInsets.symmetric(
      horizontal: OneUiSpacing.appBarExtendedTitlePadding,
      vertical: OneUiSpacing.lg,
    ),
  }) : assert((title == null) != (titleWidget == null)),
       assert(subtitle == null || subtitleWidget == null),
       assert(subtitleSpacing >= 0 && subtitleSpacing < double.infinity),
       assert(action == null || actionLabel == null),
       assert(onActionPressed == null || actionLabel != null),
       assert(iconSize == null || (iconSize > 0 && iconSize < double.infinity)),
       assert(minHeight >= 0 && minHeight < double.infinity);

  /// Optional icon or illustration above the title.
  final Widget? icon;

  /// Optional square extent for the icon; null preserves its natural size.
  final double? iconSize;

  /// Main title text.
  final String? title;

  /// Custom title replacing [title].
  final Widget? titleWidget;

  /// Overrides the theme's enlarged title style.
  final TextStyle? titleStyle;

  /// Optional description below the title.
  final String? subtitle;

  /// Custom description replacing [subtitle].
  final Widget? subtitleWidget;

  /// Overrides the default style of the description.
  final TextStyle? subtitleStyle;

  /// Space between the title and description, when both are present.
  final double subtitleSpacing;

  /// Custom action below the description.
  final Widget? action;

  /// Label for the built-in pill action.
  final String? actionLabel;

  /// Callback for the built-in action; null disables it.
  final VoidCallback? onActionPressed;

  /// Whether the built-in action has a pill background. Null defaults to true
  /// in both light and dark themes.
  final bool? actionPill;

  /// Position of the header contents within the available space.
  final AlignmentGeometry alignment;

  /// Minimum height, including padding.
  final double minHeight;

  /// Insets around the header contents.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final scrollBehavior = ScrollConfiguration.of(context);
    final showPill = actionPill ?? true;
    final resolvedAlignment = alignment.resolve(
      Directionality.maybeOf(context),
    );
    final horizontalAlignment = resolvedAlignment.x;
    final crossAlignment = horizontalAlignment == 0
        ? CrossAxisAlignment.center
        : (horizontalAlignment < 0) ==
              (Directionality.maybeOf(context) != TextDirection.rtl)
        ? CrossAxisAlignment.start
        : CrossAxisAlignment.end;
    final textAlign = horizontalAlignment == 0
        ? TextAlign.center
        : horizontalAlignment < 0
        ? TextAlign.left
        : TextAlign.right;
    final description =
        subtitleWidget ?? (subtitle == null ? null : Text(subtitle!));
    final headerAction =
        action ??
        (actionLabel == null
            ? null
            : OneUiTappable(
                onTap: onActionPressed,
                borderRadius: OneUiRadius.pillBorder,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: showPill ? colors.containerBackground : null,
                    borderRadius: OneUiRadius.pillBorder,
                  ),
                  child: Text(
                    actionLabel!,
                    style: theme.textTheme.body.copyWith(
                      color: onActionPressed == null
                          ? theme.colorScheme.onSurfaceVariant
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ));
    final titleBase = theme.textTheme.title;
    final headingStyle =
        (description != null &&
                    titleStyle?.fontSize == null &&
                    titleBase.fontSize == OneUiTypography.title.fontSize
                ? titleBase.copyWith(fontSize: 30)
                : titleBase)
            .merge(titleStyle);
    final heading = titleWidget ?? Text(title!);
    final alignHeading =
        titleWidget == null &&
        horizontalAlignment == 0 &&
        OneUiTypography.usesNarrowHangul(headingStyle, text: title);
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: crossAlignment,
      children: [
        if (icon != null) ...[
          if (iconSize == null)
            icon!
          else
            SizedBox.square(dimension: iconSize!, child: icon),
          const SizedBox(height: 10),
        ],
        Semantics(
          header: true,
          child: DefaultTextStyle.merge(
            style: headingStyle,
            textAlign: textAlign,
            child: alignHeading
                ? PixelAlignedLabel.center(child: heading)
                : heading,
          ),
        ),
        if (description != null) ...[
          SizedBox(height: subtitleSpacing),
          DefaultTextStyle.merge(
            style: theme.textTheme.body
                .copyWith(fontSize: 15, color: colors.onSurface)
                .merge(subtitleStyle),
            textAlign: textAlign,
            child: description,
          ),
        ],
        if (headerAction != null) ...[const SizedBox(height: 10), headerAction],
      ],
    );

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: padding,
        child: Align(
          alignment: alignment,
          heightFactor: 1,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Sliver app bars already fit or scroll their own content.
              // A nested scrollable here would intercept vertical drags.
              if (!constraints.hasBoundedHeight) return content;
              return ScrollConfiguration(
                behavior: scrollBehavior.copyWith(
                  overscroll: false,
                  scrollbars: false,
                ),
                child: SingleChildScrollView(
                  primary: false,
                  physics: const _OverflowPhysics(),
                  child: ScrollConfiguration(
                    behavior: scrollBehavior,
                    child: content,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _OverflowPhysics extends ScrollPhysics {
  const _OverflowPhysics({super.parent});

  @override
  _OverflowPhysics applyTo(ScrollPhysics? ancestor) =>
      _OverflowPhysics(parent: buildParent(ancestor));

  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) =>
      position.minScrollExtent < position.maxScrollExtent &&
      super.shouldAcceptUserOffset(position);
}

/// A compact title row introducing a section of content.
class OneUiSectionHeader extends StatelessWidget {
  /// Creates a section header with optional trailing content.
  const OneUiSectionHeader({
    super.key,
    required this.title,
    this.titleStyle,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 8),
  });

  /// Section title text.
  final String title;

  /// Merged with the theme's section title style.
  final TextStyle? titleStyle;

  /// Optional trailing action or supporting widget.
  final Widget? trailing;

  /// Insets around the header row.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final heading = Semantics(
      header: true,
      child: Text(
        title,
        style: OneUiTheme.withDeviceContrast(
          context,
          theme.textTheme.labelMedium
              .copyWith(color: theme.colorScheme.onSurfaceVariant)
              .merge(titleStyle),
          text: title,
        ),
      ),
    );
    return Padding(
      padding: padding,
      child: trailing == null
          ? Row(children: [Expanded(child: heading)])
          : OverflowBar(
              spacing: OneUiSpacing.xs,
              overflowSpacing: OneUiSpacing.xs,
              alignment: MainAxisAlignment.spaceBetween,
              children: [heading, trailing!],
            ),
    );
  }
}
