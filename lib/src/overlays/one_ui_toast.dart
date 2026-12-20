import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../app/app.dart';
import '../foundation/foundation.dart';
import '../icons/icons.dart';

/// Visual treatment of a toast or snackbar action.
enum OneUiToastActionStyle {
  /// Places the action text on a filled pill.
  pill,

  /// Uses a text action with no filled pill.
  text,
}

/// Visual treatment and placement of toast feedback.
enum OneUiToastStyle {
  /// Theme-aware feedback that can include an action and follows the page's
  /// bottom obstruction.
  inApp,

  /// Neutral system-style feedback drawn in Flutter. Supports an icon and
  /// message.
  system,
}

/// Floating pill-shaped feedback with optional icon and action.
class OneUiToast extends StatelessWidget {
  /// Creates a lightweight feedback surface. Use [showOneUiToast] for
  /// placement and automatic dismissal.
  const OneUiToast({
    super.key,
    required this.message,
    this.icon,
    this.iconWidget,
    this.actionLabel,
    this.onActionPressed,
    this.actionStyle = OneUiToastActionStyle.pill,
    this.style = OneUiToastStyle.inApp,
  }) : assert(
         style != OneUiToastStyle.system ||
             (actionLabel == null && onActionPressed == null),
       );

  /// Short feedback message announced as a live region.
  final String message;

  /// Optional leading One UI glyph. [iconWidget] takes precedence.
  final OneUiIconData? icon;

  /// Replaces the leading glyph with custom content.
  final Widget? iconWidget;

  /// Visible label for the optional action. Available in the in-app style.
  final String? actionLabel;

  /// Action callback. With [actionLabel] and no callback, the action is
  /// displayed disabled.
  final VoidCallback? onActionPressed;

  /// Visual treatment of the optional action label.
  final OneUiToastActionStyle actionStyle;

  /// Controls the toast's appearance and whether it supports an action.
  final OneUiToastStyle style;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final system = style == OneUiToastStyle.system;
    final snackbar = this is OneUiSnackbar;
    final leading =
        iconWidget ?? (icon == null ? null : OneUiIcon(icon!, size: 24));
    final label = Semantics(
      liveRegion: true,
      child: Text(
        message,
        maxLines: snackbar
            ? null
            : system
            ? 2
            : 3,
        overflow: snackbar ? TextOverflow.clip : TextOverflow.ellipsis,
        style: system
            ? theme.textTheme.body.copyWith(color: OneUiColors.white)
            : snackbar
            ? theme.textTheme.body.copyWith(
                color: OneUiColors.lightForeground,
                fontSize: 14,
              )
            : theme.textTheme.body,
      ),
    );
    final action = actionLabel == null
        ? null
        : _ToastAction(
            label: actionLabel!,
            onPressed: onActionPressed,
            style: actionStyle,
            snackbar: snackbar,
          );
    return OneUiBlurSurface(
      // SystemUI sem_text_toast uses framework toast_frame. Its 22dp
      // radius stays fixed as a second line increases the surface height.
      shape: snackbar || system ? _feedbackShape : const StadiumBorder(),
      shadows: system
          ? null
          : [
              BoxShadow(
                color: const Color(0xFF000000)
                    .withValues(alpha: theme.isDark ? 0.35 : 0.18),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
      color: system
          ? const Color(0xE647474A)
          : snackbar
          ? const Color(0xFF4D4D52)
          : colors.background,
      // SystemUIToast requests SemBlurInfo when attached. Use the Flutter
      // theme's blur preference and leave app toasts and snackbars opaque.
      enableBlur: system ? null : false,
      borderSide: system || snackbar ? BorderSide.none : null,
      constraints: system || snackbar
          ? const BoxConstraints(minHeight: 44)
          : null,
      padding: system
          ? const EdgeInsets.symmetric(horizontal: 20, vertical: 9)
          : snackbar
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: snackbar
          ? SingleChildScrollView(
              primary: false,
              reverse: action != null,
              child: _SnackbarLayout(
                stacked:
                    _hardBreak.hasMatch(message) ||
                    (actionLabel != null && _hardBreak.hasMatch(actionLabel!)),
                suggestion: actionStyle == OneUiToastActionStyle.pill,
                action: action,
                message: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: leading == null
                      ? label
                      : Wrap(
                          spacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [leading, label],
                        ),
                ),
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading != null) ...[
                  leading,
                  SizedBox(width: system ? 8 : 10),
                ],
                Flexible(child: label),
                if (action != null) ...[
                  const SizedBox(width: 10),
                  Flexible(child: action),
                ],
              ],
            ),
    );
  }
}

final _hardBreak = RegExp(r'[\r\n\u0085\u2028\u2029]');

const _feedbackShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(22)),
);

