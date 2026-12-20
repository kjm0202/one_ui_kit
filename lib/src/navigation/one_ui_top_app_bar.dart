import 'dart:math' as math;

import 'package:flutter/foundation.dart' show precisionErrorTolerance;
import 'package:flutter/rendering.dart'
    show
        OverScrollHeaderStretchConfiguration,
        RenderProxySliver,
        ScrollDirection,
        SliverConstraints,
        SliverGeometry;
import 'package:flutter/widgets.dart';

import '../app/one_ui_scroll_behavior.dart';
import '../foundation/foundation.dart';
import '../icons/icons.dart';
import '../layout/one_ui_header.dart';
import 'category_toolbar.dart';

/// Visual treatment of the compact One UI app bar.
enum OneUiTopAppBarStyle {
  /// One UI 8.5: scrolling reveals glass controls and a fading background.
  modern,

  /// Traditional flat bar with a persistent title and unencapsulated icons.
  legacy,
}

/// A compact app bar with optional scroll-driven One UI 8.5 glass controls.
///
/// For content to remain visible behind the gradient, place this bar in a
/// layout that paints the scrolling body behind it.
class OneUiTopAppBar extends StatefulWidget {
  /// Creates a compact bar; text and custom widgets are mutually exclusive.
  const OneUiTopAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.subtitle,
    this.subtitleWidget,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.onBackPressed,
    this.actions = const [],
    this.style = OneUiTopAppBarStyle.modern,
    this.isScrolled = false,
    this.scrollProgress,
    this.scrollController,
    this.scrollThreshold = 24,
    this.hideTitleWhenScrolled = true,
    this.showGradientOverflow = true,
    this.height = OneUiSpacing.topBarHeight,
    this.leadingTitleGap = 10,
    this.padding = const EdgeInsets.symmetric(horizontal: 10),
  }) : assert(title == null || titleWidget == null),
       assert(subtitle == null || subtitleWidget == null),
       assert(
         scrollProgress == null || (scrollProgress >= 0 && scrollProgress <= 1),
       ),
       assert(scrollThreshold > 0 && scrollThreshold < double.infinity),
       assert(leadingTitleGap >= 0 && leadingTitleGap < double.infinity),
       assert(height > 0 && height < double.infinity);

  /// Compact title, displayed in the current theme's subtitle style.
  final String? title;

  /// A custom title replacing [title].
  final Widget? titleWidget;

  /// Optional secondary line below the title.
  final String? subtitle;

  /// A custom secondary line replacing [subtitle].
  final Widget? subtitleWidget;

  /// Explicit widget on the reading-direction start side.
  final Widget? leading;

  /// Supplies a back button when [leading] is absent and a route can pop.
  final bool automaticallyImplyLeading;

  /// Overrides the automatically supplied back button's navigation action.
  final VoidCallback? onBackPressed;

  /// Trailing controls, displayed together inside one glass pill when scrolled.
  ///
  /// Each control occupies a square icon slot.
  final List<Widget> actions;

  /// Modern glass or legacy flat presentation.
  final OneUiTopAppBarStyle style;

  /// Forces the fully scrolled appearance when true.
  ///
  /// When false, [scrollController] drives the transition if present. Binary
  /// changes animate when no controller drives the transition.
  final bool isScrolled;

  /// Explicit transition fraction, taking precedence over all scroll inputs.
  ///
  /// Zero is the unscrolled state; one is the fully scrolled state.
  final double? scrollProgress;

  /// An optional scroll controller driving the transition continuously.
  final ScrollController? scrollController;

  /// Scroll distance in logical pixels needed to reach full glass treatment.
  final double scrollThreshold;

  /// Whether the compact title and subtitle disappear when fully scrolled.
  final bool hideTitleWhenScrolled;

  /// Allows the modern gradient to extend ten pixels below the bar.
  final bool showGradientOverflow;

  /// Height of the compact bar, excluding any painted gradient overflow.
  final double height;

  /// Space between the leading control and a compact title. Ignored when
  /// no leading control is shown.
  final double leadingTitleGap;

  /// Insets around the controls and title.
  final EdgeInsetsGeometry padding;

  @override
  State<OneUiTopAppBar> createState() => _OneUiTopAppBarState();
}

class _OneUiTopAppBarState extends State<OneUiTopAppBar> {
  final _toolbarKey = GlobalKey();
  final _controlsBackdrop = BackdropKey();
  double _lastBuiltProgress = 0;

  @override
  void initState() {
    super.initState();
    widget.scrollController?.addListener(_onScroll);
    _checkAfterLayout();
  }

