import 'dart:math' as math;

import 'package:flutter/gestures.dart'
    show DragStartBehavior, VelocityTracker, kMinFlingVelocity;
import 'package:flutter/widgets.dart';

import '../app/route_motion.dart';
import '../foundation/foundation.dart';

/// Surface and motion profiles for bottom sheets.
enum OneUiBottomSheetStyle {
  /// Edge-attached sheet.
  legacy,

  /// Floating app sheet with a handle and shadow.
  modern,

  /// Galaxy system chooser with a recessed bottom edge and a larger title.
  ///
  /// Pass this to [showOneUiBottomSheet] to also select chooser motion.
  chooser,
}

/// Rounded modal or persistent sheet surface with a system-safe bottom.
class OneUiBottomSheet extends StatelessWidget {
  /// Creates a persistent or modal sheet surface. Place it in a scaffold's
  /// bottom sheet slot or present it with [showOneUiBottomSheet].
  const OneUiBottomSheet({
    super.key,
    required this.child,
    this._showDragHandle,
    this.title,
    this.header,
    this._useBlur,
    this.style = OneUiBottomSheetStyle.legacy,
    this.headerActions = const [],
    this.bottomBar,
  });

  /// Main content between the header and bottom bar.
  final Widget child;
  final bool? _showDragHandle;
  final bool? _useBlur;

  /// Defaults to a visible handle on app sheets and a hidden one on choosers.
  bool get showDragHandle =>
      _showDragHandle ?? style != OneUiBottomSheetStyle.chooser;

  /// Optional heading in the built-in sheet header.
  final String? title;

  /// Custom content for the header area.
  final Widget? header;

  /// The chooser requests blur by default. High contrast disables it.
  bool get useBlur => _useBlur ?? style == OneUiBottomSheetStyle.chooser;

  /// Edge-attached, floating, or system chooser treatment.
  final OneUiBottomSheetStyle style;

  /// Actions grouped at the reading-direction end of the header.
  final List<Widget> headerActions;

  /// Persistent content below [child], such as a row of actions.
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final modern = style == OneUiBottomSheetStyle.modern;
    final chooser = style == OneUiBottomSheetStyle.chooser;
    final blur =
        useBlur && theme.blurEnabled && !MediaQuery.highContrastOf(context);
    const chooserRadius = BorderRadius.all(Radius.circular(26));
    // The chooser title starts 85 physical pixels below the edge at 3x.
    final headingPadding = chooser
        ? EdgeInsets.fromLTRB(24, (showDragHandle ? 4 : 28) + 1 / 3, 24, 35 / 3)
        : const EdgeInsets.fromLTRB(20, 8, 20, 12);
    final Widget? heading =
        header ??
        (title == null
            ? null
            : Semantics(
                header: true,
                child: Text(
                  title!,
                  style: chooser
                      ? theme.textTheme.subheadingEmphasised.copyWith(
                          fontSize: 19,
                          height: 26 / 19,
                        )
                      : theme.textTheme.subtitle,
                ),
              ));
    final content = SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showDragHandle)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Center(
                child: Container(
                  key: const ValueKey('one_ui_sheet_drag_handle'),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.secondary,
                    borderRadius: OneUiRadius.pillBorder,
                  ),
                ),
              ),
            ),
          if (headerActions.isNotEmpty)
            Padding(
              padding: headingPadding,
              child: Row(
                children: [
                  Expanded(child: heading ?? const SizedBox.shrink()),
                  for (final action in headerActions) ...[
                    const SizedBox(width: 8),
                    action,
                  ],
                ],
              ),
            )
          else if (header != null)
            header!
          else if (title != null)
            Padding(padding: headingPadding, child: heading),
          Flexible(
            child: chooser
                ? DefaultTextStyle(
                    style: theme.textTheme.caption.copyWith(
                      color: colors.onSurface,
                      height: 16 / 12,
                    ),
                    textAlign: TextAlign.center,
                    child: child,
                  )
                : child,
          ),
          ?bottomBar,
        ],
      ),
    );
    final tint = !blur
        ? colors.containerBackground
        : chooser && colors.blurTint == OneUiColors.lightBlurTint
        ? const Color(0xCCFFFFFF)
        : colors.blurTint;
    final route = chooser ? ModalRoute.of(context) : null;
    final scrim = route?.barrierColor ?? colors.scrim;
    Widget surface(bool moving) => OneUiBlurSurface(
      borderRadius: chooser
          ? chooserRadius
          : BorderRadius.vertical(
              top: const Radius.circular(28),
              bottom: modern ? const Radius.circular(30) : Radius.zero,
            ),
      shape: chooser
          ? const RoundedRectangleBorder(borderRadius: chooserRadius)
          : null,
      borderSide: chooser ? BorderSide.none : null,
      shadows: modern
          ? const [
              BoxShadow(
                color: Color(0x40000000),
                blurRadius: 63.9,
                offset: Offset(0, 4),
              ),
            ]
          : null,
      sigma: chooser ? 56 : OneUiBlur.sigma,
      enableBlur: blur && !moving,
      color: moving
          ? Color.alphaBlend(tint, Color.alphaBlend(scrim, colors.background))
          : tint,
      child: content,
    );
    if (chooser) {
      return SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(10, 0, 10, 8),
        child: blur && route is _SheetRoute && route.chooser
            ? _ChooserGlass(animation: route.sheetController, builder: surface)
            : surface(false),
      );
    }
    return modern
        ? Padding(padding: const EdgeInsets.all(5), child: surface(false))
        : surface(false);
  }
}

