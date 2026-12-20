import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/one_ui_icon.dart';
import '../icons/one_ui_icon_data.dart';
import 'navigation_item_keys.dart';
import 'tab_strip_scroll_controller.dart';

/// Visual style of a sliding segmented navigation control.
enum OneUiSlideNavStyle {
  /// Compact rounded rectangle with a neutral selected segment.
  modern,

  /// Rounded capsule with an accent-filled selected segment.
  legacy,
}

/// A destination in a [OneUiSlideNav].
@immutable
class OneUiSlideNavItem {
  /// Creates a destination with an optional leading icon and accessible label.
  const OneUiSlideNavItem({
    required this.label,
    this.icon,
    this.semanticsLabel,
  });

  /// Visible destination label.
  final String label;

  /// Optional leading vector icon.
  final OneUiIconData? icon;

  /// Accessible label replacing [label] when provided.
  final String? semanticsLabel;
}

/// A controlled segmented navigation track that scrolls when space is limited.
class OneUiSlideNav extends StatelessWidget {
  /// Creates a modern or legacy sliding navigation control.
  const OneUiSlideNav({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.style = OneUiSlideNavStyle.modern,
  }) : assert(selectedIndex >= 0);

  /// Destinations in reading order.
  final List<OneUiSlideNavItem> items;

  /// Index of the selected destination.
  final int selectedIndex;

  /// Called when the user activates a destination.
  final ValueChanged<int> onSelected;

  /// Visual treatment of the track and selection.
  final OneUiSlideNavStyle style;

  @override
  Widget build(BuildContext context) => _SlideNavTrack(
    items: items,
    selectedIndex: selectedIndex,
    onSelected: onSelected,
    style: style,
  );
}

class _SlideNavTrack extends StatefulWidget {
  const _SlideNavTrack({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    required this.style,
  });

  final List<OneUiSlideNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final OneUiSlideNavStyle style;

  @override
  State<_SlideNavTrack> createState() => _SlideNavTrackState();
}

