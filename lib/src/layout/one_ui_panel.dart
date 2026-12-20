import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import 'one_ui_container.dart';

/// A rounded panel for content presented over an underlying view.
class OneUiPanel extends StatelessWidget {
  /// Creates a panel with optional handle, header actions and bottom bar.
  const OneUiPanel({
    super.key,
    required this.child,
    this.showHandle = true,
    this.title,
    this.titleWidget,
    this.actions = const [],
    this.bottomBar,
    this.padding = const EdgeInsets.all(OneUiSpacing.sm),
    this.margin,
    this.backgroundColor,
    this.borderRadius = OneUiRadius.sheetBorder,
    this.useBlur = false,
  }) : assert(title == null || titleWidget == null);

  /// Main content; the panel grows with its contents.
  final Widget child;

  /// Whether to display the decorative drag handle.
  final bool showHandle;

  /// Optional heading text.
  final String? title;

  /// Custom heading in place of [title].
  final Widget? titleWidget;

  /// Widgets displayed at the trailing side of the heading.
  final List<Widget> actions;

  /// Optional navigation or action area beneath the main content.
  final Widget? bottomBar;

  /// Insets around the panel's content.
  final EdgeInsetsGeometry padding;

  /// Space outside the panel.
  final EdgeInsetsGeometry? margin;

  /// Overrides the page background or the blur tint.
  final Color? backgroundColor;

  /// Panel corner radii.
  final BorderRadiusGeometry borderRadius;

  /// Requests a blurred surface instead of the solid page background.
  final bool useBlur;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final heading = titleWidget ?? (title == null ? null : Text(title!));

    return OneUiContainer(
      padding: padding,
      margin: margin,
      borderRadius: borderRadius,
      color:
          backgroundColor ??
          (useBlur && theme.blurEnabled ? null : colors.background),
      useBlur: useBlur,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showHandle) ...[
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.onSurface.withValues(alpha: 0.6),
                  borderRadius: OneUiRadius.pillBorder,
                ),
              ),
            ),
            const SizedBox(height: OneUiSpacing.sm),
          ],
          if (heading != null || actions.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (heading != null)
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: DefaultTextStyle.merge(
                        style: theme.textTheme.subheadingEmphasised,
                        child: heading,
                      ),
                    ),
                  ),
                if (heading != null && actions.isNotEmpty)
                  const SizedBox(width: OneUiSpacing.xs),
                if (actions.isNotEmpty)
                  Flexible(
                    child: Wrap(
                      spacing: OneUiSpacing.xs,
                      runSpacing: OneUiSpacing.xs,
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: actions,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: OneUiSpacing.sm),
          ],
          KeyedSubtree(key: const ValueKey(#panelBody), child: child),
          if (bottomBar != null) ...[
            const SizedBox(height: OneUiSpacing.sm),
            bottomBar!,
          ],
        ],
      ),
    );
  }
}
