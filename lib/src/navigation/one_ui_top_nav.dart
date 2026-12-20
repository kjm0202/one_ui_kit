import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/one_ui_icon.dart';
import '../icons/one_ui_icon_data.dart';
import 'category_toolbar.dart';
import 'one_ui_tab_view.dart';
import 'navigation_item_keys.dart';
import 'tab_strip_scroll_controller.dart';

/// Visual treatment of the selected top navigation tab.
enum OneUiTopNavDesign {
  /// Rounded, filled selection on a pill-shaped track.
  pill,

  /// A line underneath the selected label.
  underline,

  /// Compact category tabs with a filled selection on a transparent track.
  /// In a collapsing toolbar, overflowing labels fade into the rounded ends.
  category,
}

/// A controlled horizontal tab bar with an animated selection indicator.
class OneUiTopNavBar extends StatelessWidget {
  /// Creates a scrollable or equal-width top navigation bar.
  const OneUiTopNavBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
    this.icons,
    this.badges,
    this.pageController,
    this.design = OneUiTopNavDesign.pill,
    this.scrollable = true,
    this.padding = EdgeInsets.zero,
  }) : assert(selectedIndex >= 0);

  /// Tab labels in reading order.
  final List<String> tabs;

  /// Optional leading icon for each tab; an empty label makes an icon-only tab.
  final List<OneUiIconData?>? icons;

  /// Optional trailing badges, one entry per tab. A null entry leaves the
  /// label and its hit area unchanged, as does showing or removing a badge.
  final List<Widget?>? badges;

  /// Index of the currently selected tab.
  final int selectedIndex;

  /// Called when the user activates a tab; the parent owns selection.
  final ValueChanged<int> onSelected;

  /// A page controller shared with [OneUiTabView] for swipe-linked movement.
  final PageController? pageController;

  /// Appearance of the track and its selection indicator.
  final OneUiTopNavDesign design;

  /// Whether tabs can scroll horizontally rather than share available width.
  final bool scrollable;

  /// Insets outside the navigation track.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: _TabStrip(
      tabs: tabs,
      selectedIndex: selectedIndex,
      onSelected: onSelected,
      icons: icons,
      badges: badges,
      pageController: pageController,
      fit: !scrollable,
      kind: switch (design) {
        OneUiTopNavDesign.pill => _TabKind.pill,
        OneUiTopNavDesign.underline => _TabKind.underline,
        OneUiTopNavDesign.category => _TabKind.category,
      },
    ),
  );
}

/// An outlined segmented tab group with a sliding selected pill.
class OneUiConnectedTab extends StatelessWidget {
  /// Creates connected tabs with optional leading icons.
  const OneUiConnectedTab({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
    this.icons,
    this.expanded = true,
  }) : assert(selectedIndex >= 0);

  /// Tab labels in reading order.
  final List<String> tabs;

  /// Index of the currently selected tab.
  final int selectedIndex;

  /// Called when the user activates a tab; the parent owns selection.
  final ValueChanged<int> onSelected;

  /// Optional leading icon for each tab; null entries omit the icon.
  final List<OneUiIconData?>? icons;

  /// Whether the group shares available width equally between its tabs.
  final bool expanded;

  @override
  Widget build(BuildContext context) => _TabStrip(
    tabs: tabs,
    selectedIndex: selectedIndex,
    onSelected: onSelected,
    icons: icons,
    fit: expanded,
    kind: _TabKind.connected,
  );
}

enum _TabKind { pill, underline, connected, category }

class _TabStrip extends StatefulWidget {
  const _TabStrip({
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
    required this.fit,
    required this.kind,
    this.icons,
    this.badges,
    this.pageController,
  });

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool fit;
  final _TabKind kind;
  final List<OneUiIconData?>? icons;
  final List<Widget?>? badges;
  final PageController? pageController;

  @override
  State<_TabStrip> createState() => _TabStripState();
}

