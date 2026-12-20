import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _timerRefresh = OneUiIconData(
  name: 'ic_refresh_update_arrow_clockwise',
  paths: [
    'M11.995,1.65L14.823,4.478C15.116,4.771 15.116,5.246 14.823,5.539L11.995,8.367C11.702,8.66 11.227,8.66 10.934,8.367C10.641,8.074 10.641,7.599 10.934,7.306L12.491,5.75H12C8.272,5.75 5.25,8.772 5.25,12.5C5.25,16.228 8.272,19.25 12,19.25C15.728,19.25 18.75,16.228 18.75,12.5C18.75,11.101 18.325,9.804 17.598,8.727C17.366,8.384 17.456,7.918 17.8,7.686C18.143,7.454 18.609,7.544 18.841,7.888C19.731,9.205 20.25,10.793 20.25,12.5C20.25,17.056 16.556,20.75 12,20.75C7.444,20.75 3.75,17.056 3.75,12.5C3.75,7.944 7.444,4.25 12,4.25H12.474L10.934,2.71C10.641,2.417 10.641,1.942 10.934,1.65C11.227,1.357 11.702,1.357 11.995,1.65Z',
  ],
);

/// Clock's normal list menus share ActionMenuView dimensions. The icon size
/// comes from each drawable, independently of its action's clickable area.
List<PreferredSize> clockToolbarActions(
  BuildContext context, {
  required String addLabel,
  required VoidCallback? onAdd,
  required String moreLabel,
  required GlobalKey moreKey,
  required VoidCallback? onMore,
  VoidCallback? onConvert,
  VoidCallback? onRestart,
  bool finished = false,
}) {
  final theme = OneUiTheme.of(context);
  final ink = theme.isDark ? const Color(0xfffcfcff) : const Color(0xff010102);
  final metrics = OneUiAppBarMetrics.of(context);
  final density = MediaQuery.devicePixelRatioOf(context);
  final minWidth = MediaQuery.accessibleNavigationOf(context) ? 48.0 : 0.0;
  double intrinsic(double dp) => (dp * density).round() / density;
  PreferredSize slot(double width, Widget child) => PreferredSize(
    preferredSize: Size(math.max(width, minWidth), metrics.toolbarHeight),
    child: child,
  );
  // tw_fab_add_mtrl is 24.5dp, or 74 actual pixels at density 3.
  final addSize = intrinsic(24.5);
  return [
    if (onRestart != null)
      slot(
        40,
        OneUiIconButton(
          icon: _timerRefresh,
          tooltip: '다시 시작',
          color: ink,
          onPressed: finished ? null : onRestart,
        ),
      ),
    if (onAdd != null)
      slot(
        addSize + 16,
        OneUiIconButton(
          icon: OneUiIcons.add,
          iconSize: addSize,
          tooltip: addLabel,
          color: ink,
          onPressed: onAdd,
        ),
      ),
    if (onConvert != null)
      slot(
        40,
        OneUiIconButton(
          icon: OneUiIcons.timeZoneConverter,
          tooltip: '시간대 변환기',
          color: ink,
          onPressed: onConvert,
        ),
      ),
    // sesl_action_bar_overflow_padding_start/end are 4 and 8.
    // The original 34.8/72 x coordinate mirrors with the layout.
    slot(
      36,
      OneUiIconButton(
        key: moreKey,
        iconWidget: const Padding(
          padding: EdgeInsetsDirectional.only(start: 4, end: 8),
          child: OneUiIcon(OneUiIcons.moreVert, size: 24),
        ),
        tooltip: moreLabel,
        color: ink,
        onPressed: onMore,
      ),
    ),
  ];
}