  @override
  void didUpdateWidget(OneUiTopAppBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController?.removeListener(_onScroll);
      widget.scrollController?.addListener(_onScroll);
      _checkAfterLayout();
    }
  }

  @override
  void dispose() {
    widget.scrollController?.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    if (widget.scrollProgress == null &&
        !widget.isScrolled &&
        widget.style == OneUiTopAppBarStyle.modern &&
        _lastBuiltProgress != _progress) {
      setState(() {});
    }
  }

  void _checkAfterLayout() {
    if (widget.scrollController == null) return;
    // The controller may attach or restore its position after this bar builds.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onScroll();
    });
  }

  double get _progress {
    if (widget.scrollProgress case final progress?) return progress;
    if (widget.isScrolled) return 1;
    final controller = widget.scrollController;
    if (controller == null) return 0;
    // A controller can be attached to more than one scrolling surface.
    final offset = controller.hasClients
        ? controller.positions.fold<double>(
            0,
            (offset, position) =>
                position.hasPixels ? math.max(offset, position.pixels) : offset,
          )
        : controller.initialScrollOffset;
    return _unit(offset / widget.scrollThreshold);
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.style == OneUiTopAppBarStyle.modern
        ? _progress
        : 0.0;
    _lastBuiltProgress = progress;
    final animate =
        widget.scrollProgress == null &&
        widget.scrollController == null &&
        widget.style == OneUiTopAppBarStyle.modern;
    final duration = animate
        ? OneUiMotion.resolveDuration(context, OneUiMotion.normal)
        : Duration.zero;
    return TweenAnimationBuilder<double>(
      key: ValueKey(duration),
      tween: Tween(end: progress),
      duration: duration,
      curve: animate ? OneUiMotion.standard : Curves.linear,
      builder: (context, value, _) => _CompactBar(
        key: _toolbarKey,
        title: widget.titleWidget ?? _optionalText(widget.title),
        subtitle: widget.subtitleWidget ?? _optionalText(widget.subtitle),
        leading: widget.leading,
        automaticallyImplyLeading: widget.automaticallyImplyLeading,
        onBackPressed: widget.onBackPressed,
        actions: widget.actions,
        style: widget.style,
        progress: value,
        hideTitleWhenScrolled: widget.hideTitleWhenScrolled,
        showGradientOverflow: widget.showGradientOverflow,
        height: widget.height,
        padding: widget.padding,
        leadingTitleGap: widget.leadingTitleGap,
        controlsBackdrop: _controlsBackdrop,
      ),
    );
  }
}

/// A sliver app bar with an enlarged, centered header and pinned compact bar.
///
/// Put it in a vertical [CustomScrollView]. Stretching requires scroll physics
/// that permit overscroll, such as [BouncingScrollPhysics].
/// With matching [OneUiHeaderScrollPhysics], a resizing leading header keeps
/// its collapse fraction or the visible rows' offset below the toolbar.
class OneUiSliverAppBar extends StatelessWidget {
  /// Creates an expanding and collapsing One UI page header.
  const OneUiSliverAppBar({
    super.key,
    required this.title,
    this.expandedTitle,
    this.expandedSubtitle,
    this.subtitle,
    this.headerIcon,
    this.headerAction,
    this.leading,
    this.toolbarContent,
    this.actions = const [],
    this.automaticallyImplyLeading = true,
    this.onBackPressed,
    this.expandedHeight = OneUiSpacing.enlargedHeaderHeight,
    this.collapsedHeight = OneUiSpacing.topBarHeight,
    this.preserveCollapseWhenFixed = false,
    this.controlsBelowHeader = false,
    this.compactActions = false,
    this.compactActionEndInset = 12,
    this.topInset = 0,
    this.pinned = true,
    this.style = OneUiTopAppBarStyle.modern,
    this.hideTitleWhenScrolled = true,
    this.showGradientOverflow = true,
    this.stretch = true,
  }) : assert(
         compactActionEndInset >= 0 && compactActionEndInset < double.infinity,
       ),
       assert(topInset >= 0 && topInset < double.infinity),
       assert(collapsedHeight > 0 && collapsedHeight < double.infinity),
       assert(
         expandedHeight >= collapsedHeight && expandedHeight < double.infinity,
       );

  /// Page title used in both the expanded and compact presentations.
  final String title;

  /// Replaces the enlarged title only. Use this for contextual information,
  /// such as a countdown, while keeping a short [title] on the toolbar.
  final Widget? expandedTitle;

  /// Overrides [subtitle] in the expanded header, leaving the toolbar intact.
  final String? expandedSubtitle;

  /// Optional secondary line in the expanded and compact presentations.
  final String? subtitle;

  /// Optional icon or illustration above the expanded title.
  final Widget? headerIcon;

  /// Optional interactive widget beneath the expanded title.
  final Widget? headerAction;

  /// Explicit compact leading control.
  final Widget? leading;

