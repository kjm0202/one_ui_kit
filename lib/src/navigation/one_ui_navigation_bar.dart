import 'dart:math' as math;

import 'package:flutter/foundation.dart' show precisionErrorTolerance;
import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../foundation/pixel_aligned_label.dart';
import '../foundation/tooltip.dart';
import '../icons/icons.dart';
import 'navigation_item_keys.dart';
import 'tab_strip_scroll_controller.dart';

part 'one_ui_icon_tab_bar.dart';

const _tabIndicatorDuration = Duration(milliseconds: 300);
const _tabPressDuration = Duration(milliseconds: 250);
const _tabReleaseDuration = Duration(milliseconds: 350);

TweenSequence<double> _tabSelectionScale(double pressedScale) =>
    TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: pressedScale,
        ).chain(CurveTween(curve: OneUiMotion.standard)),
        weight: _tabPressDuration.inMilliseconds.toDouble(),
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: pressedScale,
          end: 1.0,
        ).chain(CurveTween(curve: OneUiMotion.standard)),
        weight: _tabReleaseDuration.inMilliseconds.toDouble(),
      ),
    ]);

// Keep the count at the icon's trailing corner, with SESL's 2/5dp inset.
// Clamp it to the slot when text scaling or a dock leaves less room.
class _CountPosition extends SingleChildLayoutDelegate {
  const _CountPosition(this.direction, this.inset);
  final TextDirection direction;
  final double inset;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final room = math.max(0.0, size.width - childSize.width);
    final start = (size.width / 2 + OneUiSpacing.navigationIconSize / 2 - inset)
        .clamp(0.0, room);
    return Offset(direction == TextDirection.ltr ? start : room - start, 0);
  }

  @override
  bool shouldRelayout(_CountPosition oldDelegate) =>
      direction != oldDelegate.direction || inset != oldDelegate.inset;
}

/// An icon and label representing a navigation destination.
@immutable
class OneUiNavigationDestination {
  /// Supplies either an [icon] or a custom [iconWidget].
  const OneUiNavigationDestination({
    this.icon,
    this.iconWidget,
    this.selectedIcon,
    this.selectedIconWidget,
    required this.label,
    this.badge,
    this.tooltip,
    this.semanticsLabel,
  }) : assert((icon == null) != (iconWidget == null)),
       assert(selectedIcon == null || selectedIconWidget == null);

  /// Default vector icon.
  final OneUiIconData? icon;

  /// Custom default icon.
  final Widget? iconWidget;

  /// Optional selected vector icon.
  final OneUiIconData? selectedIcon;

  /// Optional selected custom icon.
  final Widget? selectedIconWidget;

  /// Visible destination label.
  final String label;

  /// Optional badge displayed at the icon's trailing corner.
  /// Use [OneUiBadge.navigation] for the 9sp count and 999+ cap.
  final Widget? badge;

  /// Optional hover or long-press tooltip.
  final String? tooltip;

  /// Accessible label replacing [label].
  final String? semanticsLabel;

  Widget _withTooltip(BuildContext context, Widget item) => withSeslTooltip(
    context,
    tooltip: tooltip,
    semanticsTooltip: tooltip,
    child: item,
  );

  Widget _glyph(bool selected, Color color, double size) {
    final glyph =
        (selected ? selectedIconWidget : null) ??
        (selected && selectedIcon != null
            ? OneUiIcon(selectedIcon!)
            : iconWidget ?? OneUiIcon(icon!));
    return OneUiIconTheme.merge(
      data: OneUiIconThemeData(color: color, size: size),
      child: IconTheme.merge(
        data: IconThemeData(color: color, size: size),
        child: glyph,
      ),
    );
  }
}

/// Presentation of the in-app navigation bar.
enum OneUiNavigationBarStyle {
  /// Floating translucent pill.
  floating,

  /// Full-width solid bar, 60 dp with labels and 56 dp without.
  ///
  /// When the bar is at least 590 dp wide, the destinations
  /// occupy the middle three quarters of the bar.
  legacy,

  /// Floating tabs used by Galaxy Phone, Clock and Gallery on One UI 9.
  appTabs,
}

