import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/icons.dart';
import '../overlays/one_ui_progress_indicator.dart';

/// Pulls down at the leading edge of a vertical scroll view to refresh it.
///
/// Use [AlwaysScrollableScrollPhysics] on the scroll view if it should refresh
/// even when its contents fit within the viewport. The indicator uses the
/// SESL refresh surface unless the theme overrides the container background.
class OneUiRefreshIndicator extends StatefulWidget {
  /// Wraps a vertical scrollable with pull-to-refresh. If short content
  /// should still respond to a pull, give the child scroll view
  /// always-scrollable physics.
  const OneUiRefreshIndicator({
    super.key,
    required this.child,
    required this.onRefresh,
    this.triggerDistance = 72,
    this.displacement = 40,
    this.semanticsLabel = 'Refreshing',
    this.refreshActionLabel = 'Refresh',
    this.notificationPredicate = defaultScrollNotificationPredicate,
  }) : assert(triggerDistance > 0 && triggerDistance < double.infinity),
       assert(displacement >= 0 && displacement < double.infinity),
       assert(refreshActionLabel != '');

  /// Scrollable content that emits the notifications used to track a pull.
  final Widget child;

  /// Starts the refresh and returns a future that completes when the
  /// indicator can dismiss.
  final Future<void> Function() onRefresh;

  /// Pull distance in logical pixels required to arm the refresh before
  /// release.
  final double triggerDistance;

  /// Resting offset of the indicator from the scrollable's leading edge, in
  /// logical pixels.
  final double displacement;

  /// Accessible status text announced during refresh.
  final String semanticsLabel;

  /// Name of the screen-reader action that starts a refresh.
  final String refreshActionLabel;

  /// Chooses which scroll notifications drive refresh. The default listens to
  /// the nearest scrollable.
  final ScrollNotificationPredicate notificationPredicate;

  @override
  OneUiRefreshIndicatorState createState() => OneUiRefreshIndicatorState();
}

