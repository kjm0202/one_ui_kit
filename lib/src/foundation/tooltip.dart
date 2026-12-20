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
  final theme = OneUiTheme.of(context);
  final tooltipDuration = OneUiMotion.resolveDuration(
    context,
    OneUiMotion.fast,
  );
  // Reversing the decelerating quadratic yields the accelerating exit.
  return RawTooltip(
    semanticsTooltip: semanticsTooltip,
    triggerMode: triggerMode,
    hoverDelay: const Duration(milliseconds: 500),
    animationStyle: AnimationStyle(
      duration: tooltipDuration,
      reverseDuration: tooltipDuration,
      curve: Curves.decelerate,
    ),
    tooltipBuilder: (context, animation) => FadeTransition(
      opacity: animation,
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
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          child: Text(
            tooltip,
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
    child: child,
  );
}
