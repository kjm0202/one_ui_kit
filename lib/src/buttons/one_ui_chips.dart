import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/icons.dart';

/// Surface and spacing of a compact chip.
enum OneUiChipStyle {
  /// Standard action, choice or filter.
  standard,

  /// My Files time and type filters with an inset pill and a 40dp target.
  /// Chips with a delete action fall back to the standard layout.
  filesFilter,

  /// My Files recent searches with a separate delete button.
  filesRecent,
}

/// A compact filter, choice or action pill. Deletion is a separate action.
class OneUiChip extends StatelessWidget {
  /// Creates a compact action or filter chip. Provide [onTap] for an action
  /// or [onSelected] for a controlled filter.
  const OneUiChip({
    super.key,
    required this.label,
    this.labelStyle,
    this.style = OneUiChipStyle.standard,
    this.selected = false,
    this.onSelected,
    this.onTap,
    this.leadingIcon,
    this.trailingIcon,
    this.onDeleted,
    this.showCheckmark = true,
    this.semanticsLabel,
    this.deleteSemanticsLabel,
  }) : assert(onSelected == null || onTap == null);

  /// Selects the surface and spacing independently of the label style.
  final OneUiChipStyle style;

  /// Visible chip label.
  final String label;

  /// Merged with the chip's label style after resolving its selected state.
  final TextStyle? labelStyle;

  /// Whether the chip has selected emphasis.
  final bool selected;

  /// Reports the opposite of [selected] on activation. Rebuild with that
  /// value to update a filter chip.
  final ValueChanged<bool>? onSelected;

  /// Runs a non-toggle action. Mutually exclusive with [onSelected].
  final VoidCallback? onTap;

  /// Optional glyph before the label, replaced by the checkmark when selected
  /// and [showCheckmark] is true.
  final OneUiIconData? leadingIcon;

  /// Optional glyph after the label.
  final OneUiIconData? trailingIcon;

  /// Adds a separate delete affordance that calls this callback.
  final VoidCallback? onDeleted;

  /// Displays a leading checkmark for the selected state.
  final bool showCheckmark;

  /// Accessible name for the chip's main action.
  final String? semanticsLabel;