// Measure the real message (including any custom glyph) and the action.
// Keeping both in the same slots preserves focus through a line break.
class _SnackbarLayout extends MultiChildRenderObjectWidget {
  _SnackbarLayout({
    required Widget message,
    required Widget? action,
    required this.stacked,
    required this.suggestion,
  }) : super(children: [message, ?action]);

  final bool stacked;
  final bool suggestion;

  _SnackbarStyle _style(BuildContext context) => (
    vertical: stacked,
    pill: suggestion,
    direction: Directionality.of(context),
  );

  @override
  _RenderSnackbar createRenderObject(BuildContext context) =>
      _RenderSnackbar(_style(context));

  @override
  void updateRenderObject(BuildContext context, _RenderSnackbar renderObject) {
    renderObject.style = _style(context);
  }
}

typedef _SnackbarStyle = ({bool vertical, bool pill, TextDirection direction});

class _SnackbarData extends ContainerBoxParentData<RenderBox> {}

class _RenderSnackbar extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SnackbarData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SnackbarData> {
  _RenderSnackbar(this._style);
  _SnackbarStyle _style;

  set style(_SnackbarStyle value) {
    if (value == _style) return;
    _style = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SnackbarData) child.parentData = _SnackbarData();
  }

  Size _layout(BoxConstraints box, {required bool dry}) {
    final measure = dry
        ? ChildLayoutHelper.dryLayoutChild
        : ChildLayoutHelper.layoutChild;
    final message = firstChild!;
    final action = childAfter(message);
    final text = measure(message, box.loosen());
    final inlineEnd = _style.pill ? 6.0 : 0.0;
    Size button(double end) => action == null
        ? Size.zero
        : measure(
            action,
            BoxConstraints(maxWidth: math.max(0, box.maxWidth - end)),
          );
    var tap = button(inlineEnd);
    final below =
        action != null &&
        (_style.vertical || text.width + tap.width + inlineEnd > box.maxWidth);
    // SESL has different trailing margins for stacked and inline actions.
    final end = action == null
        ? 0.0
        : below
        ? 12.0
        : inlineEnd;
    if (below && tap.width + end > box.maxWidth) tap = button(end);
    final width = below
        ? math.max(text.width, tap.width + end)
        : text.width + tap.width + end;
    final height = below
        ? text.height + tap.height + 6
        : math.max(text.height, tap.height + (_style.pill ? 12 : 0));
    final result = box.constrain(Size(width, math.max(44, height)));
    if (!dry) {
      final rtl = _style.direction == TextDirection.rtl;
      (message.parentData! as _SnackbarData).offset = Offset(
        rtl ? result.width - text.width : 0,
        below ? 0 : (result.height - text.height) / 2,
      );
      if (action != null) {
        (action.parentData! as _SnackbarData).offset = Offset(
          rtl ? end : result.width - end - tap.width,
          below
              ? result.height - 6 - tap.height
              : (result.height - tap.height) / 2,
        );
      }
    }
    return result;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _layout(constraints, dry: true);

  @override
  void performLayout() => size = _layout(constraints, dry: false);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

class _ToastAction extends StatelessWidget {
  const _ToastAction({
    required this.label,
    required this.onPressed,
    required this.style,
    required this.snackbar,
  });
  final bool snackbar;
  final String label;
  final VoidCallback? onPressed;
  final OneUiToastActionStyle style;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final pill = style == OneUiToastActionStyle.pill;
    const black = Color(0xFF000000);
    const white = Color(0xFFFFFFFF);
    final foreground = snackbar
        ? (pill ? OneUiColors.darkBackground : OneUiColors.darkSettingsValue)
        : pill
        ? (theme.isDark ? black : white)
        : (onPressed == null ? colors.onSurfaceVariant : colors.primary);
    final background = snackbar
        ? OneUiColors.lightForeground
        : theme.isDark
        ? white
        : black;
    Widget content = Padding(
      padding: snackbar
          ? EdgeInsets.symmetric(horizontal: pill ? 16 : 20, vertical: 2)
          : pill
          ? const EdgeInsets.symmetric(horizontal: 18, vertical: 5)
          : const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: theme.textTheme.labelMedium.copyWith(
          color: !pill && onPressed == null
              ? colors.disabledColor(foreground)
              : foreground,
          fontSize: snackbar ? (pill ? 13 : 14) : null,
          fontWeight: snackbar ? FontWeight.w600 : FontWeight.w700,
        ),
      ),
    );
    if (snackbar) {
      content = ConstrainedBox(
        constraints: BoxConstraints(minHeight: pill ? 32 : 44),
        child: Center(widthFactor: 1, heightFactor: 1, child: content),
      );
    }
    if (pill) {
      content = Opacity(
        opacity: onPressed == null ? OneUiColors.disabledAlpha : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: background,
            borderRadius: snackbar
                ? _feedbackShape.borderRadius
                : BorderRadius.circular(20),
          ),
          child: content,
        ),
      );
    }
    return OneUiTappable(
      onTap: onPressed,
      pressedOverlay: !snackbar
          ? null
          : pill
          ? OneUiColors.snackbarSuggestActionRipple
          : OneUiColors.snackbarActionRipple,
      shape: snackbar ? _feedbackShape : const StadiumBorder(),
      child: content,
    );
  }
}

