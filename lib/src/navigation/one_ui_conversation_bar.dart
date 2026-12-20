import 'package:flutter/widgets.dart';

import '../buttons/one_ui_icon_button.dart';
import '../foundation/foundation.dart';
import '../icons/icons.dart';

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
    return ColoredBox(
      color: dark ? const Color(0xff151517) : const Color(0xfffcfcff),
      child: SafeArea(
        top: includeTopInset,
        bottom: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(10, 0, 16, 0),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: includeTopInset ? 63 : 64),
            child: Row(
              children: [
                OneUiIconButton(
                  size: 50,
                  icon: OneUiIcons.back,
                  color: ink,
                  tooltip: backLabel,
                  onPressed: onBack ?? () => Navigator.maybePop(context),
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
                          if (sim != null) ...[const SizedBox(width: 4), sim!],
                          if (onTitlePressed != null) ...[
                            const SizedBox(width: 6),
                            AnimatedRotation(
                              turns: expanded ? .5 : 0,
                              duration: OneUiMotion.resolveDuration(
                                context,
                                OneUiMotion.fast,
                              ),
                              child: OneUiIcon(
                                OneUiIcons.chevronDown,
                                size: 14,
                                color: muted,
                              ),
                            ),
                            const SizedBox(width: 3),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                if (onMore != null) ...[
                  const SizedBox(width: 12),
                  OneUiIconButton(
                    iconWidget: Transform.translate(
                      offset: const Offset(-1.2 / 3, 0),
                      child: const OneUiIcon(OneUiIcons.moreVert),
                    ),
                    size: 40,
                    color: ink,
                    tooltip: moreLabel,
                    onPressed: onMore,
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
