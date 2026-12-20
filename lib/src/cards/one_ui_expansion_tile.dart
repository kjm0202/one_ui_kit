import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/icons.dart';
import 'one_ui_card.dart';
import 'one_ui_card_group.dart';
import 'one_ui_list_tile.dart';

/// A One UI list row that expands to reveal its child content.
///
/// In a lazily built list, give each tile a unique [PageStorageKey] to
/// restore its expanded or collapsed state when it scrolls back into view.
class OneUiExpansionTile extends StatefulWidget {
  /// Creates an expandable section. Add a stable Flutter page storage key
  /// when the tile lives in a scrollable list and should restore its
  /// expansion state.
  const OneUiExpansionTile({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.leading,
    this.initiallyExpanded = false,
    this.onExpansionChanged,
    this.maintainState = false,
    this.enabled = true,
    this.standalone,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    this.childrenPadding = EdgeInsets.zero,
  });

  /// Main label or content of the tappable header.
  final Widget title;

  /// Content displayed under the header when expanded.
  final List<Widget> children;

  /// Optional secondary content below [title] in the header.
  final Widget? subtitle;

  /// Optional widget before the header text.
  final Widget? leading;

  /// Initial expansion state when no saved state exists.
  final bool initiallyExpanded;

  /// Keeps the children mounted offstage after the tile collapses.
  final bool maintainState;

  /// Allows the user to toggle expansion.
  final bool enabled;

  /// Reports the new expansion state when the user toggles the header.
  final ValueChanged<bool>? onExpansionChanged;

  /// Overrides detection of a surrounding card group. True draws a separate
  /// card and false lets the group provide the surface.
  final bool? standalone;

  /// Insets around the tappable header.
  final EdgeInsetsGeometry padding;

  /// Insets around the expanded content.
  final EdgeInsetsGeometry childrenPadding;

  @override
  State<OneUiExpansionTile> createState() => _OneUiExpansionTileState();
}

class _OneUiExpansionTileState extends State<OneUiExpansionTile>
    with SingleTickerProviderStateMixin {
  // A separate bucket keeps expansion targets apart from scroll offsets.
  static final _storageByPage = Expando<PageStorageBucket>();

  PageStorageBucket? get _storage {
    if (widget.key is! PageStorageKey) return null;
    final page = PageStorage.maybeOf(context);
    return page == null ? null : (_storageByPage[page] ??= PageStorageBucket());
  }

  late bool _expanded =
      _storage?.readState(context) as bool? ?? widget.initiallyExpanded;
  late final AnimationController _controller = AnimationController(
    duration: OneUiMotion.normal,
    value: _expanded ? 1 : 0,
    vsync: this,
  );

  bool _reducedMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reducedMotion =
        OneUiMotion.reduceMotionOf(context) ||
        !TickerMode.valuesOf(context).enabled;
    if (_reducedMotion && _controller.isAnimating) {
      _controller.value = _expanded ? 1 : 0;
    }
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    _storage?.writeState(context, _expanded);
    if (_reducedMotion) {
      _controller.value = _expanded ? 1 : 0;
    } else if (_expanded) {
      _controller.animateTo(1, curve: OneUiMotion.standard);
    } else {
      _controller.animateBack(0, curve: OneUiMotion.standard);
    }
    widget.onExpansionChanged?.call(_expanded);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = OneUiTheme.of(context).colorScheme;
    final standalone = widget.standalone ?? !OneUiCardGroupScope.of(context);
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: Semantics(
            expanded: _expanded,
            child: OneUiListTile(
              standalone: false,
              enabled: widget.enabled,
              titleWidget: widget.title,
              subtitleWidget: widget.subtitle,
              leading: widget.leading,
              padding: widget.padding,
              onTap: widget.enabled ? _toggle : null,
              trailing: ExcludeSemantics(
                child: RotationTransition(
                  turns: _controller.drive(Tween<double>(begin: 0, end: .5)),
                  child: OneUiIcon(
                    OneUiIcons.chevronDown,
                    size: 20,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _controller,
          child: Padding(
            padding: widget.childrenPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: widget.children,
            ),
          ),
          builder: (context, child) {
            final offstage = !_expanded && _controller.isDismissed;
            if (offstage && !widget.maintainState) {
              return const SizedBox.shrink();
            }
            return Offstage(
              offstage: offstage,
              child: TickerMode(
                enabled: !offstage,
                child: ExcludeFocus(
                  excluding: !_expanded,
                  child: ExcludeSemantics(
                    excluding: !_expanded,
                    child: IgnorePointer(
                      ignoring: !_expanded,
                      child: ClipRect(
                        child: Align(
                          heightFactor: _controller.value,
                          alignment: Alignment.topCenter,
                          child: OneUiCardGroupScope(child: child!),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
    return standalone
        ? OneUiCard(padding: EdgeInsets.zero, child: content)
        : content;
  }
}