  /// Replaces the compact title with a control that remains visible at every
  /// collapse offset. Unlike [leading], this can use the remaining row width.
  final Widget? toolbarContent;

  /// Compact trailing controls, sharing one glass pill in the scrolled state.
  final List<Widget> actions;

  /// Automatically adds a back button when the current route can pop.
  final bool automaticallyImplyLeading;

  /// Overrides the action of the automatically supplied back button.
  final VoidCallback? onBackPressed;

  /// Total expanded sliver height, including the compact control row.
  final double expandedHeight;

  /// Height of the compact control row after collapse.
  final double collapsedHeight;

  /// Keep the collapse fraction or the distance into the rows when a
  /// resize temporarily leaves no expansion space. Requires matching
  /// [OneUiHeaderScrollPhysics]. Fixed bars otherwise keep absolute offsets.
  final bool preserveCollapseWhenFixed;

  /// Places the toolbar below the expanded title, as in Galaxy Settings.
  /// The toolbar moves to the top edge as the viewing area collapses.
  /// The Settings controls keep a fixed size and fade in a shadow and tint.
  /// An implied back button on its own occupies the first 60 dp. Its icon
  /// and 48 dp background are inset 12 dp from the start edge.
  final bool controlsBelowHeader;

  /// Groups 40 dp action slots with a trailing inset. A [PreferredSize]
  /// action can request a distinct touch size within the toolbar.
  /// Without a leading control, the title has a 28 dp content inset.
  /// Category toolbars already supply their own compact layout.
  final bool compactActions;

  /// Extra space after the compact actions, inside the 10 dp page inset.
  /// Clock uses 6 dp in addition to the page inset for a total of 16 dp.
  final double compactActionEndInset;

  /// Space for a system bar above the title and controls. The background
  /// covers this area while the list scrolls underneath. Leave at zero if
  /// the parent already reserves the top safe area.
  final double topInset;

  /// Whether the compact bar remains visible as content scrolls past it.
  final bool pinned;

  /// Visual treatment of the compact bar.
  final OneUiTopAppBarStyle style;

  /// Whether the modern compact title fades when content scrolls underneath.
  final bool hideTitleWhenScrolled;

  /// Whether the modern gradient may paint beyond the compact row.
  final bool showGradientOverflow;

  /// Whether the enlarged header can grow during leading-edge overscroll.
  final bool stretch;

  @override
  Widget build(BuildContext context) {
    final position = Scrollable.maybeOf(context)?.position;
    var physics = position?.physics;
    while (physics != null && physics is! OneUiHeaderScrollPhysics) {
      physics = physics.parent;
    }
    final extent = expandedHeight - collapsedHeight;
    final matched =
        physics is OneUiHeaderScrollPhysics &&
        (physics.collapseExtent - extent).abs() < precisionErrorTolerance;
    return _HeaderScrollAnchor(
      anchor: matched && (extent > 0 || preserveCollapseWhenFixed)
          ? (
              position: position!,
              extent: extent,
              height: expandedHeight + topInset,
            )
          : null,
      child: SliverPersistentHeader(
        pinned: pinned,
        delegate: _AppBarHeaderDelegate(this),
      ),
    );
  }
}

typedef _HeaderAnchor = ({
  ScrollPosition position,
  double extent,
  double height,
});

class _HeaderScrollAnchor extends SingleChildRenderObjectWidget {
  const _HeaderScrollAnchor({required this.anchor, required super.child});
  final _HeaderAnchor? anchor;

  @override
  _RenderHeaderScrollAnchor createRenderObject(BuildContext context) =>
      _RenderHeaderScrollAnchor()..anchor = anchor;

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderHeaderScrollAnchor renderObject,
  ) {
    renderObject.anchor = anchor;
  }
}

class _RenderHeaderScrollAnchor extends RenderProxySliver {
  _HeaderAnchor? _anchor;
  _HeaderAnchor? _previousAnchor;
  SliverConstraints? _previousConstraints;
  double? _fixedFraction;

