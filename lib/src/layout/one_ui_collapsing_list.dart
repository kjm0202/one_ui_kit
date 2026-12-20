import 'dart:async';

import 'package:flutter/widgets.dart';

import '../app/one_ui_scroll_behavior.dart';
import '../foundation/one_ui_motion.dart';
import '../foundation/one_ui_theme.dart';
import '../foundation/one_ui_spacing.dart';
import '../navigation/one_ui_top_app_bar.dart';
import 'one_ui_app_bar_metrics.dart';

/// A scrollable list with the Galaxy Settings viewing area and pinned toolbar.
///
/// Place this in the body of a [OneUiScaffold]. A short list still scrolls
/// far enough to collapse the title. During a resize, a partially collapsed
/// title keeps its progress and rows below the toolbar keep their position.
/// In an edge-to-edge scaffold the list reserves the remaining system insets
/// and fades content under the system bars.
///
/// For custom slivers, use [OneUiSliverAppBar] and [OneUiHeaderScrollPhysics]
/// directly.
class OneUiCollapsingList extends StatefulWidget {
  /// Creates a list of rows and card groups with 10 dp side insets.
  const OneUiCollapsingList({
    super.key,
    required this.title,
    required this.children,
    this.expandedTitle,
    this.expandedSubtitle,
    this.subtitle,
    this.leading,
    this.toolbarContent,
    this.actions = const [],
    this.compactActions = false,
    this.compactActionEndInset = 12,
    this.showBack = false,
    this.startCollapsed = false,
    this.adaptiveHeader = false,
    this.hideTitleWhenScrolled = true,
    this.showScrollbar = true,
    this.controller,
    this.bottomPadding = 24,
  }) : assert(
         compactActionEndInset >= 0 && compactActionEndInset < double.infinity,
       ),
       assert(bottomPadding >= 0 && bottomPadding < double.infinity);

  /// Title used in the toolbar and, by default, the viewing area.
  final String title;

  /// Overrides the large title without changing the compact label.
  final Widget? expandedTitle;

  /// Secondary line shown only in the enlarged header. Defaults to [subtitle].
  final String? expandedSubtitle;

  /// Optional secondary line below the title.
  final String? subtitle;

  /// Optional leading toolbar control.
  final Widget? leading;

  /// Persistent content between the toolbar controls, replacing the compact
  /// title. Use this for a category strip that stays visible while scrolling.
  final Widget? toolbarContent;

  /// Trailing toolbar actions.
  final List<Widget> actions;

  /// Uses [OneUiSliverAppBar.compactActions] with 40 dp default slots.
  final bool compactActions;

  /// Extra space after the compact actions, inside the 10 dp page inset.
  /// Clock uses 6 dp in addition to the page inset for a total of 16 dp.
  final double compactActionEndInset;

  /// Whether to infer a back button when [leading] is absent.
  final bool showBack;

  /// Initially display the compact toolbar. An explicit [controller] or
  /// previously stored scroll position takes precedence.
  final bool startCollapsed;

  /// Uses [OneUiAppBarMetrics] for the current window, including a compact
  /// toolbar without expansion below 441 dp. Defaults to the measured
  /// Galaxy Settings travel.
  final bool adaptiveHeader;

  /// Fades the compact title once rows begin scrolling behind the toolbar.
  /// Set to false to keep the title visible.
  final bool hideTitleWhenScrolled;

  /// Shows the narrow Settings thumb on mobile when more than the header
  /// can scroll. Desktop platforms keep their inherited scrollbar behavior.
  final bool showScrollbar;

  /// Optional caller-owned controller for scrolling or observing the list.
  final OneUiHeaderScrollController? controller;

  /// Space below the last row, for example for a floating action.
  final double bottomPadding;

  /// Rows below the header.
  final List<Widget> children;

  /// Distance between the expanded and compact positions at this window size.
  static double collapseExtentOf(
    BuildContext context, {
    bool adaptiveHeader = false,
  }) {
    if (adaptiveHeader) return OneUiAppBarMetrics.of(context).collapseExtent;
    // 568 physical pixels of travel on a 2340 px Galaxy display.
    return (MediaQuery.heightOf(context) * (568 / 2340)).clamp(88.0, 212.0);
  }

  @override
  State<OneUiCollapsingList> createState() => _OneUiCollapsingListState();
}

class _OneUiCollapsingListState extends State<OneUiCollapsingList> {
  OneUiHeaderScrollController? _owned;

