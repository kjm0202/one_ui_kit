import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/icons.dart';
import 'one_ui_navigation_bar.dart';

/// Hosts a modal navigation drawer on the reading-direction start edge.
class OneUiDrawer extends StatefulWidget {
  /// Creates a drawer host around page content. Use [OneUiDrawer.of] from a
  /// descendant of the host, or a global key typed as [OneUiDrawerState], to
  /// open it.
  const OneUiDrawer({
    super.key,
    required this.child,
    required this.drawer,
    this.width = 310,
    this.edgeDragWidth = 24,
    this.enableOpenDragGesture = true,
    this.onChanged,
    this.semanticLabel = 'Navigation menu',
    this.barrierLabel = 'Close navigation menu',
    this.scrimColor = const Color(0x00000000),
    this.backgroundColor,
  }) : assert(width > 0 && width < double.infinity),
       assert(edgeDragWidth >= 0 && edgeDragWidth < double.infinity);

  /// Page content behind the drawer.
  final Widget child;

  /// Panel contents, often a [OneUiNavigationDrawer].
  final Widget drawer;

  /// Requested drawer width in logical pixels, constrained by the viewport.
  final double width;

  /// Width of the start-edge opening gesture region in logical pixels.
  final double edgeDragWidth;

  /// Allows a swipe inward from the reading-direction start edge to open the
  /// drawer.
  final bool enableOpenDragGesture;

  /// Reports whether the drawer is open when its target state changes.
  final ValueChanged<bool>? onChanged;

  /// Accessible name for the navigation panel.
  final String semanticLabel;

  /// Accessible name of the dismissal action over the page behind the drawer.
  final String barrierLabel;

  /// Optional tint over the content behind the panel.
  final Color scrimColor;

  /// Overrides the theme-adjusted drawer surface.
  final Color? backgroundColor;

  /// Returns the drawer host in the given widget's ancestors.
  static OneUiDrawerState of(BuildContext context) {
    final state = maybeOf(context);
    assert(state != null, 'OneUiDrawer.of requires a descendant context.');
    return state!;
  }

  /// Returns the drawer host in the given widget's ancestors, if present.
  static OneUiDrawerState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<OneUiDrawerState>();

  @override
  OneUiDrawerState createState() => OneUiDrawerState();
}

