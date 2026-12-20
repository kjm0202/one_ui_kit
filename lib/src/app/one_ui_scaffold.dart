import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';

/// Geometry for overlays that should stay above the scaffold's bottom chrome.
class OneUiScaffoldGeometry extends InheritedWidget {
  /// Installs a listenable reporting bottom obstruction in logical pixels.
  const OneUiScaffoldGeometry({
    super.key,
    required this.bottomInset,
    this.viewPadding,
    required super.child,
  });

  /// Distance from the scaffold bottom to the highest bottom bar, sheet or toolbar.
  ///
  /// Includes enabled safe-area and keyboard insets. Updates after layout;
  /// use a ValueListenableBuilder for overlays that follow changes.
  final ValueListenable<double> bottomInset;

  /// Persistent system insets before the scaffold applies its safe area.
  final EdgeInsets? viewPadding;

  /// Returns the closest scaffold geometry, if present.
  static OneUiScaffoldGeometry? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OneUiScaffoldGeometry>();

  @override
  bool updateShouldNotify(OneUiScaffoldGeometry oldWidget) =>
      bottomInset != oldWidget.bottomInset ||
      viewPadding != oldWidget.viewPadding;
}

/// Responsive application page with navigation and floating overlay slots.
///
/// Supply both [bottomNavigationBar] and [navigationRail] for adaptive
/// navigation. The rail is used on medium and expanded windows. Keep the
/// selected destination in the parent so both widgets use the same index.
///
/// Put a scrollable page in [body]. For an app bar whose gradient should
/// reveal the scrolling content behind it, enable [extendBodyBehindAppBar].
class OneUiScaffold extends StatefulWidget {
  /// Creates a page using the current One UI theme.
  const OneUiScaffold({
    super.key,
    this.appBar,
    this.body,
    this.bottomNavigationBar,
    this.navigationRail,
    this.floatingActionButton,
    this.floatingToolbar,
    this.bottomSheet,
    this.backgroundColor,
    this.extendBody = false,
    this.extendBodyBehindAppBar = false,
    this.useSafeArea = true,
    this.resizeToAvoidBottomInset = true,
  });

  /// Top bar of the main content area.
  final Widget? appBar;

  /// Primary page content.
  final Widget? body;

  /// Bottom navigation, used when no adaptive rail is displayed.
  final Widget? bottomNavigationBar;

  /// Navigation on the reading-direction start side on medium and larger windows.
  final Widget? navigationRail;

  /// Floating action at the bottom end of the main content.
  final Widget? floatingActionButton;

  /// Floating toolbar centered above the bottom navigation and sheet.
  final Widget? floatingToolbar;

  /// Persistent bottom sheet above the bottom navigation.
  final Widget? bottomSheet;

  /// Overrides the theme background.
  final Color? backgroundColor;

  /// Allows the body to extend behind the bottom navigation bar.
  final bool extendBody;

  /// Allows the body to extend behind the app bar.
  final bool extendBodyBehindAppBar;

  /// Applies system safe-area padding to all page slots.
  final bool useSafeArea;

  /// Resizes the page above the on-screen keyboard.
  final bool resizeToAvoidBottomInset;

  /// Returns the nearest scaffold geometry for overlay positioning.
  static OneUiScaffoldGeometry? maybeOf(BuildContext context) =>
      OneUiScaffoldGeometry.maybeOf(context);

  @override
  State<OneUiScaffold> createState() => _OneUiScaffoldState();
}

class _OneUiScaffoldState extends State<OneUiScaffold> {
  final _bottomInset = ValueNotifier<double>(0);
  double? _pendingInset;