  set anchor(_HeaderAnchor? value) {
    if (value == _anchor) return;
    _anchor = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final previous = _previousConstraints;
    final oldAnchor = _previousAnchor;
    final anchor = _anchor;
    _previousConstraints = constraints;
    // Only the leading sliver can anchor a view with header physics.
    _previousAnchor = constraints.precedingScrollExtent == 0 ? anchor : null;
    final offset = constraints.scrollOffset;
    // A compact-only window represents every partial collapse at offset 0.
    // Retain the previous fraction only while the user stays at the top.
    final fixedFraction = _fixedFraction;
    if (_previousAnchor?.extent != 0 || offset > 0) _fixedFraction = null;
    final resized =
        previous != null &&
        previous.axisDirection == constraints.axisDirection &&
        (previous.viewportMainAxisExtent !=
                constraints.viewportMainAxisExtent ||
            previous.crossAxisExtent != constraints.crossAxisExtent);
    if (resized &&
        anchor != null &&
        oldAnchor != null &&
        _previousAnchor != null &&
        anchor.extent != oldAnchor.extent &&
        (offset > 0 || fixedFraction != null) &&
        anchor.position.hasContentDimensions &&
        !anchor.position.outOfRange &&
        (previous.scrollOffset == offset ||
            (anchor.position.shouldIgnorePointer &&
                anchor.position.userScrollDirection != ScrollDirection.idle))) {
      // During layout the viewport can apply a correction before painting.
      // A partial header keeps its fraction. Rows below a collapsed header
      // keep their distance from the toolbar. Active gestures keep their
      // latest progress, and a concurrent jump takes priority.
      final fraction = oldAnchor.extent > 0
          ? math.min(1.0, offset / oldAnchor.extent)
          : offset > 0
          ? 1.0
          : fixedFraction!;
      final correction = anchor.extent == 0
          ? -math.min(offset, oldAnchor.extent)
          : (anchor.extent - oldAnchor.extent) * fraction;
      final scrollRange =
          anchor.position.maxScrollExtent - anchor.position.minScrollExtent;
      // Short lists can preserve their fraction when the resized viewport
      // still has room to scroll. Leave offsets near the new end to the
      // viewport's boundary handling.
      final resizedRange =
          scrollRange +
          (anchor.height - oldAnchor.height) +
          (previous.viewportMainAxisExtent -
              constraints.viewportMainAxisExtent);
      if (correction != 0 &&
          (scrollRange >= oldAnchor.extent - precisionErrorTolerance ||
              offset + correction <= resizedRange)) {
        if (anchor.extent == 0 && offset <= oldAnchor.extent) {
          _fixedFraction = fraction;
        }
        geometry = SliverGeometry(scrollOffsetCorrection: correction);
        return;
      }
    }
    super.performLayout();
  }
}

class _AppBarHeaderDelegate extends SliverPersistentHeaderDelegate {
  _AppBarHeaderDelegate(this.bar);

  final OneUiSliverAppBar bar;
  final _controlsBackdrop = BackdropKey();

  @override
  double get minExtent => bar.collapsedHeight + bar.topInset;

  @override
  double get maxExtent => bar.expandedHeight + bar.topInset;

