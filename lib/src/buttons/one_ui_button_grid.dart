import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/icons.dart';

/// An entry in a quick-action grid.
@immutable
class OneUiButtonGridItem {
  /// Describes one quick action for a [OneUiButtonGrid].
  const OneUiButtonGridItem({
    required this.icon,
    required this.label,
    this.onPressed,
    this.selected = false,
    this.subtitle,
    this.badge,
  });

  /// Glyph displayed above the action label.
  final OneUiIconData icon;

  /// Primary action text.
  final String label;

  /// Called when the action is selected. Null disables the tile.
  final VoidCallback? onPressed;

  /// Uses selected styling, including an outline if the grid requests one.
  final bool selected;

  /// Optional secondary label beneath [label].
  final String? subtitle;

  /// Optional non-interactive indicator displayed with the glyph.
  final Widget? badge;
}

/// Two- or three-column quick actions in a shared card or individual tiles.
class OneUiButtonGrid extends StatelessWidget {
  /// Creates a grid with two or three actions per row. Use [unified] to place
  /// the tiles inside a shared card.
  const OneUiButtonGrid({
    super.key,
    required this.items,
    this.columns = 3,
    this.unified = true,
    this.showSelectionBorder = false,
    this.spacing = 10,
    this.padding = const EdgeInsets.all(12),
  }) : assert(columns == 2 || columns == 3),
       assert(spacing >= 0);

  /// Quick actions in row-major reading order.
  final List<OneUiButtonGridItem> items;

  /// Number of tiles per complete row, either two or three.
  final int columns;

  /// Uses one surface around the grid. False gives each action its own
  /// surface.
  final bool unified;

  /// Whether selected tiles draw an outline in addition to their accent color.
  final bool showSelectionBorder;

  /// Space between tiles in logical pixels.
  final double spacing;

  /// Insets around the grid contents.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = OneUiTheme.of(context).colorScheme;
    final body = Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // A bounded width uses equal columns; in a horizontal scroll view
          // use the source tile width as the intrinsic fallback.
          final width = constraints.hasBoundedWidth
              ? ((constraints.maxWidth - (columns - 1) * spacing) / columns)
                    .clamp(0.0, double.infinity)
              : 100.0;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final item in items)
                SizedBox(
                  width: width,
                  child: _GridTile(
                    item: item,
                    unified: unified,
                    showSelectionBorder: showSelectionBorder,
                  ),
                ),
            ],
          );
        },
      ),
    );
    return unified
        ? DecoratedBox(
            decoration: ShapeDecoration(
              color: colors.containerBackground,
              shape: const OneUiSquircleBorder(
                borderRadius: OneUiRadius.cardBorder,
              ),
            ),
            child: body,
          )
        : body;
  }
}

class _GridTile extends StatelessWidget {
  const _GridTile({
    required this.item,
    required this.unified,
    required this.showSelectionBorder,
  });
  final OneUiButtonGridItem item;
  final bool unified;
  final bool showSelectionBorder;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final fg = item.selected ? colors.primary : colors.onSurface;
    final glyph = OneUiIcon(item.icon, size: 30, color: fg);
    final icon = Container(
      width: 60,
      height: 60,
      decoration: ShapeDecoration(
        color: unified
            ? (theme.isDark ? colors.foreground : colors.component)
            : const Color(0x00000000),
        shape: const CircleBorder(),
      ),
      alignment: Alignment.center,
      child: glyph,
    );
    return OneUiTappable(
      onTap: item.onPressed,
      semanticsSelected: item.selected,
      borderRadius: OneUiRadius.mdBorder,
      child: Opacity(
        opacity: item.onPressed == null ? 0.4 : 1,
        child: Container(
          constraints: const BoxConstraints(minHeight: 91),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          decoration: ShapeDecoration(
            color: unified ? null : colors.containerBackground,
            shape: OneUiSquircleBorder(
              borderRadius: OneUiRadius.mdBorder,
              side: item.selected && showSelectionBorder
                  ? BorderSide(color: colors.primary, width: 1)
                  : BorderSide.none,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (item.badge == null)
                icon
              else
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    icon,
                    PositionedDirectional(
                      top: 0,
                      end: 0,
                      child: IgnorePointer(child: item.badge!),
                    ),
                  ],
                ),
              const SizedBox(height: 8),
              Text(
                item.label,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium.copyWith(color: fg),
              ),
              if (item.subtitle != null)
                Text(
                  item.subtitle!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