class _TabStripState extends State<_TabStrip> {
  final _scrollController = TabStripScrollController();
  // Keep the moving indicator and focused tab when overflow adds a viewport.
  final _trackKey = GlobalKey();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Widget _selectionIndicator({
    required int index,
    required List<double> offsets,
    required List<double> widths,
    required bool underline,
    required Duration duration,
    required Decoration decoration,
    required double? scrollViewport,
    required double inset,
  }) {
    final child = DecoratedBox(
      key: const ValueKey('one-ui-top-nav-indicator'),
      decoration: decoration,
    );
    Widget positionIndicator(
      BuildContext context,
      double page,
      Widget? child, {
      bool followPage = false,
    }) {
      final position = page.clamp(0.0, (widths.length - 1).toDouble());
      final current = position.floor();
      final next = position.ceil();
      final progress = position - current;
      final start =
          offsets[current] + (offsets[next] - offsets[current]) * progress;
      final width =
          widths[current] + (widths[next] - widths[current]) * progress;
      if (followPage && scrollViewport != null) {
        _scrollController.reveal(
          start + inset,
          start + width + inset,
          scrollViewport,
          Duration.zero,
        );
      }
      return PositionedDirectional(
        start: start,
        width: width,
        top: underline ? null : 0,
        bottom: 0,
        height: underline ? 2 : null,
        child: child!,
      );
    }

    final pageController = widget.pageController;
    if (pageController == null) {
      return TweenAnimationBuilder<double>(
        key: ValueKey(duration),
        tween: Tween(end: index.toDouble()),
        duration: duration,
        curve: OneUiMotion.standard,
        builder: positionIndicator,
        child: child,
      );
    }

    return AnimatedBuilder(
      animation: pageController,
      child: child,
      builder: (context, child) {
        final page =
            pageController.positions.length == 1 &&
                pageController.position.hasContentDimensions
            ? pageController.page
            : null;
        return positionIndicator(
          context,
          page ?? index.toDouble(),
          child,
          followPage: true,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tabs.isEmpty) {
      _scrollController.clearReveal();
      return const SizedBox.shrink();
    }
    assert(widget.selectedIndex < widget.tabs.length);
    assert(widget.icons == null || widget.icons!.length == widget.tabs.length);
    assert(
      widget.badges == null || widget.badges!.length == widget.tabs.length,
    );
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final duration = OneUiMotion.resolveDuration(
      context,
      const Duration(milliseconds: 300),
    );
    final connected = widget.kind == _TabKind.connected;
    final underline = widget.kind == _TabKind.underline;
    final category = widget.kind == _TabKind.category;
    final edgeColor = category && !MediaQuery.highContrastOf(context)
        ? CategoryToolbar.edgeColorOf(context)
        : null;
    // Category tabs use a 40dp pill inside a 48dp toolbar strip.
    final (corner, inset, minWidth, minHeight) = switch (widget.kind) {
      _TabKind.category => (20.0, 4.0, 56.0, 40.0),
      _TabKind.connected => (26.0, 2.0, 48.0, 31.0),
      _TabKind.pill || _TabKind.underline => (39.0, 0.0, 64.0, 46.0),
    };
    final radius = BorderRadius.circular(corner);
    final horizontalPadding = connected || category ? 12.0 : 8.0;
    final baseStyle = theme.textTheme.labelLarge.copyWith(
      fontSize: 15,
      fontWeight: connected ? FontWeight.w500 : FontWeight.w400,
      height: connected ? 20 / 15 : null,
    );
    final selectedStyle = connected
        ? baseStyle
        : baseStyle.copyWith(fontWeight: FontWeight.w600);
    final tuneCategory =
        category &&
        !MediaQuery.highContrastOf(context) &&
        baseStyle.fontVariations == null &&
        (baseStyle.letterSpacing ?? 0) == 0;
    bool adjustHangul(String value) =>
        tuneCategory &&
        OneUiTypography.usesNarrowHangul(baseStyle, text: value);
    TextStyle spacedStyle(String label, TextStyle style) =>
        theme.isDark && adjustHangul(label)
        ? style.copyWith(letterSpacing: 1 / 12)
        : style;
    final keys = navigationItemKeys(
      widget.tabs,
      distinguish: (index) => widget.icons?[index],
    );
    final naturalWidths = <double>[
      for (var i = 0; i < widget.tabs.length; i++)
        math.max(
          minWidth,
          _labelWidth(
                context,
                widget.tabs[i],
                spacedStyle(widget.tabs[i], selectedStyle),
              ) +
              horizontalPadding * 2 +
              (widget.icons?[i] == null
                  ? 0
                  : widget.tabs[i].isEmpty
                  ? 19
                  : 23),
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final bounded = constraints.hasBoundedWidth;
        final viewport = constraints.maxWidth;
        final fit = widget.fit && bounded;
        final widths = fit
            ? List<double>.filled(
                widget.tabs.length,
                math.max(0, viewport - inset * 2) / widget.tabs.length,
              )
            : bounded
            ? [
                for (final width in naturalWidths)
                  math.min(width, math.max(0.0, viewport - inset * 2)),
              ]
            : naturalWidths;
        final offsets = <double>[0];
        for (final width in widths) {
          offsets.add(offsets.last + width);
        }
        final contentWidth = offsets.last + inset * 2;
        final index = widget.selectedIndex.clamp(0, widget.tabs.length - 1);
        final overflow = bounded && contentWidth > viewport + 0.001;
        if (overflow) {
          if (widget.pageController == null) {
            // Keep the selected tab out of the edge fade, including when a
            // label almost fills the available viewport.
            final margin = edgeColor == null
                ? 0.0
                : math.min(
                    CategoryEdgePainter.extent(viewport),
                    (viewport - widths[index]) / 2,
                  );
            _scrollController.reveal(
              offsets[index] + inset - margin,
              offsets[index + 1] + inset + margin,
              viewport,
              duration,
            );
          }
        } else {
          _scrollController.clearReveal();
        }

        final (
          indicatorColor,
          selectedColor,
          unselectedColor,
        ) = switch (widget.kind) {
          _TabKind.category when theme.isDark => const (
            Color(0xFF2D2D30),
            Color(0xFFFAFAFF),
            Color(0xFFA8A9A9),
          ),
          _TabKind.category => const (
            Color(0xFFE4E4E7),
            OneUiColors.darkBackground,
            Color(0xFF858585),
          ),
          _TabKind.connected => (
            colors.primary.withValues(alpha: 0.14),
            colors.primary,
            colors.nav,
          ),
          _TabKind.underline => (colors.primary, colors.primary, colors.nav),
          _TabKind.pill => (
            theme.isDark ? colors.foreground : colors.component,
            colors.navSelected,
            colors.nav,
          ),
        };

        TextStyle labelStyle(int i) {
          final selected = i == index;
          final value = widget.tabs[i];
          final style = spacedStyle(
            value,
            selected ? selectedStyle : baseStyle,
          ).copyWith(color: selected ? selectedColor : unselectedColor);
          if (!selected || !adjustHangul(value)) return style;
          return OneUiTheme.withDeviceContrast(
            context,
            style,
            text: value,
            opacity: .9,
          );
        }

        Widget label(String value) {
          final text = Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          );
          // Align the Hangul ink to the S25 subtab without moving the hit box.
          if (adjustHangul(value)) {
            return Transform.translate(
              offset: const Offset(1 / 3, 2 / 3),
              child: text,
            );
          }
          return text;
        }

        final Widget track = Padding(
          key: _trackKey,
          padding: EdgeInsets.all(inset),
          child: Stack(
            children: [
              _selectionIndicator(
                index: index,
                offsets: offsets,
                widths: widths,
                underline: underline,
                duration: duration,
                scrollViewport: overflow ? viewport : null,
                inset: inset,
                decoration: BoxDecoration(
                  color: indicatorColor,
                  borderRadius: underline ? BorderRadius.circular(1) : radius,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < widget.tabs.length; i++)
                    SizedBox(
                      key: keys[i],
                      width: widths[i],
                      child: OneUiTappable(
                        borderRadius: underline ? BorderRadius.zero : radius,
                        shape: widget.kind == _TabKind.pill
                            ? const StadiumBorder()
                            : null,
                        pressScale: 1,
                        semanticsLabel: widget.tabs[i].isNotEmpty
                            ? widget.tabs[i]
                            : widget.icons?[i]?.name ?? '',
                        semanticsSelected: i == index,
                        onTap: () => widget.onSelected(i),
                        child: ExcludeSemantics(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minHeight: minHeight),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: math.min(
                                  horizontalPadding,
                                  widths[i] / 4,
                                ),
                                vertical: connected || category ? 5 : 8,
                              ),
                              child: Center(
                                heightFactor: 1,
                                child: AnimatedDefaultTextStyle(
                                  key: ValueKey(duration),
                                  duration: duration,
                                  curve: OneUiMotion.standard,
                                  style: labelStyle(i),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (widget.icons?[i] != null &&
                                          (widths[i] >= 48 ||
                                              widget.tabs[i].isEmpty)) ...[
                                        Builder(
                                          builder: (context) => OneUiIcon(
                                            widget.icons![i]!,
                                            size: math.min(19.0, widths[i] / 2),
                                            color: DefaultTextStyle.of(context)
                                                .style
                                                .color,
                                          ),
                                        ),
                                        if (widget.tabs[i].isNotEmpty)
                                          const SizedBox(width: 4),
                                      ],
                                      if (widget.tabs[i].isNotEmpty)
                                        Flexible(child: label(widget.tabs[i])),
                                    ],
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
              if (widget.badges case final badges?)
                for (var i = 0; i < badges.length; i++)
                  if (badges[i] case final badge?)
                    PositionedDirectional(
                      start: offsets[i],
                      width: widths[i],
                      top: 0,
                      bottom: 0,
                      child: IgnorePointer(
                        child: Padding(
                          padding: EdgeInsetsDirectional.only(
                            end: math.min(4, widths[i] / 8),
                          ),
                          child: Align(
                            alignment: const AlignmentDirectional(1, -.32),
                            child: badge,
                          ),
                        ),
                      ),
                    ),
            ],
          ),
        );

        final surface = category
            ? track
            : underline
            ? DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: colors.divider)),
                ),
                child: track,
              )
            : connected
            ? DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: colors.primary, width: 2),
                  borderRadius: radius,
                ),
                child: track,
              )
            : DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.containerBackground,
                  borderRadius: radius,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1A000000),
                      blurRadius: 18,
                      offset: Offset(0, 5.7),
                    ),
                  ],
                ),
                child: track,
              );
        if (!overflow) {
          return Align(
            alignment: AlignmentDirectional.centerStart,
            heightFactor: 1,
            widthFactor: 1,
            child: surface,
          );
        }
        final scrollView = SingleChildScrollView(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          child: surface,
        );
        if (edgeColor == null) return scrollView;
        return ClipRRect(
          borderRadius: OneUiRadius.pillBorder,
          child: CustomPaint(
            foregroundPainter: CategoryEdgePainter(
              _scrollController,
              edgeColor,
            ),
            child: scrollView,
          ),
        );
      },
    );
  }
}

double _labelWidth(BuildContext context, String label, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: label, style: style),
    maxLines: 1,
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    locale: Localizations.maybeLocaleOf(context),
  )..layout();
  final width = painter.width.ceilToDouble();
  painter.dispose();
  return width;
}