  @override
  OverScrollHeaderStretchConfiguration? get stretchConfiguration =>
      bar.stretch ? OverScrollHeaderStretchConfiguration() : null;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final collapseDistance = maxExtent - minExtent;
    final collapse = collapseDistance > 0
        ? _unit(shrinkOffset / collapseDistance)
        : 1.0;
    final glass = bar.style == OneUiTopAppBarStyle.modern
        ? _unit(
            (shrinkOffset - collapseDistance) /
                math.min(24, bar.collapsedHeight),
          )
        : 0.0;
    // In Settings the title travels two thirds of the scroll distance. It
    // hands off at 54% collapse and the toolbar finishes fading in at 90%.
    final expandedOpacity = bar.controlsBelowHeader
        ? _unit(1 - collapse / .54)
        : _unit((.5 - collapse) / .2);
    final compactOpacity = bar.controlsBelowHeader
        ? _unit((collapse - .54) / .36)
        : _unit((collapse - .5) / .2);
    final titleLift = bar.controlsBelowHeader
        ? math.max(0.0, collapseDistance / 6 - 12) * collapse
        : 0.0;
    final theme = OneUiTheme.of(context);
    final background = theme.colorScheme.background;
    final expandedStyle = theme.textTheme.title;
    final systemTitle =
        bar.expandedTitle == null &&
        bar.controlsBelowHeader &&
        expandedStyle.fontSize == OneUiTypography.title.fontSize &&
        expandedStyle.fontWeight == OneUiTypography.title.fontWeight &&
        OneUiTypography.usesNarrowHangul(expandedStyle, text: bar.title);
    // The S25 centers the title's line box. Its Hangul ink sits just below
    // the center of that box with both the 34 and the 30 sp display faces.
    final titleBaseline = systemTitle ? 2 / 3 : 0.0;
    final expandedSubtitle = bar.expandedSubtitle ?? bar.subtitle;
    final headingStyle = expandedStyle.copyWith(
      fontSize: expandedStyle.fontSize == OneUiTypography.title.fontSize
          ? (expandedSubtitle == null ? 34 : 30)
          : null,
      fontWeight: expandedStyle.fontWeight == OneUiTypography.title.fontWeight
          ? FontWeight.w600
          : null,
    );
    Widget toolbar(double progress) => _CompactBar(
      title: _optionalText(bar.title),
      subtitle: _optionalText(bar.subtitle),
      leading: bar.leading,
      toolbarContent: bar.toolbarContent,
      automaticallyImplyLeading: bar.automaticallyImplyLeading,
      onBackPressed: bar.onBackPressed,
      actions: bar.actions,
      style: bar.style,
      progress: progress,
      titleOpacity: compactOpacity,
      hideTitleWhenScrolled: bar.hideTitleWhenScrolled,
      showGradientOverflow: bar.showGradientOverflow,
      height: bar.collapsedHeight,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      leadingTitleGap: bar.controlsBelowHeader ? 0 : 10,
      viewingArea: bar.controlsBelowHeader,
      compactActions: bar.compactActions,
      compactActionEndInset: bar.compactActionEndInset,
      controlsBackdrop: _controlsBackdrop,
      topInset: collapse >= 1 || !bar.controlsBelowHeader ? bar.topInset : 0,
    );
    // On the S25 the title fades in 100 ms after the first content pixel
    // moves under the toolbar, regardless of how fast that pixel travels.
    final scrolled = glass > precisionErrorTolerance ? 1.0 : 0.0;
    final reduced = OneUiMotion.reduceMotionOf(context);
    return SizedBox(
      width: double.infinity,
      height: double.infinity,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Keep the toolbar and its focused/pressed controls in the same
          // element slots when the last pixel of the header scrolls away.
          Positioned.fill(
            child: IgnorePointer(
              child: collapse < 1
                  ? ColoredBox(color: background)
                  : const SizedBox.shrink(),
            ),
          ),
          if (collapseDistance > 0)
            Positioned.fill(
              // Settings centers the title slightly below the midpoint of
              // the viewing area. Release this inset as the area collapses.
              top: bar.controlsBelowHeader
                  ? bar.topInset + 24 * (1 - collapse)
                  : minExtent,
              bottom: bar.controlsBelowHeader ? bar.collapsedHeight : 0,
              child: ClipRect(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxHeight <= 0 ||
                        constraints.maxWidth <= 0) {
                      return const SizedBox.shrink();
                    }
                    return _FadedContent(
                      opacity: expandedOpacity,
                      child: Transform.translate(
                        offset: Offset(0, titleBaseline - titleLift),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            width: constraints.maxWidth,
                            child: OneUiEnlargedHeader(
                              title: bar.expandedTitle == null
                                  ? bar.title
                                  : null,
                              titleWidget: bar.expandedTitle,
                              titleStyle:
                                  systemTitle &&
                                      (headingStyle.color ==
                                              OneUiColors.white ||
                                          headingStyle.color ==
                                              OneUiColors.darkSettingsTitle)
                                  ? OneUiTheme.withDeviceContrast(
                                      context,
                                      headingStyle,
                                      opacity: .8,
                                    )
                                  : headingStyle,
                              subtitle: expandedSubtitle,
                              subtitleSpacing:
                                  OneUiSpacing.appBarExtendedTitleSubtitleGap,
                              subtitleStyle: TextStyle(
                                color: _subtitleInk(context, theme),
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                              icon: bar.headerIcon,
                              action: bar.headerAction,
                              minHeight: 0,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          Positioned(
            key: const ValueKey('compact-toolbar'),
            top: bar.controlsBelowHeader ? null : bar.topInset,
            bottom: bar.controlsBelowHeader ? 0 : null,
            left: 0,
            right: 0,
            child: bar.controlsBelowHeader
                ? TweenAnimationBuilder<double>(
                    tween: Tween(end: scrolled),
                    duration: reduced
                        ? Duration.zero
                        : const Duration(milliseconds: 100),
                    curve: const _SettingsTitleFade(),
                    builder: (_, value, _) =>
                        toolbar(reduced ? scrolled : value),
                  )
                : toolbar(glass),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _AppBarHeaderDelegate oldDelegate) =>
      oldDelegate.bar != bar;
}

double _unit(double value) => value.clamp(0.0, 1.0);

Widget? _optionalText(String? value) => value == null ? null : Text(value);

// A measured 59 ms from 10% to 90% on a 100 ms Settings transition.
class _SettingsTitleFade extends Curve {
  const _SettingsTitleFade();

  @override
  double transformInternal(double t) => (1 - math.cos(math.pi * t)) / 2;
}

/// A single layout shared by both app bar forms.
class _CompactBar extends StatelessWidget {
  const _CompactBar({
    super.key,
    required this.title,
    required this.subtitle,
    required this.leading,
    this.toolbarContent,
    required this.automaticallyImplyLeading,
    required this.onBackPressed,
    required this.actions,
    required this.style,
    required this.progress,
    this.titleOpacity = 1,
    required this.hideTitleWhenScrolled,
    required this.showGradientOverflow,
    required this.height,
    required this.padding,
    this.leadingTitleGap = 10,
    this.viewingArea = false,
    this.compactActions = false,
    this.compactActionEndInset = 12,
    required this.controlsBackdrop,
    this.topInset = 0,
  });

  final Widget? title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? toolbarContent;
  final bool automaticallyImplyLeading;
  final VoidCallback? onBackPressed;
  final List<Widget> actions;
  final OneUiTopAppBarStyle style;
  final double progress;
  final double titleOpacity;
  final bool hideTitleWhenScrolled;
  final bool showGradientOverflow;
  final double height;
  final EdgeInsetsGeometry padding;
  final double leadingTitleGap;
  final bool viewingArea;
  final bool compactActions;

  /// Extra space after the compact actions, inside the 10 dp page inset.
  /// Clock uses 6 dp in addition to the page inset for a total of 16 dp.
  final double compactActionEndInset;
  final BackdropKey controlsBackdrop;
  final double topInset;

  Widget? _leading(BuildContext context, EdgeInsetsGeometry? backInset) {
    if (leading != null) return leading;
    if (!automaticallyImplyLeading) return null;
    final navigator = Navigator.maybeOf(context);
    // Depend on the route so the implied leading reacts to local history too.
    final canPop = ModalRoute.canPopOf(context) ?? navigator?.canPop() ?? false;
    if (!canPop) return null;
    return OneUiTappable(
      onTap:
          onBackPressed ??
          () {
            navigator?.maybePop();
          },
      borderRadius: OneUiRadius.pillBorder,
      hitPadding: backInset ?? EdgeInsets.zero,
      shape: backInset == null ? null : const CircleBorder(),
      semanticsLabel: 'Back',
      child: const Center(child: OneUiIcon(OneUiIcons.back)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final glass = style == OneUiTopAppBarStyle.modern ? _unit(progress) : 0.0;
    final background = theme.colorScheme.background;
    // A pinned category strip keeps the list visible through both controls.
    // Settings paints a solid approximation behind its isolated buttons.
    final categories = viewingArea && toolbarContent != null;
    final settings = viewingArea && !categories;
    // Settings' toolbarNavigationButtonStyle uses a 60 dp minimum width
    // and 12 dp start padding. Toolbar.onMeasure also shifts the recoil
    // pivot and hotspot to the center of the remaining 48 dp.
    final vertical = math.max(0.0, (height - 48) / 2);
    final backInset =
        settings && !compactActions && actions.isEmpty && leading == null
        ? EdgeInsetsDirectional.only(start: 12, top: vertical, bottom: vertical)
        : null;
    final lead = _leading(context, backInset);
    final settingsBack = backInset != null && lead != null;
    final backdropKey =
        !settings &&
            (glass > 0 || categories) &&
            (lead != null || categories) &&
            actions.isNotEmpty
        ? controlsBackdrop
        : null;
    final opacity = titleOpacity * (hideTitleWhenScrolled ? 1 - glass : 1);
    final hasText = title != null || subtitle != null;
    final lowerTitle =
        (viewingArea ||
            (lead == null && style == OneUiTopAppBarStyle.legacy)) &&
        subtitle == null &&
        title is Text &&
        OneUiTypography.usesNarrowHangul(
          theme.textTheme.subtitle,
          text: (title as Text).data ?? '',
        );
    // The Settings fade runs from the status bar to just above the center
    // of the controls. Keep the background solid while the title is visible.
    final shortFade = settings && hideTitleWhenScrolled;
    // When the label stays pinned, scrolling rows must never show through
    // the text. Only the part below the toolbar should fade into the list.
    final pinnedTitle = settings && !hideTitleWhenScrolled && hasText;
    final gradientEnd = shortFade
        ? height * .55 * glass
        : showGradientOverflow
        ? -10 * glass
        : 0.0;
    final barExtent = topInset + height;
    return SizedBox(
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: -topInset,
            left: 0,
            right: 0,
            bottom: gradientEnd,
            child: IgnorePointer(
              child: glass == 0 || (pinnedTitle && !showGradientOverflow)
                  ? ColoredBox(color: background)
                  : DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: pinnedTitle
                              ? [0, barExtent / (barExtent - gradientEnd), 1]
                              : null,
                          colors: [
                            background,
                            if (pinnedTitle) background,
                            if (shortFade)
                              for (final depth in const [.14, .54, .88])
                                background.withValues(
                                  alpha: background.a * (1 - depth * glass),
                                ),
                            background.withValues(
                              alpha: background.a * (1 - glass),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: settingsBack
                  ? const EdgeInsetsDirectional.only(end: 10)
                  : padding,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final count =
                      actions.length +
                      (lead == null ? 0 : 1) +
                      (toolbarContent == null ? 0 : 1);
                  // In Settings the button center and hit target stay fixed.
                  final compact =
                      compactActions &&
                      toolbarContent == null &&
                      actions.isNotEmpty;
                  final desiredSize = settingsBack
                      ? 60.0
                      : toolbarContent != null || compact
                      ? 40.0
                      : viewingArea
                      ? 50.0
                      : 50 - 8 * glass;
                  // The 48 dp tab and action pills have a 4 dp gap. Keep
                  // their allocation unchanged as the background fades in.
                  final gap = categories && actions.isNotEmpty
                      ? math.min(4.0, constraints.maxWidth / 12)
                      : 0.0;
                  final extra = gap * 2;
                  // A compact action can opt into a specific hit rectangle.
                  // Regular buttons and leading controls retain the default.
                  Size? requested(Widget action) {
                    if (!compact || action is! PreferredSize) return null;
                    final size = action.preferredSize;
                    return size.isFinite && !size.isEmpty ? size : null;
                  }

                  final requestedWidth = compact
                      ? actions.fold<double>(
                          lead == null ? 0 : desiredSize,
                          (width, action) =>
                              width + (requested(action)?.width ?? desiredSize),
                        )
                      : count * desiredSize;
                  final trailingInset = compact
                      ? math.min(
                          compactActionEndInset,
                          math.max(0.0, constraints.maxWidth - requestedWidth),
                        )
                      : 0.0;
                  final available =
                      constraints.maxWidth - extra - gap - trailingInset;
                  final scale = requestedWidth == 0
                      ? 1.0
                      : math.min(1.0, available / requestedWidth);
                  final slot = math.min(
                    desiredSize * scale,
                    constraints.maxHeight,
                  );
                  Widget control(Widget child) => SizedBox(
                    width: slot,
                    height: toolbarContent == null
                        ? slot
                        : math.min(48, constraints.maxHeight),
                    child: Center(child: child),
                  );
                  Widget actionSlot(Widget action) {
                    final size = requested(action);
                    if (size == null) return control(action);
                    return SizedBox(
                      width: size.width * scale,
                      height: math.min(size.height, constraints.maxHeight),
                      child: action,
                    );
                  }

                  return OneUiIconTheme.merge(
                    data: OneUiIconThemeData(
                      color: theme.colorScheme.onSurface,
                      size: 24,
                    ),
                    child: Row(
                      children: [
                        if (lead != null)
                          _GlassControls(
                            progress: glass,
                            settings: settings,
                            categories: categories,
                            backdropKey: backdropKey,
                            backgroundInset: backInset,
                            child: settingsBack
                                ? SizedBox(
                                    width: desiredSize * scale,
                                    height: height,
                                    child: lead,
                                  )
                                : control(lead),
                          ),
                        Expanded(
                          child: toolbarContent != null
                              ? Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: _GlassControls(
                                    progress: glass,
                                    settings: settings,
                                    categories: categories,
                                    backdropKey: backdropKey,
                                    child: CategoryToolbar(
                                      edgeColor: Color.lerp(
                                        background,
                                        theme.isDark
                                            ? CategoryToolbar.dark
                                            : CategoryToolbar.light,
                                        glass,
                                      )!,
                                      child: toolbarContent!,
                                    ),
                                  ),
                                )
                              : hasText
                              ? Padding(
                                  padding: EdgeInsetsDirectional.only(
                                    top: lowerTitle
                                        ? (viewingArea ? 2 / 3 : 4 / 3)
                                        : 0,
                                    start: lead != null
                                        ? leadingTitleGap
                                        : compact
                                        ? 28
                                        : 6,
                                    end: actions.isEmpty ? 0 : 2,
                                  ),
                                  child: _FadedContent(
                                    opacity: opacity,
                                    child: _CompactTitle(
                                      title: title,
                                      subtitle: subtitle,
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                        if (gap > 0) SizedBox(width: gap),
                        if (actions.isNotEmpty)
                          _GlassControls(
                            progress: glass,
                            settings: settings,
                            categories: categories,
                            backdropKey: backdropKey,
                            child: Padding(
                              padding: EdgeInsetsDirectional.only(start: extra),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: actions.map(actionSlot).toList(),
                              ),
                            ),
                          ),
                        if (trailingInset > 0) SizedBox(width: trailingInset),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// The toolbar and expanded subtitle resolve to the same SESL color.
// Honor caller-supplied ink as the title moves between its two positions.
Color _subtitleInk(BuildContext context, OneUiThemeData theme) {
  final colors = theme.colorScheme;
  if (MediaQuery.maybeHighContrastOf(context) ?? false) return colors.onSurface;
  final secondary = theme.isDark
      ? OneUiColors.darkSecondary
      : OneUiColors.lightSecondary;
  final caption = theme.textTheme.caption.color;
  if (caption != null && caption != secondary) return caption;
  if (colors.onSurfaceVariant != secondary) return colors.onSurfaceVariant;
  final primary = theme.isDark
      ? OneUiColors.darkSettingsTitle
      : OneUiColors.lightSettingsTitle;
  if (colors.onSurface != primary) return colors.onSurface;
  return theme.isDark
      ? OneUiColors.darkAppBarSubtitle
      : OneUiColors.lightAppBarSubtitle;
}

class _CompactTitle extends StatelessWidget {
  const _CompactTitle({required this.title, required this.subtitle});

  final Widget? title;
  final Widget? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final style = theme.textTheme.subtitle;
    // The h442dp resource switches from 19sp to 20sp on taller screens.
    final titleSize = subtitle != null
        ? 18.0
        : MediaQuery.sizeOf(context).height >= 442
        ? 20.0
        : 19.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= 0 || constraints.maxHeight <= 0) {
          return const SizedBox.shrink();
        }
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Semantics(
                    header: true,
                    child: DefaultTextStyle(
                      style: style.fontSize == OneUiTypography.subtitle.fontSize
                          ? style.copyWith(fontSize: titleSize)
                          : style,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      child: title!,
                    ),
                  ),
                if (subtitle != null)
                  DefaultTextStyle(
                    style: theme.textTheme.caption.copyWith(
                      color: _subtitleInk(context, theme),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    child: subtitle!,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Keeps the control subtree mounted as the background appears and disappears.
class _GlassControls extends StatelessWidget {
  const _GlassControls({
    this.backgroundInset,
    required this.progress,
    required this.child,
    required this.settings,
    required this.categories,
    required this.backdropKey,
  });

  final double progress;
  final Widget child;
  final bool settings;
  final bool categories;
  final BackdropKey? backdropKey;
  final EdgeInsetsGeometry? backgroundInset;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    // The S25 applies 10% white over a darkened blur in Messages. Flutter's
    // Gaussian filter has no brightness curve, so attenuate the backdrop
    // before adding the highlight. This also keeps passing text subdued.
    final tint = switch ((categories, theme.blurEnabled, theme.isDark)) {
      (false, _, _) => theme.colorScheme.blurTint,
      (true, false, true) => CategoryToolbar.dark,
      (true, false, false) => CategoryToolbar.light,
      (true, true, true) => Color.alphaBlend(
        const Color(0x1AFFFFFF),
        const Color(0xBF0C0C0E),
      ),
      (true, true, false) => const Color(0xBFFCFCFF),
    };
    // The S25 Settings button changes by only a few levels of brightness
    // over text. Resolve its tint against the page once. Adding a backdrop
    // filter as the drag begins costs 2–4 display frames on the device.
    final fill = settings && theme.blurEnabled
        ? Color.alphaBlend(tint, theme.colorScheme.background)
        : tint;
    // Starting the first backdrop pass as a header pins dropped up to
    // two frames on a 120 Hz S25. On an opaque page, keep the same pass
    // while expanded and cover it with the original page background.
    // A transparent page must still show its real backdrop unfiltered.
    final keepFilter =
        categories && theme.blurEnabled && theme.colorScheme.background.a == 1;
    final inset =
        backgroundInset?.resolve(Directionality.of(context)) ??
        EdgeInsets.all(settings ? 1 : 0);
    return Stack(
      alignment: Alignment.center,
      children: [
        if (progress > 0 || keepFilter)
          Positioned.fill(
            left: inset.left,
            right: inset.right,
            top: inset.top,
            bottom: inset.bottom,
            child: IgnorePointer(
              child: Opacity(
                opacity: theme.blurEnabled ? 1 : progress,
                child: OneUiBlurSurface(
                  backdropGroupKey: backdropKey,
                  shape: const StadiumBorder(),
                  // Fade the category tint with one fixed blur radius.
                  sigma: settings
                      ? 0
                      : categories
                      ? OneUiBlur.sigma
                      : OneUiBlur.subtleSigma * progress,
                  color: fill.withValues(alpha: fill.a * progress),
                  shadows: settings || categories
                      ? [
                          BoxShadow(
                            color: OneUiColors.black.withValues(
                              alpha: .09 * progress,
                            ),
                            blurRadius: 8,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                  child: progress == 0
                      ? ColoredBox(
                          color: theme.colorScheme.background,
                          child: const SizedBox.expand(),
                        )
                      : const SizedBox.expand(),
                ),
              ),
            ),
          ),
        child,
      ],
    );
  }
}

class _FadedContent extends StatelessWidget {
  const _FadedContent({required this.opacity, required this.child});

  final double opacity;
  final Widget child;

  bool get _hidden => opacity <= 0;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: _hidden,
    child: ExcludeFocus(
      excluding: _hidden,
      child: ExcludeSemantics(
        excluding: _hidden,
        child: Opacity(opacity: _unit(opacity), child: child),
      ),
    ),
  );
}