/// Action-bearing feedback with a trailing action that moves below long
/// messages. In a short viewport the action stays reachable by scrolling.
class OneUiSnackbar extends OneUiToast {
  /// Creates a snackbar surface for a message with an optional action. Use
  /// [showOneUiSnackbar] to display it above bottom chrome.
  const OneUiSnackbar({
    super.key,
    required super.message,
    super.icon,
    super.iconWidget,
    super.actionLabel,
    super.onActionPressed,
    super.actionStyle,
  });
}

/// A handle that may be dismissed repeatedly without affecting another toast.
class OneUiToastHandle {
  OneUiToastHandle._(this._overlay);
  final OverlayState _overlay;
  OverlayEntry? _entry;
  bool _dismissed = false;

  /// Whether this feedback was dismissed, replaced, or removed with its
  /// overlay.
  bool get isDismissed => _dismissed;

  /// Removes this feedback if it is still showing. Repeated calls are safe.
  void dismiss() {
    if (_dismissed) return;
    _dismissed = true;
    if (identical(_activeToasts[_overlay], this)) {
      _activeToasts[_overlay] = null;
    }
    final entry = _entry;
    _entry = null;
    if (entry != null) {
      entry.remove();
      entry.dispose();
    }
  }

  void _unmounted() {
    _dismissed = true;
    if (identical(_activeToasts[_overlay], this)) {
      _activeToasts[_overlay] = null;
    }
    _entry = null;
  }
}

final _activeToasts = Expando<OneUiToastHandle>();

/// Shows one transient toast per overlay; a new toast replaces the old one.
///
/// Call from a context under the page's overlay. In-app feedback follows the
/// nearest scaffold's bottom obstruction when the caller is in its subtree.
/// The returned [OneUiToastHandle] can dismiss the toast before [duration]
/// expires. System-style toasts support a message and icon.
OneUiToastHandle showOneUiToast({
  required BuildContext context,
  required String message,
  OneUiIconData? icon,
  Widget? iconWidget,
  String? actionLabel,
  VoidCallback? onActionPressed,
  OneUiToastActionStyle actionStyle = OneUiToastActionStyle.pill,
  OneUiToastStyle style = OneUiToastStyle.inApp,
  Duration? duration,
}) => _showFeedback(
  context: context,
  duration:
      duration ?? Duration(seconds: style == OneUiToastStyle.system ? 2 : 3),
  style: style,
  builder: (action) => OneUiToast(
    message: message,
    icon: icon,
    iconWidget: iconWidget,
    actionLabel: actionLabel,
    onActionPressed: action,
    actionStyle: actionStyle,
    style: style,
  ),
  onActionPressed: onActionPressed,
);

/// Shows a snackbar above the bottom of the current page and returns a handle
/// for early dismissal. Action activation dismisses it before running the
/// callback. Each overlay displays one snackbar or toast at a time.
OneUiToastHandle showOneUiSnackbar({
  required BuildContext context,
  required String message,
  OneUiIconData? icon,
  String? actionLabel,
  VoidCallback? onActionPressed,
  OneUiToastActionStyle actionStyle = OneUiToastActionStyle.pill,
  Duration duration = const Duration(seconds: 3),
}) => _showFeedback(
  context: context,
  duration: duration,
  snackbar: true,
  builder: (action) => OneUiSnackbar(
    message: message,
    icon: icon,
    actionLabel: actionLabel,
    onActionPressed: action,
    actionStyle: actionStyle,
  ),
  onActionPressed: onActionPressed,
);