// The backdrop filter would allocate a new render target for each visible
// height during the slide. Rebuild only when the motion status changes.
class _ChooserGlass extends StatusTransitionWidget {
  const _ChooserGlass({required super.animation, required this.builder});

  final Widget Function(bool moving) builder;

  @override
  Widget build(BuildContext context) => builder(!animation.isCompleted);
}

/// Shows a bottom sheet with a dismissible barrier and optional drag gesture.
/// The builder can provide a complete [OneUiBottomSheet] or plain content.
///
/// Pass [OneUiBottomSheetStyle.chooser] as [style] here to use the system
/// chooser's scrim and gestures. A style on the widget alone affects its surface.
///
/// Set [isScrollControlled] when the content needs to use the full available
/// height. Complete the route with [Navigator.pop] using the builder's context
/// to return a value. Dismissing the sheet without a value returns null.
Future<T?> showOneUiBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isDismissible = true,
  String barrierLabel = 'Dismiss',
  bool enableDrag = true,
  bool isScrollControlled = false,
  bool? useBlur,
  OneUiBottomSheetStyle? style,
  List<Widget>? headerActions,
  Widget? bottomBar,
  Color? barrierColor,
  bool useRootNavigator = true,
}) {
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final direction = Directionality.of(context);
  final chooser = style == OneUiBottomSheetStyle.chooser;
  final scrim = OneUiTheme.of(context).colorScheme.scrim;

  OneUiBottomSheet buildSheet(BuildContext context) {
    final content = builder(context);
    if (content is! OneUiBottomSheet) {
      return OneUiBottomSheet(
        useBlur: useBlur,
        style: style ?? OneUiBottomSheetStyle.legacy,
        headerActions: headerActions ?? const [],
        bottomBar: bottomBar,
        child: content,
      );
    }
    if (style == null &&
        useBlur == null &&
        headerActions == null &&
        bottomBar == null) {
      return content;
    }
    // Preserve explicit choices. A route style may change the defaults.
    return OneUiBottomSheet(
      key: content.key,
      showDragHandle: content._showDragHandle,
      title: content.title,
      header: content.header,
      useBlur: useBlur == true ? true : content._useBlur ?? useBlur,
      style: style ?? content.style,
      headerActions: headerActions ?? content.headerActions,
      bottomBar: bottomBar ?? content.bottomBar,
      child: content.child,
    );
  }

  late final _SheetRoute<T> route;
  route = _SheetRoute<T>(
    source: context,
    target: navigator,
    barrierDismissible: isDismissible,
    barrierLabel: barrierLabel,
    chooser: chooser,
    barrierColor:
        barrierColor ??
        (chooser && scrim == OneUiColors.lightScrim
            ? const Color(0x2E000000)
            : scrim),
    transitionDuration: chooser
        ? _SheetController.chooserIn
        : const Duration(milliseconds: 500),
    pageBuilder: (context, _, _) => themes.wrap(
      Directionality(
        textDirection: direction,
        child: Builder(
          builder: (context) {
            final sheet = buildSheet(context);
            return SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return ClipRect(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: 640,
                            maxHeight:
                                constraints.maxHeight *
                                (isScrollControlled ? 1 : 0.65),
                          ),
                          child: SizedBox(
                            width: double.infinity,
                            child: _DraggableSheet(
                              controller: route.sheetController,
                              enabled: enableDrag,
                              child: sheet,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
  return navigator.push(route);
}

// The route, its barrier and a drag all use the same visible fraction. Taking
// over an entrance or a returning drag can therefore start at the painted edge.
class _SheetRoute<T> extends MotionPopupRoute<T> {
  _SheetRoute({
    required this.chooser,
    required super.source,
    required super.target,
    required super.pageBuilder,
    required super.barrierDismissible,
    required super.barrierLabel,
    required super.barrierColor,
    required super.transitionDuration,
  }) : super(
         transitionBuilder: (_, _, _, child) => child,
         // Keep the chooser barrier alive until its independent fade completes.
         exitDuration: chooser
             ? _SheetController.chooserFade
             : const Duration(milliseconds: 200),
       );

  final bool chooser;
  late final sheetController = _SheetController(
    vsync: navigator!,
    duration: transitionDuration,
    reverseDuration: reverseTransitionDuration,
    chooser: chooser,
  );

  @override
  AnimationController createAnimationController() => sheetController;

  @override
  Widget buildModalBarrier() {
    if (!chooser) return super.buildModalBarrier();
    return AnimatedBuilder(
      animation: sheetController,
      builder: (context, _) => ModalBarrier(
        color: offstage
            ? null
            : Color.lerp(null, barrierColor, sheetController.dim),
        dismissible: barrierDismissible,
        semanticsLabel: barrierLabel,
        barrierSemanticsDismissible: semanticsDismissible,
        onDismiss: () => sheetController.dismissByTouch(navigator!),
      ),
    );
  }
}

class _SheetController extends AnimationController {
  _SheetController({
    required super.vsync,
    required super.duration,
    required super.reverseDuration,
    required this.chooser,
  });

  final bool chooser;
  static const chooserIn = Duration(milliseconds: 550);
  static const chooserOut = Duration(milliseconds: 200);
  static const chooserFade = Duration(milliseconds: 250);
  static const _enter = Interval(150 / 550, 1, curve: OneUiMotion.standard);
  static final _back = Interval(
    0,
    chooserOut.inMilliseconds / chooserFade.inMilliseconds,
    curve: Curves.easeIn,
  );
  double _initialDim = 0;

  // The panel and scrim have separate clocks. A drag still controls the
  // visible fraction directly.
  double get dim {
    final elapsed = lastElapsedDuration;
    if (elapsed == null) return value;
    final progress = (elapsed.inMicroseconds / chooserFade.inMicroseconds)
        .clamp(0.0, 1.0);
    final faded = OneUiMotion.sineInOut90.transform(progress);
    if (status == AnimationStatus.forward) {
      return _initialDim + (1 - _initialDim) * faded;
    }
    if (status == AnimationStatus.reverse) return _initialDim * (1 - faded);
    return value;
  }

  Future<void> dismissByTouch(NavigatorState navigator) async {
    await navigator.maybePop();
  }

  void takeOver() {
    _initialDim = value;
    stop(canceled: false);
  }

  @override
  TickerFuture forward({double? from}) {
    if (from != null) value = from;
    _initialDim = value;
    return animateTo(
      upperBound,
      curve: chooser ? _enter : OneUiMotion.bottomSheet,
    );
  }

  @override
  TickerFuture reverse({double? from}) {
    if (from != null) value = from;
    if (chooser) {
      _initialDim = dim;
      final fadeDuration = reverseDuration;
      // During the 150ms delay the panel is already hidden, but the scrim
      // can be partially opaque. Keep ticking until its fade completes.
      if (value == lowerBound &&
          _initialDim > 0 &&
          fadeDuration != null &&
          fadeDuration > Duration.zero) {
        return animateBackWith(_ChooserFadeOnlyExit(fadeDuration));
      }
      return animateBack(lowerBound, duration: reverseDuration, curve: _back);
    }
    return animateBack(lowerBound, curve: Curves.easeIn);
  }
}

class _ChooserFadeOnlyExit extends Simulation {
  _ChooserFadeOnlyExit(this.duration);

  final Duration duration;

  @override
  double x(double time) => 0;

  @override
  double dx(double time) => 0;

  @override
  bool isDone(double time) => time >= duration.inMicroseconds / 1000000;
}

class _DraggableSheet extends StatefulWidget {
  const _DraggableSheet({
    required this.controller,
    required this.enabled,
    required this.child,
  });

  final _SheetController controller;
  final bool enabled;
  final Widget child;

  @override
  State<_DraggableSheet> createState() => _DraggableSheetState();
}

class _DraggableSheetState extends State<_DraggableSheet> {
  bool _held = false;
  bool _moved = false;
  bool _scrollingSheet = false;
  int? _pointer;
  VelocityTracker? _velocity;

  void _hold() {
    if (ModalRoute.isCurrentOf(context) != true) return;
    _held = true;
    _moved = false;
    widget.controller.takeOver();
  }

  void _restore() {
    if (!_held) return;
    _held = false;
    _scrollingSheet = false;
    _returnToTop();
  }

  void _returnToTop() {
    // A newly pushed popup cancels this drag after the sheet loses focus.
    // Restore a covered sheet, but never reverse an actual dismissal.
    if (ModalRoute.of(context)?.isActive != true) return;
    final duration =
        widget.controller.chooser || widget.controller.duration == Duration.zero
        ? Duration.zero
        : OneUiMotion.resolveDuration(context, OneUiMotion.fast);
    widget.controller.animateTo(
      1,
      duration: duration,
      curve: OneUiMotion.decelerate,
    );
  }

  double get _height => context.size?.height ?? 0;

  void _move(double dy) {
    if (!_held || _height <= 0 || ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    final before = widget.controller.value;
    widget.controller.value -= dy / _height;
    _moved = _moved || before != widget.controller.value;
  }

  void _release(double velocity) {
    if (!_held) return;
    if (ModalRoute.isCurrentOf(context) != true) return _restore();
    final controller = widget.controller;
    // A pull at the minimum speed still returns. Quantize the reconstructed
    // velocity so small timing variations don't turn it into a fling.
    final dismiss = controller.chooser
        ? velocity.round() > kMinFlingVelocity
        : velocity.abs() > 700
        ? velocity > 0 && widget.controller.value < 1
        : widget.controller.value < .7;
    if (_moved && dismiss && controller.value < 1) {
      _held = false;
      _scrollingSheet = false;
      // A PopScope or local history entry can consume a dismissal. In that
      // case the sheet is still active and needs to settle back into place.
      controller.dismissByTouch(Navigator.of(context)).then((_) {
        if (mounted && !_held) _returnToTop();
      });
    } else {
      _restore();
    }
  }

  double _scrollOffset(ScrollMetrics metrics, double offset) {
    if (_pointer == null ||
        _height <= 0 ||
        metrics.axis != Axis.vertical ||
        metrics is FixedExtentMetrics ||
        ModalRoute.isCurrentOf(context) != true) {
      return offset;
    }
    final down = metrics.axisDirection == AxisDirection.down;
    final physicalOffset = down ? offset : -offset;
    final untilEdge = down
        ? metrics.pixels - metrics.minScrollExtent
        : metrics.maxScrollExtent - metrics.pixels;
    // Give the list the part it can scroll. A reversal first restores the
    // sheet, then uses any remaining distance to scroll in the other direction.
    double forSheet;
    if (physicalOffset > 0) {
      forSheet = math.max(0, physicalOffset - math.max(0, untilEdge));
    } else if (_scrollingSheet) {
      forSheet = math.max(
        physicalOffset,
        -(1 - widget.controller.value) * _height,
      );
    } else {
      return offset;
    }
    if (forSheet == 0) return offset;
    if (!_scrollingSheet) {
      _hold();
      _scrollingSheet = true;
    }
    _move(forSheet);
    return offset - (down ? forSheet : -forSheet);
  }

  void _trackDown(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _velocity = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
  }

  void _trackMove(PointerMoveEvent event) {
    if (_pointer != event.pointer) return;
    // A synthesized move at pointer up can have a 1ms interval and
    // overestimate release speed. Keep it for geometry only, as Flutter's
    // drag recognizer does.
    if (widget.controller.chooser && event.synthesized) return;
    _velocity?.addPosition(event.timeStamp, event.position);
  }

  void _trackUp(PointerUpEvent event) {
    if (_pointer != event.pointer) return;
    _pointer = null;
    final tracker = _velocity;
    if (!widget.controller.chooser) {
      tracker?.addPosition(event.timeStamp, event.position);
    }
    final velocity = tracker?.getVelocity().pixelsPerSecond.dy ?? 0;
    _velocity = null;
    // The standard drag recognizer may report zero when a short fling
    // moves less than touch slop inside its last velocity sample window.
    if (_scrollingSheet || (widget.controller.chooser && _held)) {
      _release(velocity);
    }
  }

  void _trackCancel(PointerCancelEvent event) {
    if (_pointer != event.pointer) return;
    _pointer = null;
    _velocity = null;
    _restore();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final scroll = ScrollConfiguration.of(context);
    final child = widget.enabled
        ? GestureDetector(
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: controller.chooser
                ? DragStartBehavior.down
                : DragStartBehavior.start,
            onVerticalDragDown: (_) {
              if (controller.isAnimating) _hold();
            },
            onVerticalDragStart: (_) => _hold(),
            onVerticalDragUpdate: (details) => _move(details.delta.dy),
            onVerticalDragCancel: _restore,
            onVerticalDragEnd: (details) =>
                _release(details.primaryVelocity ?? 0),
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: _trackDown,
              onPointerMove: _trackMove,
              onPointerUp: _trackUp,
              onPointerCancel: _trackCancel,
              child: ScrollConfiguration(
                behavior: scroll.copyWith(
                  physics: _SheetScrollPhysics(
                    parent: scroll.getScrollPhysics(context),
                    offsetForContent: _scrollOffset,
                  ),
                ),
                child: widget.child,
              ),
            ),
          )
        : widget.child;
    return SlideTransition(
      position: controller.drive(
        Tween(begin: const Offset(0, 1), end: Offset.zero),
      ),
      child: child,
    );
  }
}

class _SheetScrollPhysics extends ScrollPhysics {
  const _SheetScrollPhysics({super.parent, required this.offsetForContent});

  final double Function(ScrollMetrics, double) offsetForContent;

  @override
  _SheetScrollPhysics applyTo(ScrollPhysics? ancestor) => _SheetScrollPhysics(
    parent: buildParent(ancestor),
    offsetForContent: offsetForContent,
  );

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) =>
      super.applyPhysicsToUserOffset(
        position,
        offsetForContent(position, offset),
      );
}