/// One UI in-app navigation with an animated selection and optional docked FAB.
///
/// The fixed-height bar limits label scaling to 1.3× and [OneUiBadge] text
/// to 1.2×. Each destination keeps its full accessibility name.
class OneUiNavigationBar extends StatelessWidget {
  /// Creates a controlled navigation bar with two to five destinations.
  const OneUiNavigationBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.style = OneUiNavigationBarStyle.floating,
    bool? showLabels,
    this.compact = false,
    this.showGradientOverflow = true,
    this.backgroundTint,
    this.unselectedColor,
    this.backdropGroupKey,
    this.floatingActionButton,
    this.fabIcon,
    this.onFabPressed,
    this.fabSemanticLabel,
  }) : showLabels = showLabels ?? !compact,
       _autoLabels = showLabels == null,
       assert(destinations.length >= 2 && destinations.length <= 5),
       assert(selectedIndex >= 0 && selectedIndex < destinations.length),
       assert(floatingActionButton == null || fabIcon == null),
       assert(onFabPressed == null || fabIcon != null);

  /// Available navigation destinations.
  final List<OneUiNavigationDestination> destinations;

  /// Index of the active destination.
  final int selectedIndex;

  /// Called when a destination is activated.
  final ValueChanged<int> onDestinationSelected;

  /// Floating, legacy or Galaxy app tabs appearance.
  final OneUiNavigationBarStyle style;

  /// Whether to render text beneath each icon. Defaults to `!compact`.
  ///
  /// Regular floating bars also hide labels on windows up to 400 × 442 dp
  /// unless explicitly set to true. Accessibility names remain available.
  final bool showLabels;
  final bool _autoLabels;

  /// Uses the smaller Mini floating bar.
  final bool compact;

  /// Paints a subtle background gradient behind the floating bar.
  final bool showGradientOverflow;

  /// Tint for a floating bar and its docked action. The default is resolved
  /// from the theme and style. Legacy navigation retains its opaque fill.
  final Color? backgroundTint;

  /// Optional foreground color for unselected destinations. When null, the
  /// style's default unselected color is used.
  final Color? unselectedColor;

  /// Optional backdrop shared with non-overlapping controls using
  /// [OneUiBlur.navigationSigma]. Paint all shared backgrounds first.
  /// The built-in dock and bar share a private key by default.
  final BackdropKey? backdropGroupKey;

  /// Custom docked action widget.
  final Widget? floatingActionButton;

  /// Vector icon for the built-in docked action.
  final OneUiIconData? fabIcon;

  /// Invoked by the built-in docked action.
  final VoidCallback? onFabPressed;

  /// Accessible name for the built-in docked action.
  final String? fabSemanticLabel;

  Widget _destination(
    BuildContext context,
    int index, {
    required bool labels,
    required TextScaler labelScaler,
    required double horizontalPadding,
    Animation<double>? selectionScale,
    Offset glyphOffset = Offset.zero,
  }) {
    final theme = OneUiTheme.of(context);
    final destination = destinations[index];
    final selected = selectedIndex == index;
    final appTabs = style == OneUiNavigationBarStyle.appTabs;
    // The S25 app tabs and floating labels both occupy
    // a 16 dp line. The Mini artwork has no label unless explicitly enabled.
    TextStyle labelStyle() => switch (style) {
      OneUiNavigationBarStyle.appTabs => theme.textTheme.labelSmall.copyWith(
        fontSize: 10,
        height: 16 / 10,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
      ),
      OneUiNavigationBarStyle.floating when compact =>
        theme.textTheme.labelSmall.copyWith(
          fontSize: 10,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      OneUiNavigationBarStyle.floating => theme.textTheme.caption.copyWith(
        fontSize: 10,
        height: 16 / 10,
      ),
      OneUiNavigationBarStyle.legacy => theme.textTheme.caption.copyWith(
        fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
      ),
    };
    final Color color;
    if (appTabs) {
      color = theme.isDark
          ? (selected
                ? OneUiColors.lightContainerBackground
                : unselectedColor ?? const Color(0xFFE9E9EC))
          : (selected
                ? OneUiColors.darkBackground
                : unselectedColor ?? const Color(0xFF252528));
    } else {
      color = selected || style == OneUiNavigationBarStyle.floating
          ? (selected
                ? theme.colorScheme.navSelected
                : unselectedColor ?? theme.colorScheme.navSelected)
          : unselectedColor ?? theme.colorScheme.nav;
    }
    Widget label() {
      final labelColor =
          this.style == OneUiNavigationBarStyle.legacy && !selected
          ? unselectedColor ??
                (theme.isDark
                    ? const Color(0xFFB7B7BB)
                    : const Color(0xFF636368))
          : color;
      final style = labelStyle().copyWith(color: labelColor);
      final text = Text(
        destination.label,
        textScaler: labelScaler,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: appTabs
            ? OneUiTheme.withDeviceContrast(
                context,
                style,
                text: destination.label,
                opacity: 1,
              )
            : style,
      );
      if (!appTabs) return text;
      // SESL centers a 16 dp line with 2 dp of bottom padding. Its baseline
      // sits one more physical pixel above Flutter's at the S25 density.
      return Transform.translate(
        offset: const Offset(0, -4 / 3),
        child: PixelAlignedLabel.center(child: text),
      );
    }

    Widget iconContent = destination._glyph(
      selected,
      color,
      OneUiSpacing.navigationIconSize,
    );
    if (selectionScale != null) {
      iconContent = ScaleTransition(
        scale: selected ? selectionScale : const AlwaysStoppedAnimation(1.0),
        child: iconContent,
      );
    }
    if (glyphOffset != Offset.zero) {
      iconContent = Transform.translate(
        offset: glyphOffset,
        child: iconContent,
      );
    }
    final badge = destination.badge;
    final number =
        badge is OneUiBadge &&
        badge.child == null &&
        (badge.count != null || badge.label != null);
    // Labeled main tabs inset the dot's leading edge by 1.5 dp and
    // lower it by the same amount. Android rounds each inset to pixels.
    final density = MediaQuery.devicePixelRatioOf(context);
    final dotInset = labels && badge is OneUiBadge && badge.dotSize == 6
        ? (1.5 * density).round() / density
        : 5 / 3;
    final content = Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                // The icon-only Clock row sits one physical pixel above the
                // pill center at 3×. Keep hit targets and dots stationary.
                ExcludeSemantics(
                  child: appTabs && !labels
                      ? Transform.translate(
                          offset: const Offset(0, -1 / 3),
                          child: iconContent,
                        )
                      : iconContent,
                ),
                if (!number && badge != null)
                  PositionedDirectional(
                    top: appTabs ? dotInset : -4,
                    end: appTabs ? dotInset - 6 : -8,
                    child: badge,
                  ),
              ],
            ),
            if (labels) ...[
              SizedBox(height: appTabs ? 1 : 2),
              Flexible(child: ExcludeSemantics(child: label())),
            ],
          ],
        ),
      ),
    );
    final item = OneUiTappable(
      pressScale: appTabs ? 1 : .96,
      pressedOverlay: appTabs ? const Color(0x00000000) : null,
      borderRadius: OneUiRadius.pillBorder,
      semanticsLabel: destination.semanticsLabel ?? destination.label,
      semanticsSelected: selected,
      onTap: () => onDestinationSelected(index),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          content,
          if (number)
            Positioned.fill(
              top: 3,
              child: CustomSingleChildLayout(
                delegate: _CountPosition(
                  Directionality.of(context),
                  destinations.length == 5 ? 2 : 5,
                ),
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.2,
                  child: FittedBox(fit: BoxFit.scaleDown, child: badge),
                ),
              ),
            ),
        ],
      ),
    );
    return destination._withTooltip(context, item);
  }

  @override
  Widget build(BuildContext context) {
    final colors = OneUiTheme.of(context).colorScheme;
    final appTabs = style == OneUiNavigationBarStyle.appTabs;
    final floating = style != OneUiNavigationBarStyle.legacy;
    final modern = floating && !appTabs && !compact;
    final window = MediaQuery.sizeOf(context);
    final small =
        modern &&
        (_autoLabels || !showLabels) &&
        window.width <= 400 &&
        window.height <= 442;
    final labels = showLabels && !small;
    // NavigationBarItemView limits both active and inactive one-line labels.
    final labelScaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: 1.3);
    final count = destinations.length;
    // SESL treats label padding, space around all items and selection paint
    // as separate dimensions. Small windows keep a 48 dp icon-only slot.
    final fiveLabels = count == 5 && labels;
    final itemPadding = !modern || small
        ? 0.0
        : fiveLabels
        ? 2.0
        : 4.0;
    final sidePadding = small
        ? 4.0
        : fiveLabels
        ? 10.0
        : 8.0;
    final highContrast = MediaQuery.highContrastOf(context);
    final light = colors.brightness == Brightness.light;
    final height = floating
        ? OneUiSpacing.floatingNavHeight
        : showLabels
        ? OneUiSpacing.navigationIconModeHeight
        : OneUiSpacing.navigationIconOnlyModeHeight;
    final reduceMotion = OneUiMotion.reduceMotionOf(context);
    final duration = reduceMotion ? Duration.zero : _tabIndicatorDuration;
    final keys = navigationItemKeys(
      [for (final item in destinations) item.label],
      distinguish: (index) {
        final item = destinations[index];
        return (item.semanticsLabel, item.icon ?? item.iconWidget?.key);
      },
    );
    Widget tabItems({
      Animation<double>? tint,
      Animation<double>? indicatorScale,
      Animation<double>? glyphScale,
    }) => LayoutBuilder(
      builder: (context, constraints) {
        final gap = appTabs
            ? math.min(8.0, constraints.maxWidth / (2 * destinations.length))
            : 0.0;
        final outset = modern && !small ? 8.0 : 0.0;
        final itemWidth = (constraints.maxWidth - gap * (count - 1)) / count;
        // A dock can leave a fractional number of pixels per tab. Divide the
        // available span at whole pixels, keeping the last edge flush. Use
        // the same bounds for the selection and its interactive destination.
        final density = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
        double edge(int i) {
          final offset = i * itemWidth;
          if (i == destinations.length) return offset;
          return (offset * density + precisionErrorTolerance).floor() / density;
        }

        double tabWidth(int i) => edge(i + 1) - edge(i);

        // Interpolate the two edges of the same slots used for hit testing.
        // Relayout and direction changes do not restart the slide.
        double animatedEdge(double position) {
          if (!modern) return itemWidth * position;
          final i = position.floor();
          if (i >= count) return constraints.maxWidth;
          return edge(i) + (position - i) * tabWidth(i);
        }

        // A docked action can leave an odd number of pixels in a tab. Round
        // the icon's leading and top insets as in the Samsung Health bar,
        // without shifting the label, selection background or hit target.
        Offset glyphOffset(int i) {
          if (!appTabs ||
              !showLabels ||
              fabIcon == null ||
              !constraints.hasBoundedHeight) {
            return Offset.zero;
          }
          final line = labelScaler.scale(10) * 1.6;
          final x = (tabWidth(i) - 24) * density / 2;
          final y =
              math.max(0.0, constraints.maxHeight - 25 - line) * density / 2;
          final dx = (x + precisionErrorTolerance).floor() - x;
          final dy = (y - precisionErrorTolerance).ceil() - y;
          return Offset(
                Directionality.of(context) == TextDirection.ltr ? dx : -dx,
                dy,
              ) /
              density;
        }

        Widget slot(int i) {
          final child = _destination(
            context,
            i,
            labels: labels,
            labelScaler: labelScaler,
            horizontalPadding: itemPadding,
            selectionScale: glyphScale,
            glyphOffset: glyphOffset(i),
          );
          return appTabs || modern
              ? SizedBox(key: keys[i], width: tabWidth(i), child: child)
              : Expanded(key: keys[i], child: child);
        }

        return Stack(
          clipBehavior: appTabs || modern ? Clip.none : Clip.hardEdge,
          children: [
            if (appTabs)
              PositionedDirectional(
                start: edge(selectedIndex) + (selectedIndex - 1) * gap,
                width: tabWidth(selectedIndex) + gap * 2,
                top: 0,
                bottom: 0,
                child: IgnorePointer(
                  key: const ValueKey('one-ui-navigation-indicator'),
                  child: ScaleTransition(
                    scale: indicatorScale!,
                    child: AnimatedBuilder(
                      animation: tint!,
                      builder: (context, _) {
                        const baseOpacity = 26 / 255;
                        return DecoratedBox(
                          decoration: BoxDecoration(
                            color:
                                (light ? OneUiColors.black : OneUiColors.white)
                                    .withValues(
                                      alpha: baseOpacity + tint.value * .098,
                                    ),
                            borderRadius: OneUiRadius.pillBorder,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              )
            else if (floating)
              TweenAnimationBuilder<double>(
                key: ValueKey(duration),
                tween: Tween(end: selectedIndex.toDouble()),
                duration: duration,
                curve: OneUiMotion.standard,
                builder: (context, index, child) {
                  // A destination can disappear during an active transition.
                  final position = index.clamp(0.0, count - 1.0);
                  final start = animatedEdge(position);
                  return PositionedDirectional(
                    start: start - outset,
                    width: animatedEdge(position + 1) - start + 2 * outset,
                    top: 0,
                    bottom: 0,
                    child: child!,
                  );
                },
                child: IgnorePointer(
                  key: const ValueKey('one-ui-navigation-indicator'),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: light
                          ? const Color(0xCCF8F9F8)
                          : colors.foreground.withValues(
                              alpha: modern ? .7 : .8,
                            ),
                      borderRadius: OneUiRadius.pillBorder,
                    ),
                  ),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < count; i++) ...[
                  if (i > 0 && appTabs) SizedBox(width: gap),
                  slot(i),
                ],
              ],
            ),
          ],
        );
      },
    );
    Widget items = appTabs
        ? _AppTabSelectionMotion(
            selectedIndex: selectedIndex,
            reduceMotion: reduceMotion,
            scaleSelection: !showLabels,
            builder: tabItems,
          )
        : tabItems();
    if (!floating) {
      return ColoredBox(
        color: light ? OneUiColors.lightBackground : OneUiColors.darkBackground,
        child: SizedBox(
          height: height,
          // BottomNavigationMenuView reads the width proportion at
          // construction, then replaces it using its measured width.
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.hasBoundedWidth
                  ? constraints.maxWidth
                  : window.width;
              final density = MediaQuery.devicePixelRatioOf(context);
              final menuWidth = width < 590
                  ? width
                  : (width * density * .75).floor() / density;
              return Center(
                child: SizedBox(width: menuWidth, child: items),
              );
            },
          ),
        ),
      );
    }
    final tint =
        backgroundTint ??
        (light
            ? OneUiColors.lightNavigationBlur
            : OneUiColors.darkNavigationBlur);
    final fallback = backgroundTint == null
        ? (light ? OneUiColors.lightForeground : OneUiColors.darkForeground)
              .withValues(alpha: highContrast ? 1 : .9)
        : null;
    final shadows = OneUiElevation.medium.shadowsFor(colors.brightness);
    // The built-in dock and bar never overlap, even at compact widths. Keep
    // custom actions and other bars independent of this backdrop.
    final groupKey =
        backdropGroupKey ??
        (fabIcon != null && floatingActionButton == null
            ? BackdropKey()
            : null);
    items = OneUiBlurSurface(
      backdropGroupKey: groupKey,
      height: height,
      // The native floating navigation drawable uses a 999dp pill radius;
      // the 26dp floating-pane token describes a separate surface.
      shape: const StadiumBorder(),
      borderRadius: OneUiRadius.pillBorder,
      padding: appTabs
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 4)
          : compact
          ? const EdgeInsets.symmetric(horizontal: 6, vertical: 4)
          : EdgeInsets.symmetric(horizontal: sidePadding, vertical: 4),
      enableBlur: highContrast ? false : null,
      sigma: OneUiBlur.navigationSigma,
      shadows: shadows,
      color: tint,
      fallbackColor: fallback,
      child: items,
    );
    final fabSize = appTabs ? height : 54.0;
    final fabGap = appTabs ? 5.0 : 10.0;
    final fab =
        floatingActionButton ??
        (fabIcon == null
            ? null
            : OneUiBlurSurface(
                backdropGroupKey: groupKey,
                width: fabSize,
                height: fabSize,
                shape: const StadiumBorder(),
                enableBlur: highContrast ? false : null,
                sigma: OneUiBlur.navigationSigma,
                color: tint,
                fallbackColor: fallback,
                shadows: shadows,
                child: OneUiTappable(
                  borderRadius: OneUiRadius.pillBorder,
                  semanticsLabel: fabSemanticLabel ?? 'Action',
                  onTap: onFabPressed,
                  child: Center(
                    child: OneUiIcon(
                      fabIcon!,
                      size: OneUiSpacing.navigationIconSize,
                    ),
                  ),
                ),
              ));
    // Both sesl_navigation_bar_floating_* and sesl_tablayout_maintab_
    // floating_* distinguish two tabs from three or more.
    final minContentWidth = switch ((labels, count == 2 && !small)) {
      (true, true) => 86.0,
      (true, false) => 64.0,
      (false, true) => 62.0,
      (false, false) => 48.0,
    };
    final barWidth = appTabs
        ? count * minContentWidth + (count - 1) * 8 + 24
        : compact
        ? count * 50.0 + 12
        : count * (minContentWidth + 2 * itemPadding) + 2 * sidePadding;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: showGradientOverflow
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  colors.background.withValues(alpha: 0),
                  colors.background.withValues(alpha: colors.background.a * .9),
                ],
              )
            : null,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 12,
            vertical: math.min(
              appTabs ? 8 : (85 - height) / 2,
              math.max(0, (constraints.maxHeight - height) / 2),
            ),
          ),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: math.min(
                  OneUiSpacing.floatingNavMaxWidth,
                  barWidth + (fab == null ? 0 : fabSize + fabGap),
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) => Row(
                  children: [
                    Expanded(child: items),
                    if (fab != null) ...[
                      SizedBox(
                        width: math.min(fabGap, constraints.maxWidth / 4),
                      ),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: constraints.maxWidth / 2,
                        ),
                        child: fab,
                      ),
                    ],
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

