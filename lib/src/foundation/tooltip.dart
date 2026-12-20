import 'package:flutter/widgets.dart';

import 'one_ui_elevation.dart';
import 'one_ui_motion.dart';
import 'one_ui_theme.dart';

/// Wraps a button or navigation destination with the SESL hover popup.
///
/// Buttons already include the hint in their accessible name. Navigation
/// destinations can expose a separate tooltip alongside the tab label.
Widget withSeslTooltip(
  BuildContext context, {
  required Widget child,
  required String? tooltip,
  String? semanticsTooltip,
  TooltipTriggerMode triggerMode = TooltipTriggerMode.longPress,
}) {
  if (tooltip == null || tooltip.isEmpty || Overlay.maybeOf(context) == null) {
    return child;
  }
  return _SeslTooltip(
    tooltip: tooltip,
    semanticsTooltip: semanticsTooltip,
    triggerMode: triggerMode,
    child: child,
  );
}

class _SeslTooltip extends StatefulWidget {
  const _SeslTooltip({
    required this.tooltip,
    required this.semanticsTooltip,
    required this.triggerMode,
    required this.child,
  });
  final String tooltip;
  final String? semanticsTooltip;
  final TooltipTriggerMode triggerMode;
  final Widget child;

  @override
  State<_SeslTooltip> createState() => _SeslTooltipState();
}

class _SeslTooltipState extends State<_SeslTooltip> {
  // sesl_tooltip_background's layer insets are outside the painted shape.
  static const _insets = EdgeInsets.symmetric(horizontal: 12, vertical: 6);
  bool _touch = false;

  // TooltipPopup.computePosition in the Clock settings action. A long press
  // prefers the lower edge, while hover prefers a centered popup above.
  Offset _position(TooltipPositionContext info, TextDirection direction) {
    final target = info.target;
    final size = info.tooltipSize;
    final window = info.overlaySize;
    final half = info.targetSize / 2;
    final above = target.dy - half.height - size.height;
    final below = target.dy + half.height;
    final fitsBelow = below + size.height <= window.height;
    final y = (_touch ? fitsBelow : above < 0) ? below : above;
    final x = !_touch
        ? target.dx - size.width / 2
        : direction == TextDirection.rtl
        ? target.dx + _insets.right
        : target.dx + half.width - size.width - _insets.right;
    final edge = _touch ? _insets.right : 20.0;
    final maxX = window.width - size.width;
    final left = x < 0 ? edge : x;
    return Offset(
      left.clamp(0.0, maxX),
      y.clamp(0.0, window.height - size.height),
    );
  }

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    final theme = OneUiTheme.of(context);
    final tooltipDuration = OneUiMotion.resolveDuration(
      context,
      OneUiMotion.fast,
    );
    // Reversing the decelerating quadratic yields the accelerating exit.
    return Listener(
      onPointerHover: (_) {
        if (_touch) setState(() => _touch = false);
      },
      child: RawTooltip(
        semanticsTooltip: widget.semanticsTooltip,
        triggerMode: widget.triggerMode,
        onTriggered: () {
          if (!_touch) setState(() => _touch = true);
        },
        positionDelegate: (info) => _position(info, direction),
        touchDelay: const Duration(milliseconds: 2500),
        hoverDelay: const Duration(milliseconds: 500),
        animationStyle: AnimationStyle(
          duration: tooltipDuration,
          reverseDuration: tooltipDuration,
          curve: Curves.decelerate,
        ),
        tooltipBuilder: (context, animation) => FadeTransition(
          opacity: animation,
          child: Padding(
            padding: _insets,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.isDark
                    ? const Color(0xFF3A3A3D)
                    : const Color(0xFFFCFCFF),
                borderRadius: BorderRadius.circular(22),
                boxShadow: OneUiElevation.medium.shadowsFor(
                  theme.colorScheme.brightness,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 16,
                ),
                child: Text(
                  widget.tooltip,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  // sesl_tooltip overrides the base tooltip size on its label.
                  style: theme.textTheme.body.copyWith(
                    fontSize: 16,
                    color: theme.isDark
                        ? const Color(0xFFFAFAFF)
                        : const Color(0xFF252528),
                  ),
                ),
              ),
            ),
          ),
        ),
        child: widget.child,
      ),
    );
  }
}
