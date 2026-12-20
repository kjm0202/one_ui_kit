import 'package:flutter/widgets.dart';

import '../foundation/control_scope.dart';
import '../foundation/foundation.dart';
import 'choice_motion.dart';

/// A circular controlled checkbox with optional indeterminate state.
class OneUiCheckbox extends StatefulWidget {
  /// Creates a controlled checkbox. For a mixed state, enable [tristate] and
  /// pass a null [value].
  const OneUiCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.tristate = false,
    this.activeColor,
    this.semanticsLabel,
  }) : assert(tristate || value != null);

  /// Whether the box is checked. Null represents the mixed state.
  final bool? value;

  /// Reports the next value. Rebuild with that value to update the box. A
  /// null callback disables interaction.
  final ValueChanged<bool?>? onChanged;

  /// Allows the user to cycle from unchecked to checked to mixed and back to
  /// unchecked.
  final bool tristate;

  /// Fill override for checked and mixed states. Defaults to the theme
  /// accent.
  final Color? activeColor;

  /// Accessible name when the control has no surrounding label.
  final String? semanticsLabel;

  @override
  State<OneUiCheckbox> createState() => _OneUiCheckboxState();
}

class _OneUiCheckboxState extends State<OneUiCheckbox> {
  void _toggle() {
    final value = widget.value;
    widget.onChanged?.call(
      value == null
          ? false
          : value
          ? (widget.tristate ? null : false)
          : true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = OneUiTheme.of(context).colorScheme;
    final parentEnabled = ControlScope.enabledOf(context);
    final enabled = parentEnabled && widget.onChanged != null;
    return Semantics(
      container: true,
      checked: widget.value ?? false,
      mixed: widget.value == null,
      enabled: enabled,
      label: widget.semanticsLabel,
      onTap: enabled ? _toggle : null,
      child: ExcludeSemantics(
        child: OneUiTappable(
          onTap: enabled ? _toggle : null,
          semanticsButton: false,
          borderRadius: OneUiRadius.pillBorder,
          child: Opacity(
            opacity: parentEnabled && !enabled ? .4 : 1,
            child: SizedBox.square(
              dimension: 40,
              child: Center(
                child: ChoiceTransition(
                  selected: widget.value != false,
                  builder: (context, t, selecting) => CustomPaint(
                    size: const Size.square(24),
                    painter: _CheckboxPainter(
                      t,
                      selecting,
                      widget.value == null,
                      widget.activeColor ?? colors.primary,
                      MediaQuery.highContrastOf(context)
                          ? colors.onSurface
                          : colors.brightness == Brightness.dark
                          ? const Color(0xFF636368)
                          : const Color(0xFFA3A3A7),
                      colors.onPrimary,
                    ),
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

class _CheckboxPainter extends CustomPainter {
  const _CheckboxPainter(
    this.progress,
    this.selecting,
    this.mixed,
    this.active,
    this.inactive,
    this.mark,
  );
  final double progress;
  final bool selecting, mixed;
  final Color active, inactive, mark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    // The S25 collapses the outline, fills the disc, then draws the tick.
    // Keep the touch target fixed while the painted shape contracts.
    final t = selecting ? progress : 1 - progress;
    final fill = selecting
        ? const Interval(66 / 283, 132 / 283).transform(t)
        : 1 - const Interval(166 / 283, 232 / 283).transform(t);
    final outline = selecting
        ? 1 - const Interval(0, .025).transform(t)
        : 1 - fill;
    final draw = selecting
        ? const Interval(.28, .68, curve: Curves.easeInOut).transform(t)
        : 1 - const Interval(.45, .63, curve: Curves.easeInOut).transform(t);
    // The reverse traversal mirrors the same two scale segments.
    final shrink =
        const Interval(
          0,
          133 / 283,
          curve: OneUiMotion.checkPress,
        ).transform(progress) -
        const Interval(
          133 / 283,
          1,
          curve: OneUiMotion.checkRelease,
        ).transform(progress);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1 - .2 * shrink);
    canvas.translate(-center.dx, -center.dy);
    if (outline > 0) {
      canvas.drawCircle(
        center,
        9,
        Paint()
          ..color = inactive.withValues(alpha: inactive.a * outline)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    if (fill > 0) {
      canvas.drawCircle(
        center,
        10,
        Paint()..color = active.withValues(alpha: active.a * fill),
      );
    }
    if (draw <= 0) {
      canvas.restore();
      return;
    }
    final path = Path();
    if (mixed) {
      path
        ..moveTo(7, 12)
        ..lineTo(17, 12);
    } else {
      path
        ..moveTo(7.16, 11.27)
        ..lineTo(11.04, 15.16)
        ..lineTo(16.81, 9.37);
    }
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * draw),
      Paint()
        ..color = mark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.85
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CheckboxPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      selecting != oldDelegate.selecting ||
      mixed != oldDelegate.mixed ||
      active != oldDelegate.active ||
      inactive != oldDelegate.inactive ||
      mark != oldDelegate.mark;
}
