import 'package:flutter/rendering.dart' show FlexParentData, RenderFlex;
import 'package:flutter/widgets.dart';

import '../foundation/control_scope.dart';
import '../foundation/one_ui_colors.dart';
import '../foundation/one_ui_shapes.dart';
import '../foundation/one_ui_spacing.dart';
import '../foundation/one_ui_tappable.dart';
import '../foundation/one_ui_theme.dart';
import '../foundation/one_ui_typography.dart';
import '../icons/one_ui_icon.dart';
import 'one_ui_app_icon.dart';
import 'one_ui_card.dart';
import 'one_ui_card_group.dart';
import 'one_ui_divider.dart';

/// A One UI settings-style row for standalone or grouped cards.
class OneUiListTile extends StatelessWidget {
  /// Creates a row; at least one of [title] and [titleWidget] is required.
  const OneUiListTile({
    super.key,
    this.title,
    this.titleStyle,
    this.titleWidget,
    this.subtitle,
    this.subtitleStyle,
    this.subtitleWidget,
    this.highlightSubtitle = false,
    this.leading,
    this.trailing,
    this.showVerticalDivider = false,
    this.standalone,
    this.selected = false,
    this.enabled = true,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    this.minHeight = OneUiSpacing.listTileMinHeight,
    this.subtitleGap = 2,
    this.leadingGap = OneUiSpacing.md,
    this.trailingGap = OneUiSpacing.sm,
    this.backgroundColor,
    this.borderRadius,
    this.semanticsLabel,
  }) : _settings = false,
       _defaultSettingsPadding = false,
       assert(title != null || titleWidget != null),
       assert(minHeight >= 0),
       assert(subtitleGap >= 0 && subtitleGap < double.infinity),
       assert(leadingGap >= 0),
       assert(trailingGap >= 0);

  /// A compact Settings row with an optional accent-colored value.
  ///
  /// Use [showVerticalDivider] for an independent trailing switch next to a
  /// row that opens a detail page. The minimum height grows with the labels.
  const OneUiListTile.settings({
    super.key,
    required String this.title,
    this.titleStyle,
    this.subtitle,
    this.subtitleStyle,
    this.subtitleWidget,
    this.subtitleGap = 4 / 3,
    this.highlightSubtitle = true,
    this.leading,
    this.trailing,
    this.showVerticalDivider = false,
    this.standalone,
    this.selected = false,
    this.enabled = true,
    this.onTap,
    this.onLongPress,
    EdgeInsetsGeometry? padding,
    double? minHeight,
    double? trailingGap,
    this.backgroundColor,
    this.borderRadius,
    this.semanticsLabel,
  }) : _settings = true,
       _defaultSettingsPadding = padding == null,
       titleWidget = null,
       padding =
           padding ??
           (subtitle == null && subtitleWidget == null
               ? (trailing == null
                     ? const EdgeInsetsDirectional.fromSTEB(
                         18,
                         20 / 3,
                         18,
                         22 / 3,
                       )
                     : const EdgeInsetsDirectional.fromSTEB(18, 3, 13, 4))
               : trailing == null
               ? const EdgeInsetsDirectional.fromSTEB(18, 7, 18, 7)
               : const EdgeInsetsDirectional.fromSTEB(18, 7, 13, 7)),
       minHeight =
           minHeight ??
           (subtitle == null && subtitleWidget == null ? 51 : 193 / 3),
       assert(subtitleGap >= 0 && subtitleGap < double.infinity),
       leadingGap = 16,
       trailingGap = trailingGap ?? (showVerticalDivider ? 4 : OneUiSpacing.sm),
       assert(minHeight == null || minHeight >= 0),
       assert(trailingGap == null || trailingGap >= 0);

  final bool _settings;
  final bool _defaultSettingsPadding;

  /// Primary text of the row.
  final String? title;

  /// Overrides the primary text defaults, including the Settings size.
  final TextStyle? titleStyle;

  /// Custom title, taking precedence over [title].
  final Widget? titleWidget;

  /// Supporting text beneath the title.
  final String? subtitle;

  /// Overrides the supporting text defaults, including its accent color.
  final TextStyle? subtitleStyle;

  /// Custom supporting content, taking precedence over [subtitle].
  final Widget? subtitleWidget;

  /// Whether supporting text uses the primary accent color.
  final bool highlightSubtitle;

  /// Optional widget before the text.
  final Widget? leading;

  /// Optional widget after the text, such as a switch or an icon.
  final Widget? trailing;

  /// Whether to show a vertical divider before [trailing].
  ///
  /// If [onTap] is provided, the trailing region has independent interaction.
  final bool showVerticalDivider;

  /// Overrides standalone appearance; by default it follows the group scope.
  final bool? standalone;

  /// Whether this row is selected.
  final bool selected;

  /// Whether row interaction and trailing controls are enabled.
  final bool enabled;

  /// Invoked when the row is tapped or activated with the keyboard.
  final VoidCallback? onTap;

  /// Invoked on a long press.
  final VoidCallback? onLongPress;