  void _reportInset(double value) {
    if (_pendingInset != null) {
      _pendingInset = value;
      return;
    }
    if (_bottomInset.value == value) return;
    _pendingInset = value;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final next = _pendingInset!;
      _pendingInset = null;
      if (mounted) _bottomInset.value = next;
    });
  }

  @override
  void dispose() {
    _bottomInset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rail =
        widget.navigationRail != null && !OneUiBreakpoints.isCompact(context);
    final keyboard = widget.resizeToAvoidBottomInset
        ? MediaQuery.viewInsetsOf(context).bottom
        : 0.0;
    final safeBottom = widget.useSafeArea
        ? MediaQuery.paddingOf(context).bottom
        : 0.0;
    final layout = CustomMultiChildLayout(
      delegate: _ScaffoldLayout(
        direction: Directionality.of(context),
        extendBody: widget.extendBody,
        extendTop: widget.extendBodyBehindAppBar,
        outerInset: keyboard + safeBottom,
        onInset: _reportInset,
      ),
      children: [
        LayoutId(id: _Slot.body, child: widget.body ?? const SizedBox.shrink()),
        if (rail) LayoutId(id: _Slot.rail, child: widget.navigationRail!),
        if (widget.appBar != null)
          LayoutId(id: _Slot.appBar, child: widget.appBar!),
        if (!rail && widget.bottomNavigationBar != null)
          LayoutId(id: _Slot.nav, child: widget.bottomNavigationBar!),
        if (widget.bottomSheet != null)
          LayoutId(id: _Slot.sheet, child: widget.bottomSheet!),
        if (widget.floatingToolbar != null)
          LayoutId(id: _Slot.toolbar, child: widget.floatingToolbar!),
        if (widget.floatingActionButton != null)
          LayoutId(id: _Slot.fab, child: widget.floatingActionButton!),
      ],
    );
    final content = SafeArea(
      left: widget.useSafeArea,
      top: widget.useSafeArea,
      right: widget.useSafeArea,
      bottom: widget.useSafeArea,
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: Builder(
          builder: (context) => MediaQuery(
            data: widget.resizeToAvoidBottomInset
                ? MediaQuery.of(context).removeViewInsets(removeBottom: true)
                : MediaQuery.of(context),
            child: layout,
          ),
        ),
      ),
    );
    return ColoredBox(
      color:
          widget.backgroundColor ??
          OneUiTheme.of(context).colorScheme.background,
      child: OneUiScaffoldGeometry(
        bottomInset: _bottomInset,
        viewPadding:
            OneUiScaffoldGeometry.maybeOf(context)?.viewPadding ??
            MediaQuery.viewPaddingOf(context),
        child: content,
      ),
    );
  }
}

enum _Slot { body, rail, appBar, nav, sheet, toolbar, fab }

class _ScaffoldLayout extends MultiChildLayoutDelegate {
  _ScaffoldLayout({
    required this.direction,
    required this.extendBody,
    required this.extendTop,
    required this.outerInset,
    required this.onInset,
  });

  final TextDirection direction;
  final bool extendBody;
  final bool extendTop;
  final double outerInset;
  final ValueChanged<double> onInset;

  @override
  void performLayout(Size size) {
    final rtl = direction == TextDirection.rtl;
    double railWidth = 0;
    if (hasChild(_Slot.rail)) {
      final rail = layoutChild(
        _Slot.rail,
        BoxConstraints(
          maxWidth: size.width,
          minHeight: size.height,
          maxHeight: size.height,
        ),
      );
      railWidth = rail.width;
      positionChild(_Slot.rail, Offset(rtl ? size.width - railWidth : 0, 0));
    }
    final left = rtl ? 0.0 : railWidth;
    final width = size.width - railWidth;
    Size bar(_Slot slot, double maxHeight) => layoutChild(
      slot,
      BoxConstraints(minWidth: width, maxWidth: width, maxHeight: maxHeight),
    );

    double top = 0;
    if (hasChild(_Slot.appBar)) {
      top = bar(_Slot.appBar, size.height).height;
      positionChild(_Slot.appBar, Offset(left, 0));
    }
    double bottom = size.height;
    if (hasChild(_Slot.nav)) {
      bottom -= bar(_Slot.nav, math.max(0, bottom - top)).height;
      positionChild(_Slot.nav, Offset(left, bottom));
    }
    final bodyTop = extendTop ? 0.0 : top;
    final bodyBottom = extendBody ? size.height : bottom;
    layoutChild(
      _Slot.body,
      BoxConstraints.tight(Size(width, math.max(0, bodyBottom - bodyTop))),
    );
    positionChild(_Slot.body, Offset(left, bodyTop));

    if (hasChild(_Slot.sheet)) {
      bottom -= bar(_Slot.sheet, math.max(0, bottom - top)).height;
      positionChild(_Slot.sheet, Offset(left, bottom));
    }

    const margin = OneUiSpacing.md;
    if (hasChild(_Slot.toolbar)) {
      final toolbar = layoutChild(
        _Slot.toolbar,
        BoxConstraints(
          maxWidth: math.max(0, width - 2 * margin),
          maxHeight: math.max(0, bottom - top - margin),
        ),
      );
      bottom = math.max(top, bottom - margin - toolbar.height);
      positionChild(
        _Slot.toolbar,
        Offset(left + (width - toolbar.width) / 2, bottom),
      );
    }

    if (hasChild(_Slot.fab)) {
      final fab = layoutChild(
        _Slot.fab,
        BoxConstraints(
          maxWidth: math.max(0, width - 2 * margin),
          maxHeight: math.max(0, bottom - top - margin),
        ),
      );
      positionChild(
        _Slot.fab,
        Offset(
          left +
              (rtl
                  ? math.min(margin, width)
                  : math.max(0, width - margin - fab.width)),
          math.max(top, bottom - margin - fab.height),
        ),
      );
    }
    onInset(size.height - bottom + outerInset);
  }

  @override
  bool shouldRelayout(_ScaffoldLayout oldDelegate) =>
      direction != oldDelegate.direction ||
      extendBody != oldDelegate.extendBody ||
      extendTop != oldDelegate.extendTop ||
      outerInset != oldDelegate.outerInset ||
      onInset != oldDelegate.onInset;
}