  @override
  void dispose() {
    _owned?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metrics = widget.adaptiveHeader
        ? OneUiAppBarMetrics.of(context)
        : null;
    final extent =
        metrics?.collapseExtent ??
        OneUiCollapsingList.collapseExtentOf(context);
    final controller =
        widget.controller ??
        (_owned ??= OneUiHeaderScrollController(
          initialScrollOffset: widget.startCollapsed ? extent : 0,
        ));
    final toolbar = metrics?.toolbarHeight ?? OneUiSpacing.topBarHeight;
    final insets = MediaQuery.paddingOf(context);
    final colors = OneUiTheme.of(context).colorScheme;
    final background = colors.background;
    final behavior = ScrollConfiguration.of(context);
    final mobile = switch (behavior.getPlatform(context)) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.fuchsia => true,
      _ => false,
    };
    return SafeArea(
      top: false,
      bottom: false,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _SettingsScrollbar(
            enabled: mobile && widget.showScrollbar,
            headerExtent: extent,
            child: CustomScrollView(
              controller: controller,
              // Keep the same delegate type when toggling scrollbars.
              // On desktop a null override preserves the caller's policy.
              scrollBehavior: behavior.copyWith(
                scrollbars: mobile || !widget.showScrollbar ? false : null,
              ),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              physics: OneUiHeaderScrollPhysics(collapseExtent: extent),
              slivers: [
                OneUiSliverAppBar(
                  title: widget.title,
                  expandedTitle: widget.expandedTitle,
                  expandedSubtitle: widget.expandedSubtitle,
                  subtitle: widget.subtitle,
                  leading: widget.leading,
                  toolbarContent: widget.toolbarContent,
                  actions: widget.actions,
                  compactActions: widget.compactActions,
                  compactActionEndInset: widget.compactActionEndInset,
                  automaticallyImplyLeading: widget.showBack,
                  expandedHeight: toolbar + extent,
                  collapsedHeight: toolbar,
                  preserveCollapseWhenFixed: widget.adaptiveHeader,
                  topInset: insets.top + (metrics?.topPadding ?? 4),
                  controlsBelowHeader: true,
                  hideTitleWhenScrolled: widget.hideTitleWhenScrolled,
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    10,
                    0,
                    10,
                    widget.bottomPadding + insets.bottom,
                  ),
                  sliver: SliverList.list(children: widget.children),
                ),
                SliverLayoutBuilder(
                  builder: (_, constraints) {
                    // Reserve just enough room for the complete header travel.
                    final remaining =
                        constraints.viewportMainAxisExtent +
                        extent -
                        constraints.precedingScrollExtent;
                    return SliverToBoxAdapter(
                      child: SizedBox(
                        height: remaining.clamp(0.0, double.infinity),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          if (insets.bottom > 0)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: OneUiSpacing.fadingEdgeOnNaviBarBottomHeight,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [background.withValues(alpha: 0), background],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// On Galaxy Settings the thumb appears with the very first scrolling frame.
// RawScrollbar uses the same duration for fading in and out and would also
// install pointer recognizers over this non-interactive indicator.
class _SettingsScrollbar extends StatefulWidget {
  const _SettingsScrollbar({
    required this.enabled,
    required this.headerExtent,
    required this.child,
  });

  final bool enabled;
  final double headerExtent;
  final Widget child;

  @override
  State<_SettingsScrollbar> createState() => _SettingsScrollbarState();
}

class _SettingsScrollbarState extends State<_SettingsScrollbar>
    with SingleTickerProviderStateMixin {
  late final _opacity = AnimationController(vsync: this);
  late final _painter = ScrollbarPainter(
    color: const Color(0x00000000),
    fadeoutOpacityAnimation: _opacity,
    thickness: 3,
    radius: const Radius.circular(1.5),
    crossAxisMargin: 10,
    ignorePointer: true,
  );
  Timer? _delay;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final insets = MediaQuery.paddingOf(context);
    _painter
      ..color = OneUiTheme.of(context).colorScheme.onSurface
          .withValues(alpha: .24)
      ..textDirection = Directionality.of(context)
      ..padding = EdgeInsets.only(
        top: insets.top + 28,
        bottom: insets.bottom + 8,
      );
    _opacity.duration = OneUiMotion.resolveDuration(
      context,
      OneUiMotion.normal,
    );
    if (_opacity.isAnimating && _opacity.duration == Duration.zero) _hide();
  }

  @override
  void didUpdateWidget(_SettingsScrollbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && oldWidget.enabled) _hide();
  }

  void _hide() {
    _delay?.cancel();
    _opacity.value = 0;
  }

  bool _update(ScrollMetrics metrics) {
    if (!widget.enabled || metrics.axis != Axis.vertical) return false;
    if (metrics.maxScrollExtent - metrics.minScrollExtent <=
        widget.headerExtent + .01) {
      _hide();
      return false;
    }
    _painter.update(metrics, metrics.axisDirection);
    return true;
  }

  bool _onScroll(ScrollNotification event) {
    if (event.depth != 0 || !_update(event.metrics)) return false;
    if (event is ScrollUpdateNotification || event is OverscrollNotification) {
      _delay?.cancel();
      if (!_opacity.isCompleted) _opacity.value = 1;
    } else if (event is ScrollEndNotification && !_opacity.isDismissed) {
      _delay?.cancel();
      _delay = Timer(const Duration(milliseconds: 1500), _opacity.reverse);
    }
    return false;
  }

  @override
  void dispose() {
    _delay?.cancel();
    _painter.dispose();
    _opacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (event) {
          if (event.depth == 0) _update(event.metrics);
          return false;
        },
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: CustomPaint(
            foregroundPainter: widget.enabled ? _painter : null,
            child: widget.child,
          ),
        ),
      );
}