  /// Insets inside the row.
  final EdgeInsetsGeometry padding;

  /// Minimum row height, including padding.
  final double minHeight;

  /// Space between the title and its supporting text when both are present.
  final double subtitleGap;

  /// Space between [leading] and the title area. Settings uses 9 dp below
  /// 251 dp window width, with a minimum of 44 dp for the entire icon frame.
  final double leadingGap;

  /// Space before the trailing region and around its divider, if shown.
  final double trailingGap;

  /// Custom row surface color.
  final Color? backgroundColor;

  /// Custom corner radii; grouped rows have square corners by default.
  final BorderRadiusGeometry? borderRadius;

  /// Accessible label for the primary row action.
  final String? semanticsLabel;

  Widget _action(
    OneUiColorScheme colors,
    Widget child,
    BorderRadiusGeometry radius,
  ) {
    if (onTap != null || onLongPress != null) {
      return OneUiTappable(
        enabled: enabled,
        onTap: onTap,
        onLongPress: onLongPress,
        shape: radius == BorderRadius.zero
            ? null
            : OneUiSquircleBorder.card(borderRadius: radius),
        pressScale: 0.99,
        listRipple: true,
        // The measured light card fill needs one extra alpha step in
        // Flutter. Leave dark and customized list feedback to the theme.
        pressedOverlay:
            colors.brightness == Brightness.light &&
                colors.containerBackground ==
                    OneUiColors.lightContainerBackground &&
                colors.listRipple == OneUiColors.lightListRipple
            ? const Color(0x1B000000)
            : null,
        semanticsLabel: semanticsLabel,
        semanticsSelected: selected,
        child: child,
      );
    }
    return Semantics(
      label: semanticsLabel,
      selected: selected,
      enabled: enabled ? null : false,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final isStandalone = standalone ?? !OneUiCardGroupScope.of(context);
    final radius =
        borderRadius ??
        (isStandalone ? OneUiRadius.cardBorder : BorderRadius.zero);
    final base = isStandalone
        ? colors.containerBackground
        : const Color(0x00000000);
    final fill =
        backgroundColor ??
        (selected
            ? Color.alphaBlend(colors.primary.withValues(alpha: 0.08), base)
            : base);

    final compactHangul =
        _settings &&
        OneUiTypography.usesNarrowHangul(
          theme.textTheme.subheading,
          text: subtitle == null ? title : '$title$subtitle',
        );
    final hasValue = subtitle != null || subtitleWidget != null;
    final settingsColors =
        _settings && MediaQuery.maybeHighContrastOf(context) != true;
    final standardInk = theme.isDark
        ? OneUiColors.darkSettingsTitle
        : OneUiColors.lightSettingsTitle;
    final titleInk = !enabled
        ? colors.onSurfaceVariant
        : theme.textTheme.subheading.color == standardInk
        ? colors.onSurface
        : null;
    // Settings uses the same SESL list sizes for Latin and Korean labels.
    // These are the final sizes, so they don't need a Hangul size adjustment.
    final defaultTitle = _settings
        ? theme.textTheme.subheading.copyWith(
            fontSize: 17,
            height: 22 / 17,
            color: titleInk,
          )
        : theme.textTheme.subheading;
    final accent = !settingsColors || colors.primary != OneUiColors.primary
        ? colors.primary
        : theme.isDark
        ? OneUiColors.darkSettingsValue
        : OneUiColors.lightSettingsValue;
    final defaultSubtitle = _settings
        ? theme.textTheme.caption.copyWith(fontSize: 12, height: 17 / 12)
        : theme.textTheme.caption;
    TextStyle labelStyle(String? text, TextStyle style) => text == null
        ? style
        : OneUiTheme.withDeviceContrast(context, style, text: text);
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        DefaultTextStyle(
          style: labelStyle(title, defaultTitle.merge(titleStyle)),
          child: compactHangul && trailing != null && !hasValue
              ? Padding(
                  padding: const EdgeInsets.only(top: 2 / 3),
                  child: Text(title!),
                )
              : titleWidget ?? Text(title!),
        ),
        if (hasValue) ...[
          SizedBox(height: subtitleGap),
          DefaultTextStyle(
            style: labelStyle(
              subtitle,
              defaultSubtitle
                  .copyWith(
                    color: highlightSubtitle ? accent : colors.onSurfaceVariant,
                  )
                  .merge(subtitleStyle),
            ),
            child: subtitleWidget ?? Text(subtitle!),
          ),
        ],
      ],
    );
    // The native cap belongs to PreferenceImageView. Arbitrary leading
    // controls retain their requested tap area.
    final constrainIcon =
        leading is Icon ||
        leading is OneUiIcon ||
        leading is Image ||
        leading is OneUiAppIcon && (leading as OneUiAppIcon).onTap == null;
    final leadingContent = leading == null
        ? null
        : IconTheme.merge(
            data: IconThemeData(color: colors.onSurface),
            child: leading!,
          );
    final trailingContent = trailing == null
        ? null
        : IconTheme.merge(
            data: IconThemeData(color: colors.onSurfaceVariant),
            child: _settings
                ? Opacity(opacity: enabled ? 1 : .5, child: trailing!)
                : trailing!,
          );
    final separated = showVerticalDivider && trailingContent != null;
    final splitAction = separated && (onTap != null || onLongPress != null);
    final splitWidth = separated && _settings
        ? OneUiSpacing.listDividerThicknessOf(
            context,
            split: true,
            settings: true,
          )
        : null;
    final defaultDivider = theme.isDark
        ? OneUiColors.darkDivider
        : OneUiColors.lightDivider;
    final divider = _settings
        ? OneUiVerticalDivider(
            height: 22,
            width: splitWidth,
            thickness: splitWidth,
            color: !settingsColors || colors.divider != defaultDivider
                ? null
                : theme.isDark
                ? OneUiColors.darkSwitchDivider
                : OneUiColors.lightSwitchDivider,
          )
        : const OneUiVerticalDivider(height: 24);