OneUiToastHandle _showFeedback({
  required BuildContext context,
  required Duration duration,
  required Widget Function(VoidCallback?) builder,
  required VoidCallback? onActionPressed,
  OneUiToastStyle style = OneUiToastStyle.inApp,
  bool snackbar = false,
}) {
  assert(!duration.isNegative);
  final overlay = Overlay.of(context);
  final direction = Directionality.of(context);
  final localReduction =
      OneUiMotion.reduceMotionOf(context) &&
      !OneUiMotion.reduceMotionOf(overlay.context);
  final themes = InheritedTheme.capture(from: context, to: overlay.context);
  final geometry = OneUiScaffoldGeometry.maybeOf(context)?.bottomInset;
  _activeToasts[overlay]?.dismiss();
  final handle = OneUiToastHandle._(overlay);
  final entry = OverlayEntry(
    maintainState: true,
    builder: (context) {
      Widget feedback = _ToastLifetime(
        handle: handle,
        duration: duration,
        style: style,
        geometry: geometry,
        snackbar: snackbar,
        child: builder(
          onActionPressed == null
              ? null
              : () {
                  if (handle.isDismissed) return;
                  handle.dismiss();
                  onActionPressed();
                },
        ),
      );
      if (localReduction) {
        feedback = MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: feedback,
        );
      }
      return themes.wrap(
        Directionality(textDirection: direction, child: feedback),
      );
    },
  );
  handle._entry = entry;
  _activeToasts[overlay] = handle;
  overlay.insert(entry);
  return handle;
}

class _ToastLifetime extends StatefulWidget {
  const _ToastLifetime({
    required this.handle,
    required this.duration,
    required this.geometry,
    required this.snackbar,
    required this.style,
    required this.child,
  });
  final OneUiToastHandle handle;
  final Duration duration;
  final ValueListenable<double>? geometry;
  final bool snackbar;
  final OneUiToastStyle style;
  final Widget child;

  @override
  State<_ToastLifetime> createState() => _ToastLifetimeState();
}

class _ToastLifetimeState extends State<_ToastLifetime>
    with SingleTickerProviderStateMixin {
  static const _enter = Duration(milliseconds: 300);
  static const _exit = Duration(milliseconds: 150);
  late final AnimationController _lifetime = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );
  bool _started = false;
  bool _animate = false;

  bool get _system => widget.style == OneUiToastStyle.system;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = OneUiMotion.reduceMotionOf(context);
    if (_started) {
      if (reduceMotion && _animate) {
        _animate = false;
        final elapsed = _lifetime.lastElapsedDuration ?? Duration.zero;
        final remaining = widget.duration - elapsed;
        _lifetime.duration = remaining < Duration.zero
            ? Duration.zero
            : remaining;
        _lifetime.forward(from: 0);
      }
      return;
    }
    _started = true;
    _animate = _system && !reduceMotion;
    // The ticker owns the lifetime and is canceled when the overlay is removed.
    _lifetime.duration = _animate
        ? widget.duration + _enter + _exit
        : widget.duration;
    _lifetime.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.handle.dismiss();
        });
      }
    });
    _lifetime.forward();
  }

  @override
  void dispose() {
    _lifetime.dispose();
    widget.handle._unmounted();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final systemBottom = math.max(
      8.0,
      math.max(media.padding.bottom, media.viewPadding.bottom),
    );
    Widget child = widget.child;
    if (_animate) {
      child = AnimatedBuilder(
        animation: _lifetime,
        child: child,
        builder: (_, content) {
          final total = _lifetime.duration!.inMicroseconds;
          final elapsed = _lifetime.value * total;
          final remaining = total - elapsed;
          final enter = (elapsed / _enter.inMicroseconds).clamp(0.0, 1.0);
          final leave = (remaining / _exit.inMicroseconds).clamp(0.0, 1.0);
          final opacity = math.min((enter * 2).clamp(0.0, 1.0), leave);
          final scale = enter < 1
              ? .85 + .15 * const Cubic(.4, .7, .4, .9).transform(enter)
              : 1 - .12 * const Cubic(.15, .05, .69, 1).transform(1 - leave);
          return Opacity(
            opacity: opacity,
            alwaysIncludeSemantics: true,
            child: Transform.scale(scale: scale, child: content),
          );
        },
      );
    }
    if (_system) child = IgnorePointer(child: child);
    Widget position(double inset) {
      final bottom = _system
          ? math.max(systemBottom + 80, media.viewInsets.bottom + 16)
          : widget.snackbar
          ? math.max(
              inset,
              media.viewInsets.bottom > 0
                  ? media.viewInsets.bottom + 3
                  : media.padding.bottom + 79,
            )
          : math.max(
                  inset,
                  math.max(media.padding.bottom, media.viewInsets.bottom),
                ) +
                16;
      return Positioned(
        left: media.padding.left + 16,
        right: media.padding.right + 16,
        bottom: bottom,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 420,
              maxHeight: widget.snackbar
                  ? math.max(0, media.size.height - media.padding.top - bottom)
                  : double.infinity,
            ),
            child: child,
          ),
        ),
      );
    }

    final geometry = widget.geometry;
    if (geometry == null || _system) return position(0);
    return ValueListenableBuilder<double>(
      valueListenable: geometry,
      builder: (_, inset, _) => position(inset),
    );
  }
}