class _AppTabSelectionMotion extends StatefulWidget {
  const _AppTabSelectionMotion({
    required this.selectedIndex,
    required this.reduceMotion,
    required this.scaleSelection,
    required this.builder,
  });

  final int selectedIndex;
  final bool reduceMotion;
  final bool scaleSelection;
  final Widget Function({
    Animation<double>? tint,
    Animation<double>? indicatorScale,
    Animation<double>? glyphScale,
  })
  builder;

  @override
  State<_AppTabSelectionMotion> createState() => _AppTabSelectionMotionState();
}

class _AppTabSelectionMotionState extends State<_AppTabSelectionMotion>
    with SingleTickerProviderStateMixin {
  // SeslTabRoundRectIndicator: 100ms linear alpha during the 250ms
  // press phase, followed by the 350ms standard release.
  static final _opacity = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 100),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 150),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 0.0,
      ).chain(CurveTween(curve: OneUiMotion.standard)),
      weight: 350,
    ),
  ]);
  static final _indicatorScale = _tabSelectionScale(.974);
  static final _glyphScale = _tabSelectionScale(.976);
  static const _restingScale = AlwaysStoppedAnimation(1.0);

  late final _controller = AnimationController(
    duration: _tabPressDuration + _tabReleaseDuration,
    value: 1,
    vsync: this,
  );
  late final _tintAnimation = _controller.drive(_opacity);
  late final _indicatorScaleAnimation = _controller.drive(_indicatorScale);
  late final _glyphScaleAnimation = _controller.drive(_glyphScale);

  @override
  void didUpdateWidget(_AppTabSelectionMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion) {
      _controller.value = 1;
    } else if (widget.selectedIndex != oldWidget.selectedIndex) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(
    tint: _tintAnimation,
    indicatorScale: widget.scaleSelection
        ? _indicatorScaleAnimation
        : _restingScale,
    glyphScale: widget.scaleSelection ? _glyphScaleAnimation : null,
  );
}
