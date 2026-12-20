import 'package:flutter/widgets.dart';

import '../foundation/one_ui_theme.dart';

Color _infoColor(OneUiThemeData theme) =>
    theme.isDark ? const Color(0xFF999999) : const Color(0xFF737373);

// Distinct messages are 18 dp apart at the default phone density.
// A date occupies a separate line with 20 dp on each side.
const _messageGap = 18.0;
const _dateGap = 20.0;

/// A full-width Samsung Messages row. Supply a localized [time] on the
/// last message of a group and set [grouped] on continuations.
class OneUiMessageBubble extends StatefulWidget {
  /// Creates a sent or received message bubble. Set [grouped] and [continues]
  /// using adjacent messages to shape a continuous group.
  const OneUiMessageBubble({
    super.key,
    required this.text,
    required this.outgoing,
    this.time,
    this.grouped = false,
    this.continues = false,
    this.backgroundColor,
    this.foregroundColor,
  });

  /// Message body shown inside the bubble.
  final String text;

  /// Uses the sent-message colors and aligns the bubble to the end of the
  /// row.
  final bool outgoing;

  /// Caller-formatted timestamp displayed beside the bubble when supplied.
  final String? time;

  /// Whether this is part of the preceding sender and time group.
  ///
  /// Leave this false after a date separator or a change of timestamp.
  final bool grouped;

  /// Whether the next message continues this group.
  final bool continues;

  /// Overrides the received or sent message fill.
  final Color? backgroundColor;

  /// Overrides the default text tint inside the bubble.
  final Color? foregroundColor;

  @override
  State<OneUiMessageBubble> createState() => _OneUiMessageBubbleState();
}

class _OneUiMessageBubbleState extends State<OneUiMessageBubble> {
  int? _pressedPointer;

  @override
  Widget build(BuildContext context) {
    final outgoing = widget.outgoing;
    final grouped = widget.grouped;
    final theme = OneUiTheme.of(context);
    final dark = theme.isDark;
    final received = dark ? const Color(0xFF454545) : const Color(0xFFF2F2F2);
    final sent = dark ? const Color(0xFF009078) : const Color(0xFF00A287);
    final ink = outgoing || dark
        ? const Color(0xFFFAFAFA)
        : const Color(0xFF252525);
    // The theme_bubble_color_bg_* resources are the actual conversation fills.
    final fill = widget.backgroundColor ?? (outgoing ? sent : received);
    final radius = BorderRadius.vertical(
      top: Radius.circular(grouped ? 3 : 16),
      bottom: Radius.circular(widget.continues ? 3 : 16),
    );
    final bubble = Listener(
      onPointerDown: (event) {
        if (_pressedPointer == null) {
          setState(() => _pressedPointer = event.pointer);
        }
      },
      onPointerUp: (event) {
        if (_pressedPointer == event.pointer) {
          setState(() => _pressedPointer = null);
        }
      },
      onPointerCancel: (event) {
        if (_pressedPointer == event.pointer) {
          setState(() => _pressedPointer = null);
        }
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 32),
        decoration: BoxDecoration(
          color: _pressedPointer == null
              ? fill
              : Color.alphaBlend(const Color(0x29000000), fill),
          borderRadius: radius,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        // Match the vertically centered content_text_view without stretching
        // short text to the maximum bubble width.
        child: Align(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            widget.text,
            textWidthBasis: TextWidthBasis.longestLine,
            style: theme.textTheme.body.copyWith(
              fontSize: 15,
              height: 20 / 15,
              color: widget.foregroundColor ?? ink,
            ),
          ),
        ),
      ),
    );
    final timestamp = widget.time;
    final direction = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final screenWidth = MediaQuery.maybeSizeOf(context)?.shortestSide ?? 0;
        final maxWidth = switch (screenWidth > 0 ? screenWidth : width) {
          // bubble_max_width and its smallest-width resource variants.
          >= 411 => 309.0,
          >= 360 => 258.0,
          >= 320 => 218.0,
          >= 288 => 189.0,
          _ => 236.0,
        };
        return Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            24,
            grouped ? 2 : _messageGap,
            20,
            0,
          ),
          child: Row(
            textDirection: outgoing
                ? (direction == TextDirection.ltr
                      ? TextDirection.rtl
                      : TextDirection.ltr)
                : direction,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: bubble,
                ),
              ),
              if (timestamp != null) ...[
                SizedBox(width: outgoing ? 6 : 4),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: width * .35),
                  child: Text(
                    timestamp,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.caption.copyWith(
                      color: _infoColor(theme),
                      fontSize: 11,
                      height: (46 / 3) / 11,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// A centered, localized date between days in a message thread.
class OneUiMessageDateSeparator extends StatelessWidget {
  /// Creates a date label between message groups. Set [first] when it opens
  /// the conversation history.
  const OneUiMessageDateSeparator({
    super.key,
    required this.label,
    this.first = false,
  });

  /// Caller-formatted date or relative-day description.
  final String label;

  /// Uses the leading date inset when this starts the conversation.
  final bool first;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    return Padding(
      // The next ungrouped message already contributes its own top gap.
      padding: EdgeInsets.fromLTRB(
        20,
        first ? 16 : _dateGap,
        20,
        _dateGap - _messageGap,
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: theme.textTheme.caption.copyWith(
          color: _infoColor(theme),
          fontSize: 12,
          height: 17 / 12,
        ),
      ),
    );
  }
}
