import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';

/// Shared selection timeline. A second tap reverses the visible transition
/// instead of scheduling another full cycle from the opposite end.
class ChoiceTransition extends StatefulWidget {
  const ChoiceTransition({
    super.key,
    required this.selected,
    required this.builder,
  });

  final bool selected;

  /// The fraction selected, and whether the current cycle began by selecting.
  final Widget Function(BuildContext, double, bool) builder;

  static BorderSide outline(BuildContext context, {bool radio = false}) {
    final colors = OneUiTheme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    return BorderSide(
      color: MediaQuery.highContrastOf(context)
          ? colors.onSurface
          : colors.onSurface.withValues(
              alpha: dark
                  ? .33
                  : radio
                  ? .35
                  : .28,
            ),
      width: 1.5,
    );
  }

  @override
  State<ChoiceTransition> createState() => _ChoiceTransitionState();
}

class _ChoiceTransitionState extends State<ChoiceTransition>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(
    value: widget.selected ? 1 : 0,
    duration: const Duration(milliseconds: 283),
    vsync: this,
  );
  bool _reduced = false;
  bool _selecting = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = OneUiMotion.reduceMotionOf(context);
    if (_reduced) _progress.value = widget.selected ? 1 : 0;
  }

  @override
  void didUpdateWidget(ChoiceTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected == widget.selected) return;
    // Keep the same sequence of shapes when reversing an unfinished tap.
    // The last tick can paint an endpoint before the ticker marks itself
    // complete. A tap on that exact frame still starts the other sequence.
    if (_progress.value == 0 || _progress.value == 1) {
      _selecting = widget.selected;
    }
    if (_reduced) {
      _progress.value = widget.selected ? 1 : 0;
    } else if (widget.selected) {
      _progress.forward();
    } else {
      _progress.reverse();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _progress,
    builder: (context, _) =>
        widget.builder(context, _progress.value, _selecting),
  );
}