class _SlideNavTrackState extends State<_SlideNavTrack> {
  final _controller = TabStripScrollController();
  final _trackKey = GlobalKey();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      _controller.clearReveal();
      return const SizedBox.shrink();
    }
    assert(widget.selectedIndex < widget.items.length);
    final index = widget.selectedIndex.clamp(0, widget.items.length - 1);
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final modern = widget.style == OneUiSlideNavStyle.modern;
    final duration = OneUiMotion.resolveDuration(context, OneUiMotion.normal);
    final outerRadius = BorderRadius.circular(modern ? 12 : 30);
    final itemRadius = BorderRadius.circular(modern ? 8 : 30);
    final inset = modern ? 4.0 : 0.0;
    final style = theme.textTheme.subheading.copyWith(
      fontSize: 18,
      fontWeight: FontWeight.w400,
    );
    final selectedColor = modern ? colors.primary : colors.onPrimary;
    final indicatorColor = modern
        ? (theme.isDark ? colors.foreground : colors.component)
        : colors.primary;
    final surfaceColor = modern && theme.isDark
        ? colors.component
        : colors.containerBackground;
    final keys = navigationItemKeys(
      [for (final item in widget.items) item.label],
      distinguish: (index) {
        final item = widget.items[index];
        return (item.semanticsLabel, item.icon);
      },
    );
    var naturalWidth = 0.0;
    for (final item in widget.items) {
      final painter = TextPainter(
        text: TextSpan(text: item.label, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        locale: Localizations.maybeLocaleOf(context),
        maxLines: 1,
      )..layout();
      naturalWidth = math.max(
        naturalWidth,
        painter.width.ceilToDouble() + 66 + (item.icon == null ? 0 : 34),
      );
      painter.dispose();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = constraints.maxWidth;
        final available = math.max(0.0, viewport - inset * 2);
        final width = constraints.hasBoundedWidth
            ? math.max(
                math.min(naturalWidth, available),
                available / widget.items.length,
              )
            : naturalWidth;
        final contentWidth = width * widget.items.length + inset * 2;
        final overflow =
            constraints.hasBoundedWidth && contentWidth > viewport + 0.001;
        if (overflow) {
          _controller.reveal(
            index * width + inset,
            (index + 1) * width + inset,
            viewport,
            duration,
          );
        } else {
          _controller.clearReveal();
        }
        final horizontalPadding = math.min(
          33.0,
          width < naturalWidth ? width / 8 : width / 2,
        );
        final contentSpace = width - horizontalPadding * 2;
        final iconSize = math.min(24.0, contentSpace / 2);
        final iconGap = math.min(10.0, (contentSpace - iconSize) / 3);

        final track = Padding(
          key: _trackKey,
          padding: EdgeInsets.all(inset),
          child: Stack(
            children: [
              PositionedDirectional(
                start: 0,
                width: width,
                top: 0,
                bottom: 0,
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(duration),
                  tween: Tween(end: index.toDouble()),
                  duration: duration,
                  curve: OneUiMotion.standard,
                  builder: (context, page, child) => FractionalTranslation(
                    translation: Offset(
                      Directionality.of(context) == TextDirection.rtl
                          ? -page
                          : page,
                      0,
                    ),
                    child: child,
                  ),
                  child: AnimatedContainer(
                    key: const ValueKey('one-ui-slide-nav-indicator'),
                    duration: duration,
                    curve: OneUiMotion.standard,
                    decoration: BoxDecoration(
                      color: indicatorColor,
                      borderRadius: itemRadius,
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < widget.items.length; i++)
                    SizedBox(
                      key: keys[i],
                      width: width,
                      child: OneUiTappable(
                        onTap: () => widget.onSelected(i),
                        semanticsLabel:
                            widget.items[i].semanticsLabel ??
                            (widget.items[i].label.isNotEmpty
                                ? widget.items[i].label
                                : widget.items[i].icon?.name ?? ''),
                        semanticsSelected: i == index,
                        borderRadius: itemRadius,
                        shape: RoundedRectangleBorder(borderRadius: itemRadius),
                        pressScale: 1,
                        child: ExcludeSemantics(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: modern ? 44 : 60,
                            ),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: horizontalPadding,
                                vertical: modern ? 10 : 18,
                              ),
                              child: Center(
                                heightFactor: 1,
                                child: AnimatedDefaultTextStyle(
                                  key: ValueKey(duration),
                                  duration: duration,
                                  curve: OneUiMotion.standard,
                                  style: style.copyWith(
                                    color: i == index
                                        ? selectedColor
                                        : colors.onSurface,
                                  ),
                                  child: Builder(
                                    builder: (context) => Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (widget.items[i].icon != null)
                                          OneUiIcon(
                                            widget.items[i].icon!,
                                            size: iconSize,
                                            color: DefaultTextStyle.of(context)
                                                .style
                                                .color,
                                          ),
                                        if (widget
                                            .items[i]
                                            .label
                                            .isNotEmpty) ...[
                                          if (widget.items[i].icon != null)
                                            SizedBox(width: iconGap),
                                          Flexible(
                                            child: Text(
                                              widget.items[i].label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ],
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
              ),
            ],
          ),
        );
        final surface = Container(
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: outerRadius,
          ),
          child: track,
        );
        return overflow
            ? SingleChildScrollView(
                controller: _controller,
                scrollDirection: Axis.horizontal,
                child: surface,
              )
            : surface;
      },
    );
  }
}

/// A horizontally swipable navigation strip with a centered active label.
///
/// Selection is controlled by [selectedIndex]. A tap or completed swipe
/// requests a new index; if the parent declines it, the strip recenters on
/// the current selection.
class OneUiCarouselNav extends StatefulWidget {
  /// Creates a centered carousel with tap and swipe navigation.
  const OneUiCarouselNav({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.height = 48,
  }) : assert(selectedIndex >= 0),
       assert(height > 0 && height < double.infinity);

  /// Labels in reading order.
  final List<String> items;

  /// Index of the item to display in the center.
  final int selectedIndex;

  /// Called when a label is activated or a swipe selects another item.
  final ValueChanged<int> onSelected;

  /// Minimum height of the carousel viewport, which grows for scaled text.
  final double height;

  @override
  State<OneUiCarouselNav> createState() => _OneUiCarouselNavState();
}

class _OneUiCarouselNavState extends State<OneUiCarouselNav>
    with SingleTickerProviderStateMixin {
  late final AnimationController _page;
  bool _reduceMotion = false;
  double? _dragStartPage;
  int? _keyboardSelection;

  int get _index => widget.selectedIndex.clamp(0, widget.items.length - 1);

  @override
  void initState() {
    super.initState();
    _page = AnimationController.unbounded(
      vsync: this,
      value: widget.selectedIndex.toDouble(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = OneUiMotion.reduceMotionOf(context);
    if (_reduceMotion && _page.isAnimating && widget.items.isNotEmpty) {
      _page.value = _index.toDouble();
    }
  }

  @override
  void didUpdateWidget(OneUiCarouselNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex ||
        oldWidget.items.length != widget.items.length) {
      _dragStartPage = null;
      if (widget.items.isEmpty) {
        _page.value = 0;
      } else if (oldWidget.items.isEmpty || _keyboardSelection == _index) {
        _page.value = _index.toDouble();
      } else {
        final last = (widget.items.length - 1).toDouble();
        if (_page.value > last) _page.value = last;
        _moveToSelection();
      }
    }
  }

  void _moveToSelection() => _page.animateTo(
    _index.toDouble(),
    duration: _reduceMotion ? Duration.zero : OneUiMotion.normal,
    curve: OneUiMotion.standard,
  );

  void _cancelDrag() {
    if (_dragStartPage == null) return;
    _dragStartPage = null;
    _moveToSelection();
  }

  void _selectAdjacent(int direction, {int? from}) {
    final target = ((from ?? _index) + direction).clamp(
      0,
      widget.items.length - 1,
    );
    if (target != _index) widget.onSelected(target);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (event is KeyUpEvent ||
        (key != LogicalKeyboardKey.arrowLeft &&
            key != LogicalKeyboardKey.arrowRight)) {
      return KeyEventResult.ignored;
    }

    final rtl = Directionality.of(context) == TextDirection.rtl;
    final forward = (key == LogicalKeyboardKey.arrowRight) != rtl;
    final target = _index + (forward ? 1 : -1);
    if (target >= 0 && target < widget.items.length) {
      _keyboardSelection = target;
      widget.onSelected(target);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _keyboardSelection == target && _index != target) {
          _keyboardSelection = null;
        }
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    }
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();
    assert(widget.selectedIndex < widget.items.length);
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final direction = Directionality.of(context);
    final rtl = direction == TextDirection.rtl;
    final sign = rtl ? -1.0 : 1.0;
    final selectedColor =
        theme.isDark && colors.navSelected == OneUiColors.white
        ? const Color(0xFFD5D5D5)
        : colors.navSelected;
    final textScaler = MediaQuery.textScalerOf(context);
    final painter = TextPainter(
      text: TextSpan(
        text: ' ',
        style: theme.textTheme.heading.copyWith(
          fontSize: 23.4,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: direction,
      textScaler: textScaler,
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
    );
    const labelPadding = EdgeInsets.symmetric(vertical: 4);
    final height = math.max(
      widget.height,
      painter.preferredLineHeight + labelPadding.vertical,
    );
    painter.dispose();
    final keys = navigationItemKeys(widget.items);
    final radius = BorderRadius.circular(height / 2);
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.hasBoundedWidth
              ? constraints.maxWidth
              : 360.0;
          if (width <= 0) return const SizedBox.shrink();
          final previewFive = widget.items.length >= 5;
          final extent = math.min(
            width,
            previewFive
                ? (width / 5).clamp(78.0, 160.0)
                : (width / 3.4).clamp(96.0, 160.0),
          );
          final widthAllowance = previewFive
              ? math.min(16.0, (width - extent) / 2)
              : 0.0;

          Widget label(int index, double page) {
            final offset = (index - page) * extent;
            final emphasis = (1 - (index - page).abs()).clamp(0.0, 1.0);
            // Adjacent hit regions stay disjoint as their widths change.
            final labelWidth = extent + (emphasis * 2 - 1) * widthAllowance;
            final opacity = ((width - offset.abs() * 2) / labelWidth).clamp(
              0.0,
              1.0,
            );
            final visible = offset.abs() < width / 2;
            return PositionedDirectional(
              key: keys[index],
              start: (width - labelWidth) / 2 + offset,
              width: labelWidth,
              top: 0,
              bottom: 0,
              child: ExcludeSemantics(
                excluding: !visible,
                child: OneUiTappable(
                  enabled: visible,
                  onTap: () => widget.onSelected(index),
                  semanticsLabel: widget.items[index],
                  semanticsSelected: index == _index,
                  borderRadius: radius,
                  pressScale: 1,
                  child: Builder(
                    builder: (context) {
                      if (visible &&
                          _keyboardSelection == index &&
                          index == _index) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (context.mounted && _keyboardSelection == index) {
                            _keyboardSelection = null;
                            Focus.of(context).requestFocus();
                          }
                        });
                      }
                      return ExcludeSemantics(
                        child: Center(
                          key: ValueKey(index),
                          child: Opacity(
                            opacity: opacity,
                            child: Padding(
                              padding: labelPadding,
                              child: Text(
                                widget.items[index],
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.heading.copyWith(
                                  fontSize: 13.7 + 9.7 * emphasis,
                                  fontWeight: FontWeight.lerp(
                                    FontWeight.w400,
                                    FontWeight.w700,
                                    emphasis,
                                  ),
                                  color: Color.lerp(
                                    colors.secondary,
                                    selectedColor,
                                    emphasis,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          }

          return SizedBox(
            width: width,
            child: Semantics(
              container: true,
              onScrollLeft:
                  (rtl ? _index > 0 : _index < widget.items.length - 1)
                  ? () => _selectAdjacent(rtl ? -1 : 1)
                  : null,
              onScrollRight:
                  (rtl ? _index < widget.items.length - 1 : _index > 0)
                  ? () => _selectAdjacent(rtl ? 1 : -1)
                  : null,
              child: Focus(
                skipTraversal: true,
                canRequestFocus: false,
                onKeyEvent: _onKey,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onHorizontalDragStart: (_) {
                    _page.stop();
                    _dragStartPage = _page.value;
                  },
                  onHorizontalDragUpdate: (details) {
                    final start = _dragStartPage;
                    if (start == null) return;
                    _page.value =
                        (_page.value - details.delta.dx * sign / extent).clamp(
                          math.max(0.0, start - 1),
                          math.min(
                            (widget.items.length - 1).toDouble(),
                            start + 1,
                          ),
                        );
                  },
                  onHorizontalDragCancel: _cancelDrag,
                  onHorizontalDragEnd: (details) {
                    final start = _dragStartPage;
                    if (start == null) return;
                    final velocity = -(details.primaryVelocity ?? 0) * sign;
                    final distance = _page.value - start;
                    final direction = velocity.abs() > 300
                        ? velocity.sign.toInt()
                        : distance.abs() > 0.2
                        ? distance.sign.toInt()
                        : 0;
                    _cancelDrag();
                    if (direction != 0) {
                      _selectAdjacent(direction, from: start.round());
                    }
                  },
                  child: ClipRect(
                    child: AnimatedBuilder(
                      animation: _page,
                      builder: (context, _) {
                        final page = _page.value;
                        final first = math.max(
                          0,
                          (page - width / (2 * extent) - 0.5).floor(),
                        );
                        final last = math.min(
                          widget.items.length - 1,
                          (page + width / (2 * extent) + 0.5).ceil(),
                        );
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            for (var i = first; i <= last; i++) label(i, page),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Compact animated dots representing a controlled page selection.
class OneUiPageIndicator extends StatefulWidget {
  /// Creates a page indicator with optional interactive dots.
  const OneUiPageIndicator({
    super.key,
    required this.count,
    required this.currentIndex,
    this.onDotTapped,
    this.dotSize = 6,
    this.activeDotWidth = 6,
    this.spacing = 6,
    this.activeColor,
    this.inactiveColor,
    this.animationDuration = OneUiMotion.normal,
  }) : assert(count >= 0),
       assert(currentIndex >= 0 && (count == 0 || currentIndex < count)),
       assert(dotSize > 0 && dotSize < double.infinity),
       assert(activeDotWidth > 0 && activeDotWidth < double.infinity),
       assert(spacing >= 0 && spacing < double.infinity);

  /// Total number of pages.
  final int count;

  /// Index of the currently visible page.
  final int currentIndex;

  /// Optional callback invoked when a dot is activated.
  final ValueChanged<int>? onDotTapped;

  /// Diameter of inactive dots and height of all dots.
  final double dotSize;

  /// Width of the selected capsule.
  final double activeDotWidth;

  /// Horizontal gap between visible dots.
  final double spacing;

  /// Selected color; defaults to the theme on-surface color.
  final Color? activeColor;

  /// Unselected color; defaults to the theme on-surface color at 60% alpha.
  final Color? inactiveColor;

  /// Time for dot changes and automatic scrolling. Use zero for an immediate
  /// page change, as in the stopwatch carousel.
  final Duration animationDuration;

  @override
  State<OneUiPageIndicator> createState() => _OneUiPageIndicatorState();
}

class _OneUiPageIndicatorState extends State<OneUiPageIndicator> {
  final _controller = TabStripScrollController(keepScrollOffset: false);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.count;
    assert(!widget.animationDuration.isNegative);
    if (count == 0) {
      _controller.clearReveal();
      return const SizedBox.shrink();
    }
    final onDotTapped = widget.onDotTapped;
    final interactive = onDotTapped != null;
    final currentIndex = widget.currentIndex;
    final dotSize = widget.dotSize;
    final spacing = widget.spacing;
    final activeDotWidth = widget.activeDotWidth;
    final colors = OneUiTheme.of(context).colorScheme;
    final duration = OneUiMotion.resolveDuration(
      context,
      widget.animationDuration,
    );
    final selectedColor = widget.activeColor ?? colors.onSurface;
    final idleColor =
        widget.inactiveColor ?? colors.onSurface.withValues(alpha: 0.6);
    final radius = BorderRadius.circular(dotSize / 2);
    final korean = Localizations.maybeLocaleOf(context)?.languageCode == 'ko';

    String pageLabel(int i) =>
        korean ? '$count페이지 중 ${i + 1}페이지' : 'Page ${i + 1} of $count';

    Widget dot(int i) {
      final active = i == currentIndex;
      final visual = AnimatedContainer(
        key: ValueKey((i, duration)),
        duration: duration,
        curve: OneUiMotion.standard,
        width: active ? activeDotWidth : dotSize,
        height: dotSize,
        decoration: BoxDecoration(
          color: active ? selectedColor : idleColor,
          borderRadius: radius,
        ),
      );
      if (onDotTapped == null) return visual;
      return OneUiTappable(
        onTap: () => onDotTapped(i),
        semanticsLabel: pageLabel(i),
        semanticsSelected: active,
        borderRadius: radius,
        pressScale: 1,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: spacing / 2, vertical: 10),
          child: visual,
        ),
      );
    }

    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0 && !interactive) SizedBox(width: spacing),
          dot(i),
        ],
      ],
    );
    return Semantics(
      label: interactive ? null : pageLabel(currentIndex),
      child: ExcludeSemantics(
        excluding: !interactive,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final slot = dotSize + spacing;
            final selectedWidth = activeDotWidth + (interactive ? spacing : 0);
            final width = (count - 1) * slot + selectedWidth;
            final viewport = constraints.maxWidth;
            if (width > viewport) {
              final start = currentIndex * slot;
              final clipped = math.max(0.0, selectedWidth - viewport) / 2;
              _controller.reveal(
                start + clipped,
                start + selectedWidth - clipped,
                viewport,
                duration,
              );
            } else {
              _controller.clearReveal();
            }
            return SingleChildScrollView(
              controller: _controller,
              scrollDirection: Axis.horizontal,
              child: row,
            );
          },
        ),
      ),
    );
  }
}
