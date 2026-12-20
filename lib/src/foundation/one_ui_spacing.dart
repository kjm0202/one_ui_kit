import 'package:flutter/widgets.dart';

/// Layout dimensions in logical pixels.
abstract final class OneUiSpacing {
  /// 4 logical pixels for closely related marks.
  static const double xxs = 4;

  /// 8 logical pixels between an icon and a short label.
  static const double xs = 8;

  /// 12 logical pixels for compact content padding.
  static const double sm = 12;

  /// 16 logical pixels for standard content insets.
  static const double md = 16;

  /// 20 logical pixels for card content.
  static const double lg = 20;

  /// 24 logical pixels for roomy panel padding.
  static const double xl = 24;

  /// 32 logical pixels between major content sections.
  static const double xxl = 32;

  /// Default horizontal gutter on either side of a page.
  static const double pageHorizontal = 16;

  /// Vertical gap between adjacent groups of content.
  static const double sectionGap = 16;

  /// Default row height before text or custom content needs more space.
  static const double listTileMinHeight = 56;

  /// Standard height of the compact toolbar before system insets.
  static const double topBarHeight = 56;

  /// SESL extended app bar title horizontal padding.
  static const double appBarExtendedTitlePadding = 24;

  /// Vertical gap between the expanded title and subtitle.
  static const double appBarExtendedTitleSubtitleGap = 4;

  /// Base SESL navigation bar height, separate from bottom bar modes.
  static const double navigationBarHeight = 48;

  /// Fixed bottom bar height when the destinations have icons only.
  static const double navigationIconOnlyModeHeight = 56;

  /// Fixed bottom bar height when the destinations have icons and labels.
  static const double navigationIconModeHeight = 60;

  /// Nominal size of a bottom navigation glyph.
  static const double navigationIconSize = 24;

  /// Corner radius of a floating pane surface.
  static const double floatingPaneRadius = 26;

  /// Maximum height of a scrolling dropdown before viewport constraints.
  static const double menuPopupMaxHeight = 464;

  /// Default inset for native list separators.
  static const double listDividerInset = 10;

  /// Settings separators use the wider inset from a 251 dp window onward.
  static double listDividerInsetOf(BuildContext context) =>
      (MediaQuery.maybeSizeOf(context)?.width ?? double.infinity) >= 251
      ? 16
      : listDividerInset;

  /// Resolves the separator in physical pixels and returns its logical size.
  ///
  /// For a trailing switch, set [split] to use the vertical separator.
  /// Settings rows set [settings] because their APK supplies only default
  /// and 480 dpi values. The common layout also supplies a 320 dpi value.
  /// Between available densities Android picks the higher one.
  static double listDividerThicknessOf(
    BuildContext context, {
    bool split = false,
    bool settings = false,
  }) {
    final density = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    final dpi = (density * 160).round();
    final standardDpi = settings ? 160 : 320;
    final pixels = dpi <= standardDpi ? 1 : (split ? 2 : 3);
    return pixels / density;
  }

  /// SESL fading edge dimensions in logical pixels.
  static const double fadingEdgeBottomHeight = 40;

  /// Extra bottom inset paired with the default fading edge.
  static const double fadingEdgeBottomPadding = 18;

  /// Height of the extended bottom fading edge.
  static const double fadingEdgeExtraBottomHeight = 120;

  /// Height of the extended top fading edge.
  static const double fadingEdgeExtraTopHeight = 116;

  /// Height of the lower fade when content extends under the navigation bar.
  static const double fadingEdgeOnNaviBarBottomHeight = 92;

  /// Height of the lower navigation fade when the taskbar is present.
  static const double fadingEdgeOnNaviBarBottomHeightWithTaskBar = 100;

  /// Height of the extended fade over the lower navigation area.
  static const double fadingEdgeOnNaviBarExtraBottomHeight = 154;

  /// Height of the extended fade over the top status area.
  static const double fadingEdgeOnStatusBarExtraTopHeight = 148;

  /// Height of the upper fade when content extends under the status bar.
  static const double fadingEdgeOnStatusBarTopHeight = 80;

  /// Height of the default top fading edge.
  static const double fadingEdgeTopHeight = 48;

  /// Height of the standalone enlarged header before it collapses.
  static const double enlargedHeaderHeight = 220;

  /// Maximum width of a floating navigation group including any dock.
  static const double floatingNavMaxWidth = 430;

  /// Height of the floating navigation surface.
  static const double floatingNavHeight = 56;

  /// Standard card content insets.
  static const EdgeInsets cardPadding = EdgeInsets.symmetric(
    horizontal: 20,
    vertical: 16,
  );
}

/// Width-based adaptive layout categories.
enum OneUiWindowSizeClass {
  /// Width below 600 logical pixels.
  compact,

  /// Width from 600 up to 840 logical pixels.
  medium,

  /// Width of at least 840 logical pixels.
  expanded,
}

/// Adaptive window width thresholds.
abstract final class OneUiBreakpoints {
  /// Exclusive upper bound of compact widths.
  static const double compactMaxWidth = 600;

  /// Exclusive upper bound of medium widths.
  static const double mediumMaxWidth = 840;

  /// Classifies the available window width reported by MediaQuery.
  static OneUiWindowSizeClass of(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < compactMaxWidth) return OneUiWindowSizeClass.compact;
    if (width < mediumMaxWidth) return OneUiWindowSizeClass.medium;
    return OneUiWindowSizeClass.expanded;
  }

  /// Whether the window is compact.
  static bool isCompact(BuildContext context) =>
      of(context) == OneUiWindowSizeClass.compact;

  /// Whether the window is medium.
  static bool isMedium(BuildContext context) =>
      of(context) == OneUiWindowSizeClass.medium;

  /// Whether the window is expanded.
  static bool isExpanded(BuildContext context) =>
      of(context) == OneUiWindowSizeClass.expanded;
}