/// Controls the nearest [OneUiDrawer].
class OneUiDrawerState extends State<OneUiDrawer>
    with SingleTickerProviderStateMixin {
  /// Creates the state used by [OneUiDrawer.createState].
  ///
  /// Use [OneUiDrawer.maybeOf] from a descendant to control a mounted drawer.
  OneUiDrawerState();

  static const _settleCurve = Cubic(.27, 1, .57, 1);
  late final AnimationController _controller = AnimationController(vsync: this)
    ..addStatusListener(_onAnimationStatus);
  final _scope = FocusScopeNode(debugLabel: 'One UI navigation drawer');
  LocalHistoryEntry? _historyEntry;
  FocusNode? _previousFocus;
  bool _isOpen = false;
  bool _dragging = false;
  bool _paused = false;
  bool _routeWasCurrent = false;
  final _pointers = <int>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isCurrent = ModalRoute.isCurrentOf(context) ?? false;
    if (isCurrent && !_routeWasCurrent && _historyEntry != null) {
      final route = ModalRoute.of(context);
      if (route != null) _notifyBackHandling(route);
    }
    _routeWasCurrent = isCurrent;
    if (OneUiMotion.reduceMotionOf(context) && _controller.isAnimating) {
      _controller.value = _isOpen ? 1 : 0;
    }
  }

  /// Whether the drawer is open or animating open.
  bool get isOpen => _isOpen;

  /// Opens the drawer.
  void open() => _settle(true);

  /// Closes the drawer.
  void close() {
    if (_historyEntry case final entry?) {
      entry.remove();
    } else {
      _settle(false);
    }
  }

  void _settle(bool open) {
    _dragging = false;
    _paused = false;
    final changed = _isOpen != open;
    if (!changed && _controller.isAnimating) return;
    if (changed) setState(() => _isOpen = open);
    if (open && changed) {
      _previousFocus ??= FocusManager.instance.primaryFocus;
      final route = ModalRoute.of(context);
      if (route != null) {
        _historyEntry = LocalHistoryEntry(
          impliesAppBarDismissal: false,
          onRemove: () {
            final shouldClose = _historyEntry != null;
            _historyEntry = null;
            if (mounted && shouldClose) _settle(false);
            _notifyBackHandling(route);
          },
        );
        route.addLocalHistoryEntry(_historyEntry!);
        _notifyBackHandling(route);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isOpen) _scope.requestFocus();
      });
    }
    final target = open ? 1.0 : 0.0;
    final remaining = (target - _controller.value).abs();
    final duration = OneUiMotion.resolveDuration(
      context,
      Duration(
        milliseconds: math.max(
          100,
          (OneUiMotion.slow.inMilliseconds * remaining).round(),
        ),
      ),
    );
    if (duration == Duration.zero || _controller.value == target) {
      _controller.value = target;
      if (!open) _restoreFocus();
    } else if (open) {
      _controller.animateTo(target, duration: duration, curve: _settleCurve);
    } else {
      _controller.animateBack(target, duration: duration, curve: _settleCurve);
    }
    if (changed) widget.onChanged?.call(open);
  }

  static void _notifyBackHandling(ModalRoute<dynamic> route) {
    // Local history consumes Navigator.pop, but adding or removing an entry
    // alone does not update Android's framework-handles-back registration.
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) {
      final subtree = route.subtreeContext;
      if (!route.isCurrent || subtree == null || !subtree.mounted) return;
      NavigationNotification(
        canHandlePop:
            route.willHandlePopInternally ||
            route.popDisposition == RoutePopDisposition.doNotPop ||
            (route.navigator?.canPop() ?? false),
      ).dispatch(subtree);
    });
    binding.ensureVisualUpdate();
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && !_isOpen && !_dragging) {
      _restoreFocus();
    }
  }

  void _restoreFocus() {
    final focus = _previousFocus;
    _previousFocus = null;
    if (focus == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          !_isOpen &&
          _controller.isDismissed &&
          focus.context != null) {
        focus.requestFocus();
      }
    });
  }

  void _dragStart(DragStartDetails details) {
    _dragging = true;
    _previousFocus ??= FocusManager.instance.primaryFocus;
    _controller.stop();
  }

  void _dragUpdate(DragUpdateDetails details, double width, double direction) {
    if (!_dragging || width == 0) return;
    _controller.value =
        (_controller.value + details.delta.dx / width * direction).clamp(
          0.0,
          1.0,
        );
  }

  void _dragEnd(DragEndDetails details, double direction) {
    if (!_dragging) return;
    final velocity = (details.primaryVelocity ?? 0) * direction;
    final opens = velocity.abs() >= 400
        ? velocity > 0
        : _controller.value >= .5;
    if (opens) {
      open();
    } else {
      close();
    }
  }

  void _dragCancel() {
    if (_dragging) _settle(_isOpen);
  }

  void _onPointerDown(PointerDownEvent event) {
    _pointers.add(event.pointer);
    if (_pointers.length == 1 && _controller.isAnimating) {
      _paused = true;
      _controller.stop(canceled: false);
    }
  }

  void _onPointerEnd(PointerEvent event) {
    if (!_pointers.remove(event.pointer) || _pointers.isNotEmpty) return;
    if (event is PointerCancelEvent && _dragging) {
      _dragCancel();
    } else if (_paused && !_dragging) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // A tap on the modal barrier may already have requested a close.
        if (mounted && _paused && _pointers.isEmpty) _settle(_isOpen);
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    }
  }

  Widget _dragRegion(
    double width,
    double direction, {
    HitTestBehavior? behavior,
    Widget? child,
  }) => RawGestureDetector(
    excludeFromSemantics: true,
    behavior: behavior,
    gestures: {
      HorizontalDragGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<HorizontalDragGestureRecognizer>(
            HorizontalDragGestureRecognizer.new,
            (gesture) {
              gesture
                ..gestureSettings = const DeviceGestureSettings(touchSlop: 11)
                ..onlyAcceptDragOnThreshold = true
                ..onStart = _dragStart
                ..onCancel = _dragCancel;
              gesture.onUpdate = (details) =>
                  _dragUpdate(details, width, direction);
              gesture.onEnd = (details) => _dragEnd(details, direction);
            },
          ),
    },
    child: child,
  );

  @override
  void dispose() {
    final historyEntry = _historyEntry;
    _historyEntry = null;
    historyEntry?.remove();
    _controller.dispose();
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final oneUi = OneUiTheme.of(context);
    final direction = Directionality.of(context) == TextDirection.ltr
        ? 1.0
        : -1.0;
    final drawer = LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth;
        final margin = math.min(48.0, available * .15);
        final width = math.min(widget.width, available - margin);
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final position = _controller.value;
            final visible = position > 0 || _isOpen;
            return Stack(
              fit: StackFit.passthrough,
              children: [
                ExcludeFocus(
                  excluding: visible,
                  child: ExcludeSemantics(
                    excluding: visible,
                    child: widget.child,
                  ),
                ),
                if (widget.enableOpenDragGesture && widget.edgeDragWidth > 0)
                  PositionedDirectional(
                    start: 0,
                    top: 0,
                    bottom: 0,
                    width: math.min(available, widget.edgeDragWidth),
                    child: IgnorePointer(
                      ignoring: visible,
                      child: _dragRegion(
                        width,
                        direction,
                        behavior: HitTestBehavior.translucent,
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: Visibility(
                    visible: visible,
                    maintainState: true,
                    child: _dragRegion(
                      width,
                      direction,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ModalBarrier(
                            color: widget.scrimColor.withValues(
                              alpha: widget.scrimColor.a * position,
                            ),
                            onDismiss: close,
                            semanticsLabel: widget.barrierLabel,
                            barrierSemanticsDismissible: true,
                          ),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: FractionalTranslation(
                              translation: Offset(
                                (position - 1) * direction,
                                0,
                              ),
                              child: SizedBox(
                                width: width,
                                height: double.infinity,
                                child: SafeArea(
                                  right: direction < 0,
                                  left: direction > 0,
                                  minimum: const EdgeInsets.only(bottom: 8),
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: FocusScope(
                                      node: _scope,
                                      canRequestFocus: visible,
                                      onKeyEvent: (_, event) {
                                        if (event is! KeyDownEvent ||
                                            event.logicalKey !=
                                                LogicalKeyboardKey.escape) {
                                          return KeyEventResult.ignored;
                                        }
                                        close();
                                        return KeyEventResult.handled;
                                      },
                                      child: Semantics(
                                        scopesRoute: true,
                                        explicitChildNodes: true,
                                        namesRoute: true,
                                        label: widget.semanticLabel,
                                        child: OneUiBlurSurface(
                                          borderRadius:
                                              const BorderRadiusDirectional.only(
                                                topEnd: Radius.circular(28),
                                                bottomEnd: Radius.circular(28),
                                              ),
                                          borderSide: BorderSide.none,
                                          color:
                                              widget.backgroundColor ??
                                              (oneUi.isDark
                                                      ? oneUi
                                                            .colorScheme
                                                            .containerBackground
                                                      : const Color(0xFFF5F5F5))
                                                  .withValues(alpha: .94),
                                          child: widget.drawer,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      onPointerUp: _onPointerEnd,
      onPointerCancel: _onPointerEnd,
      child: drawer,
    );
  }
}

/// A scrollable list of destinations for a [OneUiDrawer].
class OneUiNavigationDrawer extends StatelessWidget {
  /// Creates the destination list for [OneUiDrawer]. Rebuild with the index
  /// reported by [onDestinationSelected] to mark a different destination.
  const OneUiNavigationDrawer({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.header,
    this.footer,
    this.closeOnSelection = true,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
  }) : assert(destinations.length > 0),
       assert(selectedIndex >= 0 && selectedIndex < destinations.length);

  /// Nonempty list of destinations in display order.
  final List<OneUiNavigationDestination> destinations;

  /// Zero-based index of the current destination.
  final int selectedIndex;

  /// Reports the index of an activated destination.
  final ValueChanged<int> onDestinationSelected;

  /// Optional content above the scrollable destination list.
  final Widget? header;

  /// Optional content after the destination list.
  final Widget? footer;

  /// Closes the nearest surrounding drawer after choosing a destination.
  final bool closeOnSelection;

  /// Insets around the drawer's navigation content.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    return ListView(
      primary: false,
      padding: padding,
      children: [
        if (header != null) ...[header!, const SizedBox(height: 12)],
        for (var index = 0; index < destinations.length; index++)
          _destination(context, theme, index),
        if (footer != null) ...[
          const SizedBox(height: 12),
          ColoredBox(color: colors.divider, child: const SizedBox(height: 1)),
          const SizedBox(height: 12),
          footer!,
        ],
      ],
    );
  }

  Widget _destination(BuildContext context, OneUiThemeData theme, int index) {
    final destination = destinations[index];
    final selected = selectedIndex == index;
    final colors = theme.colorScheme;
    final color = selected ? colors.primary : colors.onSurface;
    final selectedIcon = destination.selectedIcon;
    final icon =
        (selected ? destination.selectedIconWidget : null) ??
        (selected && selectedIcon != null
            ? OneUiIcon(selectedIcon)
            : destination.iconWidget ?? OneUiIcon(destination.icon!));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: OneUiTappable(
        semanticsLabel: destination.semanticsLabel ?? destination.label,
        semanticsSelected: selected,
        borderRadius: OneUiRadius.pillBorder,
        pressScale: 1,
        onTap: () {
          if (closeOnSelection) OneUiDrawer.maybeOf(context)?.close();
          onDestinationSelected(index);
        },
        child: Center(
          heightFactor: 1.2,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: selected ? colors.primary.withValues(alpha: .12) : null,
              borderRadius: OneUiRadius.pillBorder,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  children: [
                    OneUiIconTheme.merge(
                      data: OneUiIconThemeData(color: color, size: 20),
                      child: IconTheme.merge(
                        data: IconThemeData(color: color, size: 20),
                        child: icon,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ExcludeSemantics(
                        child: Text(
                          destination.label,
                          style: theme.textTheme.subheading.copyWith(
                            fontSize: 17,
                            color: color,
                          ),
                        ),
                      ),
                    ),
                    ?destination.badge,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
