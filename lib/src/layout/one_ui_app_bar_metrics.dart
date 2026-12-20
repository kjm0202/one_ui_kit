import 'package:flutter/widgets.dart';

import '../app/one_ui_scaffold.dart';
import '../foundation/one_ui_spacing.dart';

/// Window-based dimensions for a One UI 9 collapsing app bar.
///
/// Use [topPadding] as part of the sliver's top inset, [toolbarHeight] as
/// its collapsed height, and [expandedHeight] as its expanded height.
/// Supply [collapseExtent] to the scroll physics.
@immutable
class OneUiAppBarMetrics {
  const OneUiAppBarMetrics._(
    this.toolbarHeight,
    this.topPadding,
    this.collapseExtent,
  );

  /// Resolves the full window before a OneUiScaffold consumes system insets.
  static OneUiAppBarMetrics of(BuildContext context) =>
      OneUiAppBarMetrics.fromWindow(
        height: MediaQuery.heightOf(context),
        devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
        viewPadding:
            OneUiScaffoldGeometry.maybeOf(context)?.viewPadding ??
            MediaQuery.viewPaddingOf(context),
      );

  /// Calculates the default SESL height, without app-specific extra content.
  ///
  /// [height] and [viewPadding] are logical pixels. Supply persistent system
  /// insets, excluding the software keyboard.
  factory OneUiAppBarMetrics.fromWindow({
    required double height,
    required double devicePixelRatio,
    EdgeInsets viewPadding = EdgeInsets.zero,
  }) {
    assert(height.isFinite && height >= 0);
    assert(devicePixelRatio.isFinite && devicePixelRatio > 0);
    assert(viewPadding.isNonNegative);
    // SeslAppBarHelper selects the proportion by full window height. The
    // toolbar resources have their own h442dp boundary, one dp later.
    final percent = switch (height) {
      < 441 => 0,
      < 545 => 59,
      < 580 => 51,
      < 616 => 48,
      < 655 => 44,
      < 700 => 41,
      < 750 => 38,
      < 780 => 36,
      < 830 => 34,
      < 960 => 32,
      < 1200 => 29,
      < 1400 => 25,
      < 1690 => 22,
      _ => 20,
    };
    final toolbar = height >= 442 ? 60.0 : OneUiSpacing.topBarHeight;
    final padding = height >= 442 ? 4.0 : 0.0;
    int px(double dp) => (dp * devicePixelRatio).round();
    final usable = px(height) - px(viewPadding.top) - px(viewPadding.bottom);
    // AppBarLayout truncates the expanded height in physical pixels.
    final expanded = (usable * percent ~/ 100) / devicePixelRatio;
    final travel = expanded - toolbar - padding;
    return OneUiAppBarMetrics._(toolbar, padding, travel > 0 ? travel : 0);
  }

  /// Compact control row, excluding [topPadding] and the status bar.
  final double toolbarHeight;

  /// Extra space above the controls, excluding the status bar.
  final double topPadding;

  /// Height lost on collapse. Short windows have a fixed toolbar.
  final double collapseExtent;

  /// Expanded sliver height, excluding [topPadding] and the status bar.
  double get expandedHeight => toolbarHeight + collapseExtent;
}
