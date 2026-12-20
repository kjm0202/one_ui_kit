import 'package:flutter/widgets.dart';

import '../foundation/one_ui_shapes.dart';
import '../foundation/one_ui_spacing.dart';
import '../foundation/one_ui_theme.dart';
import '../layout/one_ui_header.dart';
import 'one_ui_card.dart';
import 'one_ui_divider.dart';

/// Marks descendants as belonging to a continuous card group.
class OneUiCardGroupScope extends InheritedWidget {
  /// Provides a card-group scope to [child].
  const OneUiCardGroupScope({super.key, required super.child});

  /// Returns the nearest enclosing scope, if any.
  static OneUiCardGroupScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OneUiCardGroupScope>();

  /// Returns whether [context] belongs to a card group.
  static bool of(BuildContext context) => maybeOf(context) != null;

  @override
  bool updateShouldNotify(OneUiCardGroupScope oldWidget) => false;
}

/// Combines multiple rows in one continuous card surface.
class OneUiCardGroup extends StatelessWidget {
  /// Creates a grouped card with optional header and footer content.
  const OneUiCardGroup({
    super.key,
    required this.children,
    this.showDividers = true,
    this.dividerIndent = 20,
    this.dividerEndIndent = 20,
    this.dividerThickness = .75,
    this.header,
    this.headerWidget,
    this.footer,
    this.footerWidget,
    this.color,
    this.borderRadius = OneUiRadius.cardBorder,
    this.margin = EdgeInsets.zero,
  }) : _settings = false,
       assert(dividerIndent >= 0),
       assert(dividerEndIndent >= 0),
       assert(dividerThickness >= 0 && dividerThickness < double.infinity);

  /// A Galaxy Settings group with separators sized in physical pixels. The 16 dp
  /// divider insets shrink to 10 dp for windows narrower than 251 dp.
  /// Use with compact settings rows or a mixture of labels and controls.
  const OneUiCardGroup.settings({
    super.key,
    required this.children,
    this.showDividers = true,
    this.header,
    this.headerWidget,
    this.footer,
    this.footerWidget,
    this.color,
    this.borderRadius = OneUiRadius.cardBorder,
    this.margin = EdgeInsets.zero,
  }) : _settings = true,
       dividerIndent = 16,
       dividerEndIndent = 16,
       dividerThickness = 1;

  final bool _settings;

  /// Rows arranged vertically in the card.
  final List<Widget> children;

  /// Whether to insert separators between adjacent visible rows.
  /// Direct hidden [Visibility] and [Offstage] children are skipped for
  /// separator placement but retain their normal widget lifecycle.
  final bool showDividers;

  /// Leading inset of each separator.
  final double dividerIndent;

  /// Trailing inset of each separator.
  final double dividerEndIndent;

  /// Height of each separator, including the space it occupies.
  final double dividerThickness;

  /// Section title displayed above the card.
  final String? header;

  /// Custom header, taking precedence over [header].
  final Widget? headerWidget;

  /// Supporting text displayed below the card.
  final String? footer;

  /// Custom footer, taking precedence over [footer].
  final Widget? footerWidget;

  /// Custom color of the shared surface.
  final Color? color;

  /// Continuous corner radii of the shared surface.
  final BorderRadiusGeometry borderRadius;

  /// Space outside the entire group, including header and footer.
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final inset = _settings ? OneUiSpacing.listDividerInsetOf(context) : null;
    final thickness = _settings
        ? OneUiSpacing.listDividerThicknessOf(context, settings: true)
        : dividerThickness;
    final rows = <Widget>[];
    var hasVisibleRow = false;
    for (final child in children) {
      final visible =
          !(child is Visibility && !child.visible) &&
          !(child is Offstage && child.offstage);
      if (rows.isNotEmpty) {
        // Keep a slot between every pair so changing separator visibility
        // preserves the elements of unkeyed rows on either side.
        rows.add(
          SizedBox(
            child: visible && hasVisibleRow && showDividers
                ? OneUiDivider(
                    indent: inset ?? dividerIndent,
                    endIndent: inset ?? dividerEndIndent,
                    thickness: thickness,
                  )
                : null,
          ),
        );
      }
      rows.add(child);
      hasVisibleRow = hasVisibleRow || visible;
    }

    return Padding(
      padding: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (headerWidget != null)
            headerWidget!
          else if (header != null)
            OneUiSectionHeader(title: header!),
          OneUiCard(
            key: const ValueKey(#cardGroupSurface),
            padding: _settings && hasVisibleRow
                ? const EdgeInsets.only(top: 1)
                : EdgeInsets.zero,
            color: color,
            borderRadius: borderRadius,
            child: OneUiCardGroupScope(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: rows,
              ),
            ),
          ),
          if (footerWidget != null)
            footerWidget!
          else if (footer != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 0),
              child: Text(
                footer!,
                style: theme.textTheme.caption.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
