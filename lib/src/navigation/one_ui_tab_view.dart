import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/one_ui_motion.dart';

// Galaxy Clock's pager settles like a critically damped spring with a
// natural frequency of 20 rad/s in both directions, including short drags
// that return to the same page. Let PageView choose the destination and
// preserve the platform's edge behavior and release velocity.
class _TabSettlePhysics extends ScrollPhysics {
  const _TabSettlePhysics({super.parent});

  @override
  _TabSettlePhysics applyTo(ScrollPhysics? ancestor) =>
      _TabSettlePhysics(parent: buildParent(ancestor));

  // Keep an empty page and one with competing tap targets equally steady
  // under a resting finger. The S25 pager consumes the first 8 dp of a drag.
  @override
  double get dragStartDistanceMotionThreshold => 8;

  // Below 400 dp/s the page under the center wins. At greater speeds a
  // short flick can advance even before the midpoint.
  @override
  double get minFlingVelocity => 400;

  @override
  SpringDescription get spring =>
      const SpringDescription(mass: 1, stiffness: 400, damping: 40);
}

/// A horizontally swipeable page view with controlled tab selection.
///
/// Pass the same [selectedIndex] to this view and to a tab bar, and update
/// that index from the [onSelected] callbacks of both widgets.
class OneUiTabView extends StatefulWidget {
  /// Creates a swipeable pager controlled by [selectedIndex]. Pair it with a
  /// tab bar and update both from [onSelected].
  const OneUiTabView({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.children,
    this.controller,
    this.physics,
    this.transitionDuration = OneUiMotion.normal,
    this.onPageChanged,
  }) : assert(children.length > 0),
       assert(selectedIndex >= 0 && selectedIndex < children.length);

  /// Zero-based index of the active page. Set it to change pages
  /// programmatically.
  final int selectedIndex;

  /// A completed swipe or keyboard selection. Update [selectedIndex] here.
  final ValueChanged<int> onSelected;

  /// The page crossing the center, including during a drag or animation.
  ///
  /// Use this to update a page indicator. A drag can reverse or cancel
  /// without committing the previewed selection through [onSelected].
  final ValueChanged<int>? onPageChanged;

  /// Time for external changes to [selectedIndex]. Use [Duration.zero] for
  /// instant selection from a dot. A swipe still follows the user's finger.
  final Duration transitionDuration;

  /// Nonempty list of pages in tab order.
  final List<Widget> children;

  /// Optional replacement for the default One UI page settling physics.
  final ScrollPhysics? physics;

  /// An optional caller-owned controller that can also drive a tab indicator.
  final PageController? controller;

  @override
  State<OneUiTabView> createState() => _OneUiTabViewState();
}

class _OneUiTabViewState extends State<OneUiTabView> {
  late PageController _controller;
  late int _visiblePage;
  late int _lastReportedPage;
  Object? _programmaticMove;
  double? _animationViewport;
  bool _userDragging = false;
  // A selection can arrive after a finger has gone down, including during
  // a pinch in a child. Don't move the page out from under either finger.
  final _heldPointers = <int>{};

  PageController _newController() =>
      PageController(initialPage: widget.selectedIndex, keepPage: false);

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? _newController();
    _visiblePage = _lastReportedPage = widget.selectedIndex;
    if (widget.controller != null) _moveToSelectedPage(jump: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = OneUiMotion.reduceMotionOf(context);
    if (reduceMotion &&
        _programmaticMove != null &&
        _animationViewport != null) {
      _moveToSelectedPage(jump: true);
    }
  }

  @override
  void didUpdateWidget(OneUiTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller == null) _controller.dispose();
      _controller = widget.controller ?? _newController();
      _visiblePage = _lastReportedPage = widget.selectedIndex;
      _moveToSelectedPage(jump: true);
    } else if (widget.selectedIndex != oldWidget.selectedIndex) {
      _lastReportedPage = widget.selectedIndex;
      if (_programmaticMove != null || widget.selectedIndex != _visiblePage) {
        _moveToSelectedPage();
      }
    } else if (widget.transitionDuration != oldWidget.transitionDuration &&
        _programmaticMove != null) {
      _moveToSelectedPage();
    }
  }

  void _moveToSelectedPage({bool jump = false}) {
    final move = Object();
    _programmaticMove = move;
    _animationViewport = null;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _programmaticMove != move || _heldPointers.isNotEmpty) {
        return;
      }
      if (!_controller.hasClients) return;
      final index = widget.selectedIndex;
      final duration = OneUiMotion.resolveDuration(
        context,
        widget.transitionDuration,
      );
      if (jump || duration == Duration.zero) {
        _controller.jumpToPage(index);
      } else {
        _animationViewport = _controller.position.viewportDimension;
        await _controller.animateToPage(
          index,
          duration: duration,
          curve: OneUiMotion.standard,
        );
      }
      if (_programmaticMove == move && _heldPointers.isEmpty) {
        _programmaticMove = null;
        _lastReportedPage = index;
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _releasePointer(PointerEvent event) {
    if (!_heldPointers.remove(event.pointer) || _heldPointers.isNotEmpty) {
      return;
    }
    if (event is PointerCancelEvent && _userDragging) {
      _userDragging = false;
      _moveToSelectedPage();
    } else if (_programmaticMove != null) {
      _moveToSelectedPage();
    }
  }

  void _reportVisiblePage() {
    if (_programmaticMove != null || _visiblePage == _lastReportedPage) return;
    _lastReportedPage = _visiblePage;
    if (_visiblePage != widget.selectedIndex) widget.onSelected(_visiblePage);
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0 ||
        notification.metrics.axis != Axis.horizontal) {
      return false;
    }
    final userDrag =
        notification is ScrollUpdateNotification &&
        notification.dragDetails != null &&
        notification.scrollDelta != 0;
    if (userDrag) {
      _userDragging = true;
      _programmaticMove = null;
    } else if (notification is ScrollEndNotification && _heldPointers.isEmpty) {
      _userDragging = false;
      _reportVisiblePage();
      if (_programmaticMove == null && _visiblePage != widget.selectedIndex) {
        _moveToSelectedPage();
      }
    }
    return false;
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!node.hasPrimaryFocus ||
        event is! KeyDownEvent ||
        widget.physics?.allowUserScrolling == false) {
      return KeyEventResult.ignored;
    }
    final direction = Directionality.of(context) == TextDirection.ltr ? 1 : -1;
    final delta = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => -direction,
      LogicalKeyboardKey.arrowRight => direction,
      _ => 0,
    };
    final next = widget.selectedIndex + delta;
    if (delta == 0 || next < 0 || next >= widget.children.length) {
      return KeyEventResult.ignored;
    }
    widget.onSelected(next);
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Focus(
    onKeyEvent: _onKey,
    child: Listener(
      onPointerDown: (event) => _heldPointers.add(event.pointer),
      onPointerUp: _releasePointer,
      onPointerCancel: _releasePointer,
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: (metrics) {
          if (metrics.depth == 0 &&
              _programmaticMove != null &&
              _animationViewport != null &&
              metrics.metrics.viewportDimension != _animationViewport) {
            // animateToPage's pixel destination belongs to the old viewport.
            _moveToSelectedPage();
          }
          return false;
        },
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: PageView(
            controller: _controller,
            dragStartBehavior: widget.physics == null
                ? DragStartBehavior.down
                : DragStartBehavior.start,
            physics: widget.physics ?? const _TabSettlePhysics(),
            onPageChanged: (index) {
              _visiblePage = index;
              widget.onPageChanged?.call(index);
            },
            children: widget.children,
          ),
        ),
      ),
    ),
  );
}
