import 'package:flutter/widgets.dart';

import '../foundation/control_scope.dart';
import '../foundation/foundation.dart';
import 'one_ui_radio_indicator.dart';

/// A controlled radio choice in a group.
class OneUiRadio<T> extends StatefulWidget {
  /// Creates one choice in a controlled group. Supply the same [groupValue]
  /// to all choices and give each its own [value].
  const OneUiRadio({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.toggleable = false,
    this.activeColor,
    this.inactiveBorder,
    this.semanticsLabel,
  });

  /// Value associated with this choice.
  final T value;

  /// Current selection in the group. The choice is selected when it equals
  /// [value].
  final T? groupValue;

  /// Reports [value] on selection or null on deselection when [toggleable] is
  /// set. A null callback disables the choice.
  final ValueChanged<T?>? onChanged;

  /// Lets the user clear a selected choice by activating it again.
  final bool toggleable;

  /// Ring and dot color when selected. Defaults to the theme accent.
  final Color? activeColor;

  /// Optional unselected ring. Its width is limited to the 10dp radius.
  /// The ring transitions to the standard 2dp accent stroke on selection.
  final BorderSide? inactiveBorder;

  /// Accessible name for the choice when its visible label is outside the
  /// control.
  final String? semanticsLabel;

  @override
  State<OneUiRadio<T>> createState() => _OneUiRadioState<T>();
}

class _OneUiRadioState<T> extends State<OneUiRadio<T>> {
  bool get _selected => widget.value == widget.groupValue;
  void _select() {
    if (!_selected) {
      widget.onChanged?.call(widget.value);
    } else if (widget.toggleable) {
      widget.onChanged?.call(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    assert((widget.inactiveBorder?.width ?? 2) <= 10);
    final colors = OneUiTheme.of(context).colorScheme;
    final active = widget.activeColor ?? colors.primary;
    final parentEnabled = ControlScope.enabledOf(context);
    final enabled = parentEnabled && widget.onChanged != null;
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: _selected,
      enabled: enabled,
      label: widget.semanticsLabel,
      onTap: enabled ? _select : null,
      child: ExcludeSemantics(
        child: OneUiTappable(
          onTap: enabled ? _select : null,
          semanticsButton: false,
          borderRadius: OneUiRadius.pillBorder,
          child: Opacity(
            opacity: parentEnabled && !enabled ? .4 : 1,
            child: SizedBox.square(
              dimension: 40,
              child: Center(
                child: OneUiRadioIndicator(
                  selected: _selected,
                  activeColor: active,
                  inactiveBorder:
                      widget.inactiveBorder ??
                      BorderSide(
                        color: MediaQuery.highContrastOf(context)
                            ? colors.onSurface
                            : colors.brightness == Brightness.dark
                            ? const Color(0xFF636368)
                            : const Color(0xFFA3A3A7),
                        width: 1.5,
                      ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
