import 'package:flutter/widgets.dart';

import '../foundation/pixel_aligned_label.dart';
import '../foundation/one_ui_colors.dart';
import '../foundation/one_ui_theme.dart';
import '../foundation/one_ui_typography.dart';
import 'one_ui_list_tile.dart';

enum _Label { name, time, preview }

/// A Samsung Messages conversation row with a two-line preview and timestamp.
/// In a `OneUiCardGroup`, align separators with the preview using a leading
/// indent of 66, trailing indent of 18, and a thickness of 1.
class OneUiConversationTile extends StatelessWidget {
  /// Creates a row with an avatar, message preview, and optional timestamp.
  /// Set [unread] when the conversation needs attention.
  const OneUiConversationTile({
    super.key,
    required this.avatar,
    required this.title,
    required this.preview,
    this.timestamp,
    this.unread = false,
    this.onTap,
    this.onLongPress,
  });

  /// Widget shown at the start of the conversation row.
  final Widget avatar;

  /// Name of the contact or conversation.
  final String title;

  /// Text preview of the most recent message.
  final String preview;

  /// Caller-formatted time or date shown at the end of the row.
  final String? timestamp;

  /// Applies unread emphasis and marks the conversation as unread for
  /// accessibility.
  final bool unread;

  /// Opens the conversation when the row is activated.
  final VoidCallback? onTap;

  /// Optional secondary action, such as selecting the conversation.
  final VoidCallback? onLongPress;

  static final _numericTime = RegExp(r'[0-9]{1,2}:[0-9]{2}$');

  static Widget _timestamp(String value, TextStyle style) {
    // Shaping "오전 8:24" as one Hangul run skips One UI Sans's contextual
    // time separator. Give the ASCII time its own run in the same face. This
    // preserves the source text for selection and accessibility.
    final digits = value.contains(':') ? _numericTime.firstMatch(value) : null;
    if (digits != null &&
        digits.start > 0 &&
        OneUiTypography.usesNarrowHangul(style, text: value)) {
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(text: value.substring(0, digits.start)),
            TextSpan(
              text: digits[0],
              style: const TextStyle(
                fontFamily: OneUiTypography.defaultFontFamily,
                fontFamilyFallback: [],
              ),
            ),
          ],
        ),
        style: style,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }
    return Text(
      value,
      style: style,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.isDark;
    final standardTitle = dark
        ? OneUiColors.darkSettingsTitle
        : OneUiColors.lightSettingsTitle;
    final standardDetail = dark
        ? OneUiColors.darkSecondary
        : OneUiColors.lightSecondary;
    final standardColors =
        MediaQuery.maybeHighContrastOf(context) != true &&
        colors.onSurface == standardTitle &&
        colors.onSurfaceVariant == standardDetail;
    final primary = !standardColors
        ? colors.onSurface
        : dark
        ? const Color(0xFFFAFAFF)
        : const Color(0xFF010102);
    final secondary = !standardColors
        ? colors.onSurfaceVariant
        : dark
        ? const Color(0xFF99999E)
        : const Color(0xFF8C8C91);
    // Samsung Messages gives the preview and time the same text size.
    // Keep the line boxes independent of the font's intrinsic height.
    const nameSize = 16.0;
    const detailSize = 13.0;
    final largeText =
        MediaQuery.textScalerOf(context).scale(nameSize) >= nameSize * 1.5;
    TextStyle labelStyle(_Label role, String text) {
      final styles = theme.textTheme;
      final (base, lineHeight) = switch (role) {
        _Label.name => (styles.subheading, 22),
        _Label.time => (styles.caption, 18),
        _Label.preview => (styles.body, 17),
      };
      final isName = role == _Label.name;
      final isTime = role == _Label.time;
      final size = isName ? nameSize : detailSize;
      final muted = isTime || (!isName && !unread);
      final defaultColor = isTime ? colors.onSurfaceVariant : colors.onSurface;
      // A palette-only theme copy may still carry the original typography.
      // A separate paint or text color on the role always wins.
      final stockColor = isTime ? standardDetail : standardTitle;
      final hasOwnColor =
          base.foreground != null ||
          (base.color != null &&
              base.color != defaultColor &&
              base.color != stockColor);
      final color = muted ? secondary : primary;
      final style = base.copyWith(
        // The tile's title slot supplies a DefaultTextStyle for the name.
        // An explicit foreground or shadow there must not reach the other roles.
        inherit: false,
        fontSize: size,
        fontWeight: isName ? FontWeight.w600 : FontWeight.w400,
        height: lineHeight / size,
        color: hasOwnColor ? null : color,
      );
      if (!standardColors || hasOwnColor) return style;
      return OneUiTheme.withDeviceContrast(
        context,
        style,
        text: text,
        opacity: muted ? .45 : .9,
      );
    }

    final titleText = Text(
      title,
      maxLines: largeText ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: labelStyle(_Label.name, title),
    );
    final time = timestamp;
    final timeText = time == null
        ? null
        : _timestamp(time, labelStyle(_Label.time, time));
    final alignTime =
        time != null &&
        !largeText &&
        Directionality.of(context) == TextDirection.ltr &&
        OneUiTypography.usesNarrowHangul(theme.textTheme.caption, text: time);
    final tile = OneUiListTile(
      // The avatar is centered on the row, while the preview has slightly
      // more space above the title than below the last line.
      leading: Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: SizedBox.square(dimension: 34, child: ClipOval(child: avatar)),
      ),
      leadingGap: 14,
      // card_view_top_bottom_padding / card_view_bottom_padding.
      padding: const EdgeInsetsDirectional.fromSTEB(18, 12, 18, 11),
      minHeight: 52,
      onTap: onTap,
      onLongPress: onLongPress,
      titleWidget: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (largeText) ...[
            titleText,
            ?timeText,
          ] else
            LayoutBuilder(
              builder: (context, constraints) => Row(
                children: [
                  Expanded(child: titleText),
                  if (timeText != null) ...[
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: (constraints.maxWidth * .4).clamp(0.0, 144.0),
                      ),
                      child: alignTime
                          ? PixelAlignedLabel.end(child: timeText)
                          : timeText,
                    ),
                  ],
                ],
              ),
            ),
          // At 3x the baselines are 51 px apart, but the second line
          // adds 52 px to the row. Reserve the extra pixel below the text.
          Padding(
            padding: const EdgeInsets.only(top: 1, bottom: 1 / 3),
            child: Align(
              alignment: AlignmentDirectional.topStart,
              heightFactor: 52 / 51,
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  preview,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: labelStyle(_Label.preview, preview),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    return unread
        ? MergeSemantics(
            child: Semantics(
              value: Localizations.maybeLocaleOf(context)?.languageCode == 'ko'
                  ? '읽지 않음'
                  : 'Unread',
              child: tile,
            ),
          )
        : tile;
  }
}