    final narrow = _settings && MediaQuery.sizeOf(context).width < 251;
    final insets = narrow && _defaultSettingsPadding
        ? padding.subtract(const EdgeInsetsDirectional.only(start: 6, end: 6))
        : padding;
    final gap = narrow ? 9.0 : leadingGap;
    final primaryChildren = <Widget>[
      if (leadingContent != null) ...[
        // sesl_preference centers the image in the unpadded part of a
        // wrap-content frame. A 34 dp icon may grow the frame past 44 dp.
        if (_settings)
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: 44 - gap),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: constrainIcon
                  ? ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxHeight: 34,
                        maxWidth: 34,
                      ),
                      child: leadingContent,
                    )
                  : leadingContent,
            ),
          )
        else
          leadingContent,
        SizedBox(width: gap),
      ],
      Expanded(child: text),
    ];

    Widget row;
    if (splitAction) {
      final direction = Directionality.of(context);
      final resolvedPadding = insets.resolve(direction);
      final start = direction == TextDirection.ltr
          ? resolvedPadding.left
          : resolvedPadding.right;
      final end = direction == TextDirection.ltr
          ? resolvedPadding.right
          : resolvedPadding.left;

      row = _SplitRow(
        children: [
          Expanded(
            child: _action(
              colors,
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: minHeight),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    start,
                    resolvedPadding.top,
                    trailingGap,
                    resolvedPadding.bottom,
                  ),
                  child: Row(children: primaryChildren),
                ),
              ),
              BorderRadius.zero,
            ),
          ),
          divider,
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              trailingGap,
              resolvedPadding.top,
              end,
              resolvedPadding.bottom + (_settings && hasValue ? 4 / 3 : 0),
            ),
            child: trailingContent,
          ),
        ],
      );
    } else {
      row = _action(
        colors,
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: insets,
            child: Row(
              children: [
                ...primaryChildren,
                if (trailingContent != null) ...[
                  SizedBox(width: trailingGap),
                  if (separated) ...[divider, SizedBox(width: trailingGap)],
                  trailingContent,
                ],
              ],
            ),
          ),
        ),
        radius,
      );
    }

    // Keep the same element tree across enable/disable, including when a
    // pending drag or keyboard focus belongs to the trailing control.
    row = ControlScope(
      enabled: enabled && ControlScope.enabledOf(context),
      child: ExcludeFocus(
        excluding: !enabled,
        child: IgnorePointer(
          ignoring: !enabled,
          child: _settings
              ? row
              : Opacity(opacity: enabled ? 1 : .5, child: row),
        ),
      ),
    );
    if (isStandalone) {
      return OneUiCard(
        padding: EdgeInsets.zero,
        color: fill,
        borderRadius: radius,
        child: row,
      );
    }
    if (backgroundColor == null && !selected && borderRadius == null) {
      return row;
    }
    return Container(
      decoration: ShapeDecoration(
        color: fill,
        shape: OneUiSquircleBorder.card(borderRadius: radius),
      ),
      clipBehavior: Clip.antiAlias,
      child: row,
    );
  }
}

// The leading action owns the full height up to the divider, even if a
// taller trailing widget determined the row height. Avoid an intrinsic
// pass over every tile (and support LayoutBuilder inside either action).
class _SplitRow extends Row {
  const _SplitRow({required super.children});

  @override
  RenderFlex createRenderObject(BuildContext context) =>
      _RenderSplitRow(textDirection: Directionality.of(context));
}

class _RenderSplitRow extends RenderFlex {
  _RenderSplitRow({required super.textDirection})
    : super(direction: Axis.horizontal);

  @override
  void performLayout() {
    super.performLayout();
    final action = firstChild!;
    if (action.size.height >= size.height) return;
    action.layout(
      BoxConstraints.tight(Size(action.size.width, size.height)),
      parentUsesSize: true,
    );
    final data = action.parentData! as FlexParentData;
    data.offset = Offset(data.offset.dx, 0);
  }
}
