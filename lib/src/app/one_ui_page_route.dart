import 'dart:math' as math;

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart' show PredictiveBackEvent;
import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import 'route_motion.dart';

/// A full-page One UI route with a directional slide or a search transition.
///
/// A regular page slides across the navigator, moving the page behind it
/// by 120 logical pixels, capped by the local viewport. Only the exposed
/// part of that page is painted and dimmed.
/// On Android the same slide follows a system predictive back gesture.
///
/// Push a route with [Navigator.push] from within the current page. The
/// generic type is the value the destination can pass to [Navigator.pop].
/// Use [OneUiPageRoute.search] for the centered search transition.
///
/// ```dart
/// Future<void> openDetails(BuildContext context) {
///   return Navigator.of(context).push<void>(
///     OneUiPageRoute<void>(
///       builder: (_) => const OneUiScaffold(
///         body: Center(child: Text('Details')),
///       ),
///     ),
///   );
/// }
/// ```
class OneUiPageRoute<T> extends PageRoute<T> with RouteMotion<T> {
  /// Creates a page route with optional fullscreen dialog presentation.
  OneUiPageRoute({
    required this.builder,
    this.maintainState = true,
    super.fullscreenDialog,
    this.title,
    this.barrierDismissible = false,
    super.settings,
  }) : isSearch = false;

  /// Cross-fades to a search page without sliding the previous page away.
  ///
  /// A compact `OneUiSearchBar` widens from the center as this route opens.
  OneUiPageRoute.search({
    required this.builder,
    this.maintainState = true,
    this.title,
    this.barrierDismissible = false,
    super.settings,
  }) : isSearch = true;

  /// Whether this page uses the centered My Files search transition.
  final bool isSearch;

  /// Builds the page content.
  final WidgetBuilder builder;

  /// Optional title associated with this route.
  final String? title;

  /// Whether the page remains in memory when another route obscures it.
  @override
  final bool maintainState;

  /// Whether tapping the modal barrier can dismiss the page.
  @override
  final bool barrierDismissible;

  // framework-res samsung_activity_open_exit and close_enter use a fixed
  // displacement for the page behind, even when the front spans 100%.
  static const _previousTravel = 120.0;
  static const _pushDuration = Duration(milliseconds: 450);
  static const _popDuration = Duration(milliseconds: 400);
  static const _enter = Cubic(.22, .5, 0, 1);
  static const _exit = OneUiMotion.standard;
  static const _dimIn = Interval(0, 150 / 450);
  static const _dimOut = Interval(1 - 150 / 400, 1);
  // My Files reveals its search field while the two ends are still moving.
  static const _searchIn = Interval(0, 90 / 250);
  static const _searchOut = Interval(1 - 60 / 150, 1);
  // Fullscreen dialogs retain their vertical activity animation.
  static const _dialogEnterAlpha = Interval(50 / 450, 133 / 450);
  static const _dialogExitAlpha = Interval(35 / 450, 118 / 450);
  CurvedAnimation? _foreground;
  CurvedAnimation? _background;
  CurvedAnimation? _dimming;
  CurvedAnimation? _dialogAlpha;
  _PageBackGesture? _backGesture;

