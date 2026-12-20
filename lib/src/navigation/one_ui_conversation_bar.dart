import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../foundation/tooltip.dart';
import '../icons/icons.dart';

// composer_toolbar_layout/binding_17 uses ic_appbar_open, not the subheader
// expander. Preserve the clip path and its optical margins in the 20dp box.
const _openDetails = OneUiIconData(
  name: 'ic_appbar_open',
  viewBoxWidth: 20,
  viewBoxHeight: 20,
  paths: [
    'M14.3266,7.2224L10.1356,11.4474C10.0926,11.4904 10.0426,11.4994 10.0086,11.4994'
        'C9.9736,11.4994 9.9256,11.4904 9.8826,11.4474L5.6736,7.2214'
        'C5.3806,6.9274 4.9066,6.9274 4.6126,7.2194'
        'C4.3186,7.5114 4.3176,7.9864 4.6106,8.2804L8.8186,12.5054'
        'C9.1366,12.8244 9.5576,12.9994 10.0086,12.9994L10.0096,12.9994'
        'C10.4596,12.9984 10.8826,12.8234 11.1996,12.5024L15.3906,8.2794'
        'C15.6826,7.9854 15.6806,7.5094 15.3876,7.2184'
        'C15.0936,6.9264 14.6186,6.9284 14.3266,7.2224',
  ],
);

/// Compact conversation title with an avatar, optional SIM and overflow action.
/// The background extends behind the status bar when [includeTopInset] is true.
class OneUiConversationBar extends StatelessWidget {
  /// Creates a conversation header with navigation, title details, and an
  /// optional overflow action. Set [includeTopInset] to false if the parent
  /// already handles the status bar.
  const OneUiConversationBar({
    super.key,
    required this.title,
    this.avatar,
    this.sim,
    this.onTitlePressed,
    this.onMore,
    this.onBack,
    this.expanded = false,
    this.includeTopInset = true,
    this.splitMode = false,
    this.backLabel = 'Back',
    this.moreLabel = 'More options',
  });

  /// Name of the contact or thread.
  final String title;

  /// Optional image or initials before the conversation name.
  final Widget? avatar;

  /// Optional SIM indicator near the conversation name.
  final Widget? sim;

  /// Handles activation of the title area, for example to toggle conversation
  /// details.
  final VoidCallback? onTitlePressed;

  /// Shows an overflow action and handles its activation when supplied.
  final VoidCallback? onMore;

  /// Overrides the default attempt to pop the nearest navigator.
  final VoidCallback? onBack;

  /// Rotates the title disclosure glyph when the associated details are
  /// expanded.
  final bool expanded;

  /// Adds safe-area padding for the top system inset.
  final bool includeTopInset;

  /// Uses the height of the side-by-side Messages conversation pane.
  /// This layout choice is independent of the status bar's [includeTopInset].
  final bool splitMode;

  /// Accessible name for navigating back.
  final String backLabel;

  /// Accessible name of the overflow action.
  final String moreLabel;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final dark = theme.isDark;
    final ink = dark ? const Color(0xfffcfcff) : const Color(0xff010102);
    final muted = dark ? const Color(0xff99999e) : const Color(0xff737373);
    final actionHeight = MediaQuery.heightOf(context) >= 442 ? 60.0 : 56.0;
    final vertical = (actionHeight - 48) / 2;
    final barHeight = splitMode
        ? 64.0
        : MediaQuery.orientationOf(context) == Orientation.landscape
        ? 56.0
        : 63.0;
    final top = (barHeight - actionHeight).clamp(0.0, 4.0);
    return ColoredBox(
      color: dark ? const Color(0xff151517) : const Color(0xfffcfcff),
      child: SafeArea(
        top: includeTopInset,
        bottom: false,
        child: Padding(
          padding: EdgeInsetsDirectional.only(top: top, end: 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: barHeight - top),
            child: Row(
              children: [
                withSeslTooltip(
                  context,
                  tooltip: backLabel,
                  child: SizedBox(
                    width: 60,
                    height: actionHeight,
                    child: OneUiTappable(
                      onTap: onBack ?? () => Navigator.maybePop(context),
                      semanticsLabel: backLabel,
                      shape: const CircleBorder(),
                      hitPadding: EdgeInsetsDirectional.only(
                        start: 12,
                        top: vertical,
                        bottom: vertical,
                      ),
                      child: Center(
                        child: OneUiIcon(
                          OneUiIcons.back,
                          size: 24,
                          color: dark ? const Color(0xfffafaff) : ink,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: OneUiTappable(
                    onTap: onTitlePressed,
                    semanticsButton: onTitlePressed != null,
                    enabled: onTitlePressed != null,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        children: [
                          SizedBox.square(
                            dimension: 32,
                            child:
                                avatar ??
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: dark
                                        ? const Color(0xff454545)
                                        : const Color(0xffe4e4e7),
                                  ),
                                  child: Center(
                                    child: OneUiIcon(
                                      OneUiIcons.person,
                                      size: 21,
                                      color: muted,
                                    ),
                                  ),
                                ),
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: OneUiTheme.withDeviceContrast(
                                context,
                                theme.textTheme.subtitle.copyWith(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  height: 4 / 3,
                                  color: ink,
                                ),
                                text: title,
                                opacity: .5,
                              ),
                            ),
                          ),
                          if (sim != null)
                            Padding(
                              // 4dp start margin, then 2dp padding on both sides.
                              padding: const EdgeInsetsDirectional.only(
                                start: 6,
                                end: 2,
                              ),
                              child: sim!,
                            ),
                          if (onTitlePressed != null) ...[
                            const SizedBox(width: 6),
                            AnimatedRotation(
                              turns: expanded ? .5 : 0,
                              duration: OneUiMotion.resolveDuration(
                                context,
                                OneUiMotion.fast,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(1),
                                child: OneUiIcon(
                                  _openDetails,
                                  size: 18,
                                  color: dark ? muted : const Color(0xff252525),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                if (onMore != null) ...[
                  const SizedBox(width: 12),
                  withSeslTooltip(
                    context,
                    tooltip: moreLabel,
                    child: SizedBox(
                      width: 36,
                      height: actionHeight,
                      child: OneUiTappable(
                        onTap: onMore,
                        semanticsLabel: moreLabel,
                        shape: const _OverflowRecoil(),
                        // 4dp start and 8dp end place both drawable and
                        // hotspot 2dp before the button's geometric center.
                        hitPadding: EdgeInsetsDirectional.only(
                          end: 4,
                          top: vertical,
                          bottom: vertical,
                        ),
                        child: Center(
                          child: OneUiIcon(
                            OneUiIcons.moreVert,
                            size: 24,
                            color: ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// The borderless action-item recoil is a fixed 24dp radius even when the
// measured overflow button is narrower than its highlight.
class _OverflowRecoil extends CircleBorder {
  const _OverflowRecoil({super.side});

  @override
  _OverflowRecoil copyWith({BorderSide? side, double? eccentricity}) =>
      _OverflowRecoil(side: side ?? this.side);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addOval(Rect.fromCircle(center: rect.center, radius: 24));
}