/// State used to start a refresh programmatically with [show].
class OneUiRefreshIndicatorState extends State<OneUiRefreshIndicator>
    with SingleTickerProviderStateMixin {
  /// Creates the state used by [OneUiRefreshIndicator.createState].
  ///
  /// To trigger [show], attach a `GlobalKey<OneUiRefreshIndicatorState>` to
  /// the indicator and call the method on its mounted state.
  OneUiRefreshIndicatorState();

  static const _maxOverpull = 100.0;
  late final _display = AnimationController.unbounded(vsync: this);
  double? _pullDistance;
  double _carry = 0;
  int? _dragDepth;
  BuildContext? _dragSource;
  final _pointers = <int>{};
  Future<void>? _refresh;
  bool _spinner = false;
  bool _reduceMotion = false;
  AxisDirection _direction = AxisDirection.down;
  AxisDirection _lastScrollDirection = AxisDirection.down;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = OneUiMotion.reduceMotionOf(context);
    if (_reduceMotion && _display.isAnimating) {
      _display.value = _refresh == null ? 0 : widget.triggerDistance;
    }
  }

  @override
  void didUpdateWidget(OneUiRefreshIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_refresh != null &&
        widget.triggerDistance != oldWidget.triggerDistance) {
      _settle(widget.triggerDistance);
    }
  }

  @override
  void dispose() {
    _display.dispose();
    super.dispose();
  }

  void _settle(double target) {
    if (_reduceMotion || _display.value == target) {
      _display.value = target;
    } else {
      _display.animateTo(
        target,
        duration: OneUiMotion.fast,
        curve: OneUiMotion.standard,
      );
    }
  }

  /// Shows the indicator until [OneUiRefreshIndicator.onRefresh] completes.
  ///
  /// Returns the in-progress operation if refresh is already running.
  Future<void> show() {
    if (_refresh case final refresh?) return refresh;
    final refresh = Future<void>.microtask(widget.onRefresh).whenComplete(() {
      if (mounted) {
        setState(() => _refresh = null);
        _settle(0);
      }
    });
    setState(() {
      _refresh = refresh;
      _spinner = true;
      _pullDistance = null;
      _dragDepth = null;
      _dragSource = null;
      _direction = _lastScrollDirection;
    });
    _settle(widget.triggerDistance);
    return refresh;
  }

  void _endPull({required bool canRefresh}) {
    final armed = canRefresh && _pullDistance! >= widget.triggerDistance;
    _pullDistance = null;
    _dragDepth = null;
    _dragSource = null;
    if (armed) {
      unawaited(show());
    } else {
      _settle(0);
    }
  }

  void _release(PointerEvent event) {
    if (!_pointers.remove(event.pointer) ||
        _pointers.isNotEmpty ||
        _pullDistance == null) {
      return;
    }
    _endPull(canRefresh: event is PointerUpEvent);
  }

  bool _onMetrics(ScrollMetricsNotification notification) {
    if (notification.metrics.axis == Axis.vertical &&
        widget.notificationPredicate(notification.asScrollUpdate()) &&
        (_dragDepth == null || identical(_dragSource, notification.context))) {
      _lastScrollDirection = notification.metrics.axisDirection;
    }
    return false;
  }

  void _dragTo(double distance) {
    _pullDistance = math.max(0, distance);
    // Preserve the current onscreen position when catching a returning
    // indicator, but arm only from the distance travelled by this drag.
    _display.value = math.min(
      _carry + _pullDistance!,
      widget.triggerDistance + _maxOverpull,
    );
  }

  bool _onScroll(ScrollNotification notification) {
    final metrics = notification.metrics;
    if (metrics.axis != Axis.vertical ||
        !widget.notificationPredicate(notification) ||
        _refresh != null) {
      return false;
    }
    final atEdge = metrics.extentBefore == 0;
    if (notification is ScrollStartNotification) {
      if (notification.dragDetails != null && atEdge && _dragDepth == null) {
        _display.stop();
        _pullDistance = 0;
        _carry = _display.value;
        _dragDepth = notification.depth;
        _dragSource = notification.context;
        _spinner = false;
        _direction = _lastScrollDirection = metrics.axisDirection;
      }
      return false;
    }
    if (_pullDistance == null ||
        _dragDepth != notification.depth ||
        !identical(_dragSource, notification.context)) {
      return false;
    }
    if (!atEdge || metrics.axisDirection != _direction) {
      _endPull(canRefresh: false);
      return false;
    }
    switch (notification) {
      case ScrollUpdateNotification():
        if (notification.dragDetails == null) {
          // A jump, wheel tick or simulated update cannot commit a pull.
          _endPull(canRefresh: false);
        } else {
          // Use only movement since this drag started. A bouncing viewport
          // may already be outside its bounds when a new drag starts.
          _dragTo(_pullDistance! - (notification.scrollDelta ?? 0));
        }
      case OverscrollNotification():
        if (notification.dragDetails != null) {
          // Clamping physics reports rejected deltas at the leading boundary.
          // On short lists a reversal is rejected at the other boundary too.
          _dragTo(_pullDistance! - notification.overscroll);
        }
      case ScrollEndNotification():
        _endPull(
          canRefresh: _pointers.isEmpty && notification.dragDetails != null,
        );
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = OneUiTheme.of(context).colorScheme;
    // sesl_swipe_refresh_background_light / dark are distinct from cards.
    final dark = colors.brightness == Brightness.dark;
    final defaultSurface = dark
        ? OneUiColors.darkContainerBackground
        : OneUiColors.lightContainerBackground;
    final background = colors.containerBackground == defaultSurface
        ? (dark ? const Color(0xFF252528) : const Color(0xFFFAFAFF))
        : colors.containerBackground;
    final refreshing = _refresh != null;
    final list = NotificationListener<OverscrollIndicatorNotification>(
      onNotification: (notification) {
        if (notification.leading && notification.depth == _dragDepth) {
          notification.disallowIndicator();
        }
        return false;
      },
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: _onMetrics,
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: Listener(
            onPointerDown: (event) => _pointers.add(event.pointer),
            onPointerUp: _release,
            onPointerCancel: _release,
            child: widget.child,
          ),
        ),
      ),
    );
    return Semantics(
      customSemanticsActions: refreshing
          ? const {}
          : {
              CustomSemanticsAction(label: widget.refreshActionLabel): () =>
                  unawaited(show()),
            },
      child: AnimatedBuilder(
        animation: _display,
        child: list,
        builder: (context, child) {
          const diameter = 40.0;
          final distance = _display.value;
          final progress = (distance / widget.triggerDistance).clamp(0.0, 1.0);
          final overpull = math.max(0.0, distance - widget.triggerDistance);
          final edgeOffset =
              -diameter +
              (widget.displacement + diameter / 2) * progress +
              overpull / 2;
          final atTop = _direction == AxisDirection.down;
          return Stack(
            alignment: atTop ? Alignment.topCenter : Alignment.bottomCenter,
            children: [
              child!,
              if (distance > 0)
                Positioned(
                  top: atTop ? edgeOffset : null,
                  bottom: atTop ? null : edgeOffset,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: progress,
                      child: Semantics(
                        label: refreshing ? widget.semanticsLabel : null,
                        liveRegion: refreshing,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: background,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF000000)
                                    .withValues(alpha: .16),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: SizedBox.square(
                            dimension: diameter,
                            child: Center(
                              child: _spinner
                                  ? const OneUiCircularProgressIndicator(
                                      size: 22,
                                    )
                                  : ExcludeSemantics(
                                      child: Transform.rotate(
                                        angle: progress * math.pi,
                                        child: OneUiIcon(
                                          OneUiIcons.refresh,
                                          size: 22,
                                          color: colors.primary,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
