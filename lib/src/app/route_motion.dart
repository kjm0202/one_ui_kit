import 'package:flutter/widgets.dart';

import '../foundation/one_ui_motion.dart';

/// Keeps an installed route and its controller on the same motion preference.
/// Route durations alone only affect newly created controllers.
mixin RouteMotion<T> on ModalRoute<T> {
  /// Resolves a nominal transition duration against the navigator's current
  /// motion preference. Returns zero when the navigator requests reduced motion.
  @protected
  Duration routeDuration(Duration duration) {
    final context = navigator?.context;
    return context != null && OneUiMotion.reduceMotionOf(context)
        ? Duration.zero
        : duration;
  }

  @override
  void changedExternalState() {
    super.changedExternalState();
    final animationController = controller;
    if (animationController == null) return;
    final duration = transitionDuration;
    final reverseDuration = reverseTransitionDuration;
    if (animationController.duration == duration &&
        animationController.reverseDuration == reverseDuration) {
      return;
    }
    animationController.duration = duration;
    animationController.reverseDuration = reverseDuration;
    if (animationController.isAnimating &&
        (duration == Duration.zero || reverseDuration == Duration.zero)) {
      // Completing a reverse transition may remove its route. Wait until
      // Navigator has finished notifying its routes of the dependency change.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (navigator == null || !animationController.isAnimating) return;
        final reversing = animationController.status == AnimationStatus.reverse;
        final activeDuration = reversing
            ? animationController.reverseDuration
            : animationController.duration;
        if (activeDuration != Duration.zero) return;
        animationController.stop(canceled: false);
        animationController.value = reversing
            ? animationController.lowerBound
            : animationController.upperBound;
      });
    }
  }
}

/// A popup may be opened from a local MediaQuery below the navigator.
/// Respect a local opt-out and still respond to later system changes.
class MotionPopupRoute<T> extends RawDialogRoute<T> with RouteMotion<T> {
  MotionPopupRoute({
    required BuildContext source,
    required NavigatorState target,
    required super.pageBuilder,
    required super.barrierDismissible,
    required super.barrierLabel,
    required super.barrierColor,
    required super.transitionDuration,
    super.transitionBuilder,
    this.exitDuration,
    this.skipExitFor,
  }) : backdropPage = _backdropPage(source, target),
       _localReduction =
           OneUiMotion.reduceMotionOf(source) &&
           !OneUiMotion.reduceMotionOf(target.context);

  // Resolve before push, while the launching page is still current. Avoid
  // retaining a button context or sampling a nested navigator in isolation.
  static PageRoute<dynamic>? _backdropPage(
    BuildContext source,
    NavigatorState target,
  ) {
    final route = ModalRoute.of(source);
    return route is PageRoute &&
            route.navigator == target &&
            route.isCurrent &&
            route.opaque &&
            route.allowSnapshotting &&
            route.animation?.isCompleted == true
        ? route
        : null;
  }

  final PageRoute<dynamic>? backdropPage;
  final bool _localReduction;
  final Duration? exitDuration;
  final bool Function(T result)? skipExitFor;

  @override
  bool didPop(T? result) {
    // A selection that opens another modal can hand off in one frame.
    // Keep the normal pop lifecycle and the original barrier/back animation.
    if (result == null ||
        willHandlePopInternally ||
        skipExitFor?.call(result) != true) {
      return super.didPop(result);
    }
    final animationController = controller!;
    final previous = animationController.reverseDuration;
    animationController.reverseDuration = Duration.zero;
    try {
      return super.didPop(result);
    } finally {
      animationController.reverseDuration = previous;
    }
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final page = super.buildPage(context, animation, secondaryAnimation);
    if (!_localReduction) return page;
    // Carry the caller's opt-out into controls and nested popups. Insets and
    // other environment values still come from the live navigator viewport.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: true),
      child: page,
    );
  }

  @override
  Duration get transitionDuration =>
      _localReduction ? Duration.zero : routeDuration(super.transitionDuration);

  @override
  Duration get reverseTransitionDuration => _localReduction
      ? Duration.zero
      : routeDuration(exitDuration ?? super.transitionDuration);
}