  @override
  void install() {
    super.install();
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        !isSearch &&
        !fullscreenDialog &&
        opaque) {
      _backGesture = _PageBackGesture(this, controller!);
      WidgetsBinding.instance.addObserver(_backGesture!);
    }
  }

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => title;

  @override
  Duration get transitionDuration =>
      routeDuration(isSearch ? OneUiMotion.normal : _pushDuration);

  @override
  Duration get reverseTransitionDuration => routeDuration(
    isSearch
        ? OneUiMotion.fast
        : fullscreenDialog
        ? _pushDuration
        : _popDuration,
  );

  @override
  void dispose() {
    _backGesture?.dispose();
    _foreground?.dispose();
    _background?.dispose();
    _dimming?.dispose();
    _dialogAlpha?.dispose();
    super.dispose();
  }

  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) =>
      nextRoute is OneUiPageRoute &&
      nextRoute.opaque &&
      !nextRoute.fullscreenDialog &&
      !nextRoute.isSearch;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => builder(context);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (OneUiMotion.reduceMotionOf(context)) {
      // A pop that is already in progress must not paint the departing page
      // back at its starting position while Navigator removes its overlay.
      return Offstage(
        offstage: animation.status == AnimationStatus.reverse,
        child: child,
      );
    }
    final incoming = _foreground ??= CurvedAnimation(
      parent: animation,
      curve: isSearch
          ? _searchIn
          : fullscreenDialog
          ? OneUiMotion.activityTransition
          : _enter,
      reverseCurve: isSearch
          ? _searchOut
          : fullscreenDialog
          ? OneUiMotion.activityTransition.flipped
          : _exit.flipped,
    );
    final outgoing = _background ??= CurvedAnimation(
      parent: secondaryAnimation,
      curve: _enter,
      reverseCurve: _exit.flipped,
    );
    final dimming = _dimming ??= CurvedAnimation(
      parent: secondaryAnimation,
      curve: _dimIn,
      reverseCurve: _dimOut,
    );
    // System gesture progress already follows the finger. Applying the push
    // curve again here would make the visible edge lag and then jump.
    final interactive = popGestureInProgress;
    final foreground = interactive ? animation.value : incoming.value;
    final background = interactive ? secondaryAnimation.value : outgoing.value;
    final theme = OneUiTheme.of(context);
    final scrim = theme.colorScheme.scrim;
    // activity_dim_anim_target_alpha is independent of dialog dim amounts.
    // Preserve the proportional dimming for a custom scrim.
    final stock = theme.isDark ? OneUiColors.darkScrim : OneUiColors.lightScrim;
    final target = scrim == stock
        ? .18
        : scrim.a * (theme.isDark ? 1 / 3 : .45);
    final dim = target * dimming.value;
    final sign = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
    final density = MediaQuery.devicePixelRatioOf(context);
    double snap(double value) => (value * density).round() / density;

    // ModalRoute already ticks buildTransitions. Resolve the local viewport
    // once, including inside a nested navigator. Both sides round the same
    // moving edge to a physical pixel so no strip of the root shows through.
    final page = LayoutBuilder(
      builder: (_, constraints) {
        final size = constraints.biggest;
        final dx = isSearch || fullscreenDialog
            ? 0.0
            : sign * snap(size.width * (1 - foreground));
        final dy = fullscreenDialog
            ? snap(size.height * (1 - incoming.value))
            : 0.0;
        final visible = snap(size.width * (1 - background));
        // Android extends the outgoing surface at its trailing edge. A
        // narrow nested navigator has no such backing pixels, so limit its
        // translation to the area already covered by the incoming page.
        final travel = math.min(_previousTravel, size.width);
        final travelPixels = (travel * background * density).round();
        final coveredPixels =
            (size.width * density).floor() - (visible * density).round();
        final parallax =
            -sign * travelPixels.clamp(0, math.max(0, coveredPixels)) / density;
        return ClipRect(
          clipper: background > 0 ? _ExposedPage(visible, sign < 0) : null,
          child: Transform.translate(
            offset: Offset(dx + parallax, dy),
            child: Stack(
              fit: StackFit.passthrough,
              children: [
                child,
                if (dim > 0)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ColoredBox(color: scrim.withValues(alpha: dim)),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (isSearch) return FadeTransition(opacity: incoming, child: page);
    if (fullscreenDialog) {
      final opacity = _dialogAlpha ??= CurvedAnimation(
        parent: animation,
        curve: _dialogEnterAlpha,
        reverseCurve: _dialogExitAlpha.flipped,
      );
      return FadeTransition(opacity: opacity, child: page);
    }
    return page;
  }
}

class _ExposedPage extends CustomClipper<Rect> {
  const _ExposedPage(this.width, this.rtl);

  final double width;
  final bool rtl;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(rtl ? size.width - width : 0, 0, width, size.height);

  @override
  bool shouldReclip(_ExposedPage oldClipper) =>
      oldClipper.width != width || oldClipper.rtl != rtl;
}

// The default Material transitions listen for Android back events themselves.
// A custom PageRoute needs an observer too. No app-side edge recognizer is
// installed, so scrolling and the system's swipe exclusions still work.
class _PageBackGesture with WidgetsBindingObserver {
  _PageBackGesture(this.route, this.controller);

  final OneUiPageRoute<dynamic> route;
  final AnimationController controller;
  NavigatorState? _owner;

  // isCurrent is local to a navigator. A root popup can cover an entire
  // nested stack, and an IndexedStack can keep hidden tabs ticking.
  bool _isExposed(NavigatorState navigator) {
    final context = navigator.context;
    if (!TickerMode.getValuesNotifier(context).value.enabled ||
        !Visibility.of(context) ||
        ModalRoute.isCurrentOf(context) == false) {
      return false;
    }
    var exposed = true;
    context.visitAncestorElements((element) {
      if (element.widget case Offstage(offstage: true)) exposed = false;
      if (element case StatefulElement(state: NavigatorState parent)) {
        exposed =
            !parent.userGestureInProgress &&
            ModalRoute.isCurrentOf(parent.context) != false;
      }
      return exposed;
    });
    return exposed;
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent event) {
    if (event.isButtonEvent ||
        !route.isCurrent ||
        !route.popGestureEnabled ||
        route.popGestureInProgress ||
        controller.duration == Duration.zero ||
        !route.secondaryAnimation!.isDismissed) {
      return false;
    }
    final navigator = route.navigator!;
    if (!_isExposed(navigator)) return false;
    _owner = navigator;
    route.handleStartBackGesture(progress: 1 - event.progress);
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent event) {
    if (_owner != null) {
      route.handleUpdateBackGestureProgress(progress: 1 - event.progress);
    }
  }

  @override
  void handleCancelBackGesture() => _finish(commit: false);

  @override
  void handleCommitBackGesture() => _finish(commit: true);

  Future<void> _finish({required bool commit}) async {
    final navigator = _owner;
    if (navigator == null) return;
    // Recheck PopScope on release. Another route may also have appeared
    // between the first back event and this one.
    if (commit && route.isCurrent && _isExposed(navigator)) {
      await navigator.maybePop();
    }
    if (_owner == null) return;
    // The stock commit restarts the pop from 1. Continue from the position
    // already on screen and keep both pages on the same curve until settled.
    if (controller.isAnimating &&
        controller.status == AnimationStatus.reverse) {
      controller
          .animateBack(0, curve: OneUiPageRoute._exit)
          .whenCompleteOrCancel(_stop);
    } else if (route.isActive && !controller.isCompleted) {
      controller
          .animateTo(1, curve: OneUiPageRoute._enter)
          .whenCompleteOrCancel(_stop);
    } else {
      _stop();
    }
  }

  void _stop() {
    final navigator = _owner;
    _owner = null;
    if (navigator != null && navigator.mounted) navigator.didStopUserGesture();
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final navigator = _owner;
    _owner = null;
    if (navigator != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (navigator.mounted) navigator.didStopUserGesture();
      });
    }
  }
}