  /// Optional accessible name for the delete action.
  final String? deleteSemanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final fg = selected
        ? colors.primary
        : MediaQuery.highContrastOf(context)
        ? colors.onSurface
        : colors.nav;
    final callback = onSelected == null ? onTap : () => onSelected!(!selected);
    final leading = selected && showCheckmark ? OneUiIcons.check : leadingIcon;
    final recent = style == OneUiChipStyle.filesRecent;
    final filter = style == OneUiChipStyle.filesFilter && onDeleted == null;
    final body = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        filter || recent ? 16 : 12,
        filter ? 8 : 4,
        onDeleted != null
            ? 0
            : filter
            ? 16
            : 12,
        filter ? 8 : 4,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 24),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leading != null) ...[
              OneUiIcon(leading, size: 18, color: fg),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.labelMedium
                    .copyWith(
                      color: fg,
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    )
                    .merge(labelStyle),
              ),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 6),
              OneUiIcon(trailingIcon!, size: 18, color: fg),
            ],
          ],
        ),
      ),
    );
    if (filter) {
      final border = _FileFilterBorder(
        side: selected
            ? BorderSide.none
            : BorderSide(
                color: theme.isDark
                    ? const Color(0xFF636368)
                    : const Color(0xFFCCCCCE),
              ),
      );
      return Opacity(
        opacity: callback == null ? .4 : 1,
        child: OneUiTappable(
          onTap: callback,
          semanticsLabel: semanticsLabel,
          semanticsSelected: selected,
          shape: border,
          listRipple: true,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              shape: border,
              color: selected ? colors.primary.withValues(alpha: .12) : null,
            ),
            child: semanticsLabel == null
                ? body
                : ExcludeSemantics(child: body),
          ),
        ),
      );
    }
    final action = OneUiTappable(
      listRipple: recent,
      onTap: callback,
      semanticsLabel: semanticsLabel,
      semanticsSelected: onSelected != null || selected ? selected : null,
      borderRadius: OneUiRadius.pillBorder,
      child: semanticsLabel == null ? body : ExcludeSemantics(child: body),
    );
    return Opacity(
      opacity: callback == null && onDeleted == null ? 0.4 : 1,
      child: AnimatedContainer(
        duration: OneUiMotion.resolveDuration(
          context,
          const Duration(milliseconds: 450),
        ),
        curve: OneUiMotion.standard,
        decoration: ShapeDecoration(
          color: recent
              ? theme.isDark
                    ? const Color(0xFF3A3A3D)
                    : const Color(0xFFE4E4E7)
              : selected
              ? colors.primary.withValues(alpha: 0.12)
              : colors.component,
          shape: OneUiSquircleBorder(
            borderRadius: OneUiRadius.pillBorder,
            side: selected
                ? BorderSide(color: colors.primary)
                : BorderSide.none,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: action),
            if (onDeleted != null)
              OneUiTappable(
                onTap: onDeleted,
                listRipple: recent,
                borderRadius: OneUiRadius.pillBorder,
                semanticsLabel: deleteSemanticsLabel ?? 'Remove $label',
                child: SizedBox(
                  width: recent ? 32 : 36,
                  height: 32,
                  child: Center(
                    child: recent
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: theme.isDark
                                  ? const Color(0x26FCFCFF)
                                  : const Color(0x1A17171A),
                            ),
                            child: OneUiIcon(
                              OneUiIcons.close,
                              size: 20,
                              color: theme.isDark
                                  ? const Color(0xFFE9E9EC)
                                  : const Color(0xFF252528),
                            ),
                          )
                        : OneUiIcon(OneUiIcons.close, size: 20, color: fg),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Both the layer-list and its recoil mask have a 4dp inset. The outer
// hit area still includes it, so adjacent filters need no extra gap.
class _FileFilterBorder extends StadiumBorder {
  const _FileFilterBorder({super.side});

  @override
  StadiumBorder copyWith({BorderSide? side}) =>
      _FileFilterBorder(side: side ?? this.side);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      super.getOuterPath(rect.deflate(4), textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) =>
      super.paint(canvas, rect.deflate(4), textDirection: textDirection);
}

/// A larger squircle choice with optional icon and supporting text.
class OneUiLargeChip extends StatelessWidget {
  /// Creates a larger tile with space for an icon, title, and subtitle. Use
  /// [onSelected] for a filter or [onTap] for an action.
  const OneUiLargeChip({
    super.key,
    required this.label,
    this.icon,
    this.subtitle,
    this.trailingText,
    bool? showCheckmark,
    this.selected = false,
    this.onSelected,
    this.onTap,
    this.semanticsLabel,
    this.width = 116,
  }) : showCheckmark = showCheckmark ?? (trailingText == null),
       assert(onSelected == null || onTap == null),
       assert(width > 0);

  /// Primary text within the chip.
  final String label;

  /// Optional glyph in the upper part of the chip.
  final OneUiIconData? icon;

  /// Optional secondary text below [label].
  final String? subtitle;

  /// Optional count or other short text at the end of the label row.
  final String? trailingText;

  /// Whether a selected chip displays a checkmark above the label.
  final bool showCheckmark;

  /// Whether the chip displays selected emphasis.
  final bool selected;

  /// Reports the opposite of [selected] on activation.
  final ValueChanged<bool>? onSelected;

  /// Runs a non-toggle action. Mutually exclusive with [onSelected].
  final VoidCallback? onTap;

  /// Accessible name of the action or filter.
  final String? semanticsLabel;

  /// Preferred width in logical pixels.
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final fg = selected ? colors.primary : colors.onSurface;
    final callback = onSelected == null ? onTap : () => onSelected!(!selected);
    final checked = selected && showCheckmark;
    final hasTopRow = icon != null || checked;
    final labelStyle = theme.textTheme.labelSmall.copyWith(
      color: fg,
      fontWeight: FontWeight.w500,
    );
    final labelWidget = Text(label, style: labelStyle);
    final shape = OneUiSquircleBorder(
      borderRadius: const BorderRadius.all(Radius.circular(22)),
      side: selected
          ? BorderSide(color: colors.primary, width: 1.5)
          : BorderSide.none,
    );
    final content = AnimatedContainer(
      duration: OneUiMotion.resolveDuration(
        context,
        const Duration(milliseconds: 450),
      ),
      curve: OneUiMotion.standard,
      width: width,
      constraints: const BoxConstraints(minHeight: 79),
      padding: const EdgeInsets.all(12),
      decoration: ShapeDecoration(
        color: selected
            ? Color.alphaBlend(
                colors.primary.withValues(alpha: 0.10),
                colors.containerBackground,
              )
            : colors.containerBackground,
        shape: shape,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: trailingText == null
            ? MainAxisAlignment.start
            : hasTopRow
            ? MainAxisAlignment.spaceBetween
            : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasTopRow)
            Row(
              children: [
                if (icon != null) OneUiIcon(icon!, size: 24, color: fg),
                if (checked) ...[
                  const Spacer(),
                  OneUiIcon(OneUiIcons.check, size: 18, color: fg),
                ],
              ],
            ),
          Padding(
            padding: EdgeInsets.only(top: hasTopRow ? 10 : 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (trailingText == null)
                  labelWidget
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(flex: 3, child: labelWidget),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          trailingText!,
                          textAlign: TextAlign.end,
                          style: labelStyle.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: theme.textTheme.labelSmall.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    return OneUiTappable(
      onTap: callback,
      shape: shape,
      semanticsSelected: selected,
      semanticsLabel: semanticsLabel,
      child: Opacity(
        opacity: callback == null ? 0.4 : 1,
        child: semanticsLabel == null
            ? content
            : ExcludeSemantics(child: content),
      ),
    );
  }
}

/// A controlled group of large chips. Selection is represented by indices.
/// The group's callback owns selection; individual chip callbacks are ignored.
class OneUiLargeChipGroup extends StatelessWidget {
  /// Creates a controlled group. Pass the new set reported by
  /// [onSelectionChanged] back as [selectedIndices].
  const OneUiLargeChipGroup({
    super.key,
    required this.chips,
    this.selectedIndices = const <int>{},
    this.onSelectionChanged,
    this.multiSelect = false,
    this.scrollable = false,
    this.spacing = 11,
    this.runSpacing = 11,
  }) : assert(spacing >= 0),
       assert(runSpacing >= 0),
       assert(multiSelect || selectedIndices.length <= 1);

  /// Chip configurations in display order. The group supplies their selection
  /// state and callbacks.
  final List<OneUiLargeChip> chips;

  /// Set of zero-based indices currently selected. With single selection,
  /// this set contains at most one index.
  final Set<int> selectedIndices;

  /// Reports the next set when a chip is activated. Null leaves selection
  /// read-only.
  final ValueChanged<Set<int>>? onSelectionChanged;

  /// Allows more than one chip to be selected independently.
  final bool multiSelect;

  /// Uses a horizontally scrollable row instead of wrapping chips onto
  /// additional lines.
  final bool scrollable;

  /// Horizontal gap between chips, in logical pixels.
  final double spacing;

  /// Vertical gap between lines when the chips wrap.
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[
      for (var i = 0; i < chips.length; i++)
        OneUiLargeChip(
          key: chips[i].key,
          label: chips[i].label,
          icon: chips[i].icon,
          subtitle: chips[i].subtitle,
          trailingText: chips[i].trailingText,
          showCheckmark: chips[i].showCheckmark,
          width: chips[i].width,
          semanticsLabel: chips[i].semanticsLabel,
          selected: selectedIndices.contains(i),
          onSelected: onSelectionChanged == null
              ? null
              : (selected) {
                  final next = multiSelect ? {...selectedIndices} : <int>{};
                  if (selected) {
                    next.add(i);
                  } else {
                    next.remove(i);
                  }
                  onSelectionChanged!(Set<int>.unmodifiable(next));
                },
        ),
    ];
    if (scrollable) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) SizedBox(width: spacing),
              children[i],
            ],
          ],
        ),
      );
    }
    return Wrap(spacing: spacing, runSpacing: runSpacing, children: children);
  }
}
