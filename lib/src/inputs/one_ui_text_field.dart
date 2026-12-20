import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/icons.dart';

/// Visual treatment of a One UI text input.
enum OneUiTextFieldStyle {
  /// Rounded outline around the editor.
  outlined,

  /// Bottom border below the editor.
  underlined,
}

/// A One UI text input using Flutter's low-level editing widget.
class OneUiTextField extends StatefulWidget {
  /// Creates a text editor with optional status and supporting text. Use an
  /// external [controller] to prefill or update the text programmatically.
  const OneUiTextField({
    super.key,
    this.label,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.style = OneUiTextFieldStyle.outlined,
    this.showClearButton = false,
    this.clearLabel = 'Clear text',
    this.obscureText = false,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.keyboardType,
    this.textInputAction,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.onEditingComplete,
    this.onSubmitted,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
  }) : assert(maxLines == null || maxLines > 0),
       assert(minLines == null || minLines > 0),
       assert(maxLines == null || minLines == null || maxLines >= minLines),
       assert(maxLength == null || maxLength > 0),
       assert(!obscureText || maxLines == 1);

  /// Persistent label for the editor.
  final String? label;

  /// Placeholder displayed while the field is empty.
  final String? hintText;

  /// Supporting text shown below the editor when [errorText] is absent.
  final String? helperText;

  /// Error shown below the editor, replacing [helperText] and applying error
  /// styling.
  final String? errorText;

  /// Optional glyph at the start of the editor.
  final OneUiIconData? prefixIcon;

  /// Optional glyph at the end of the editor.
  final OneUiIconData? suffixIcon;

  /// Border and spacing treatment for the editor.
  final OneUiTextFieldStyle style;

  /// Reserves space for a clear action. The action is available when the
  /// editable field contains text.
  final bool showClearButton;

  /// Accessible name for the built-in clear action.
  final String clearLabel;

  /// Masks the entered characters. Requires a single line.
  final bool obscureText;

  /// Allows focus, selection, and editing. A disabled field is dimmed and
  /// cannot be focused.
  final bool enabled;

  /// Allows the user to focus and select the text while preventing edits.
  final bool readOnly;

  /// Requests focus when the enabled editor is first shown.
  final bool autofocus;

  /// Maximum visible lines before scrolling. Null lets the editor grow with
  /// its content.
  final int? maxLines;

  /// Minimum visible line count when supplied.
  final int? minLines;

  /// Maximum number of user-perceived characters accepted from input.
  final int? maxLength;

  /// Keyboard layout requested from the platform.
  final TextInputType? keyboardType;

  /// Action requested for the platform keyboard's submit key.
  final TextInputAction? textInputAction;

  /// Caller-owned editing controller. The field creates one when omitted.
  final TextEditingController? controller;

  /// Caller-owned focus node for requesting or releasing focus.
  final FocusNode? focusNode;

  /// Reports user edits, including the empty value from the clear action.
  final ValueChanged<String>? onChanged;

  /// Reports the current text on keyboard submission.
  final ValueChanged<String>? onSubmitted;

  /// Overrides Flutter's default handling when the keyboard completes
  /// editing.
  final VoidCallback? onEditingComplete;

  @override
  State<OneUiTextField> createState() => _OneUiTextFieldState();
}

class _OneUiTextFieldState extends State<OneUiTextField> {
  late TextEditingController _controller;
  late FocusNode _focus;
  final _editor = GlobalKey<EditableTextState>();

  void _refresh() => setState(() {});

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _focus = widget.focusNode ?? FocusNode();
    _controller.addListener(_refresh);
    _focus.addListener(_refresh);
  }

  @override
  void didUpdateWidget(OneUiTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      final value = _controller.value;
      _controller.removeListener(_refresh);
      if (oldWidget.controller == null) _controller.dispose();
      _controller = widget.controller ?? TextEditingController.fromValue(value);
      _controller.addListener(_refresh);
    }
    if (oldWidget.focusNode != widget.focusNode) {
      _focus.removeListener(_refresh);
      if (oldWidget.focusNode == null) _focus.dispose();
      _focus = widget.focusNode ?? FocusNode();
      _focus.addListener(_refresh);
    }
    if (!widget.enabled && _focus.hasFocus) _focus.unfocus();
  }

  @override
  void dispose() {
    _controller.removeListener(_refresh);
    _focus.removeListener(_refresh);
    if (widget.controller == null) _controller.dispose();
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  void _tap(TapUpDetails details) {
    _editor.currentState?.renderEditable.selectPositionAt(
      from: details.globalPosition,
      cause: SelectionChangedCause.tap,
    );
    _editor.currentState?.requestKeyboard();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
    _editor.currentState?.requestKeyboard();
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final underlined = widget.style == OneUiTextFieldStyle.underlined;
    final body = theme.textTheme.body;
    final style = underlined
        ? theme.textTheme.subheading.copyWith(fontSize: 17)
        : body.fontSize == OneUiTypography.body.fontSize
        ? body.copyWith(fontSize: 17)
        : body;
    final inactiveLine = theme.isDark
        ? colors.onSurface.withValues(alpha: .55)
        : const Color(0xFF8C8C8C);
    final activeLine = theme.isDark
        ? colors.onSurface.withValues(alpha: .7)
        : const Color(0xFF6F6F71);
    final border = widget.errorText != null
        ? colors.error
        : _focus.hasFocus
        ? (underlined ? activeLine : colors.primary)
        : (underlined ? inactiveLine : colors.border);
    final stroke = _focus.hasFocus || widget.errorText != null ? 2.0 : 1.0;
    final side = BorderSide(color: border, width: stroke);
    final reserveClear = widget.showClearButton && !widget.readOnly;
    final showClear =
        reserveClear && widget.enabled && _controller.text.isNotEmpty;
    final duration = OneUiMotion.resolveDuration(context, OneUiMotion.fast);
    final caption = widget.errorText ?? widget.helperText;
    return Opacity(
      opacity: widget.enabled ? 1 : .4,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.label != null) ...[
            ExcludeSemantics(
              child: Text(widget.label!, style: theme.textTheme.labelLarge),
            ),
            const SizedBox(height: 6),
          ],
          Semantics(
            label: widget.label ?? widget.hintText,
            enabled: widget.enabled,
            child: ExcludeFocus(
              excluding: !widget.enabled,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTapUp: widget.enabled ? _tap : null,
                child: AnimatedContainer(
                  duration: duration,
                  curve: OneUiMotion.standard,
                  constraints: BoxConstraints(minHeight: underlined ? 47 : 52),
                  // The outline's implicit inset changes with its width.
                  // Counter it so focus never moves the text or caret.
                  padding: underlined
                      ? EdgeInsets.only(
                          top: reserveClear ? 32 / 3 : 41 / 3,
                          bottom: (reserveClear ? 10 / 3 : 19 / 3) - stroke,
                        )
                      : EdgeInsets.symmetric(
                          horizontal: 15 - stroke,
                          vertical: (reserveClear ? 9 : 13) - stroke,
                        ),
                  decoration: underlined
                      ? BoxDecoration(border: Border(bottom: side))
                      : ShapeDecoration(
                          color: colors.containerBackground,
                          shape: OneUiSquircleBorder(
                            borderRadius: OneUiRadius.mdBorder,
                            side: side,
                          ),
                        ),
                  child: Row(
                    children: [
                      if (widget.prefixIcon != null) ...[
                        OneUiIcon(
                          widget.prefixIcon!,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Stack(
                          alignment: AlignmentDirectional.centerStart,
                          children: [
                            if (_controller.text.isEmpty &&
                                widget.hintText != null)
                              IgnorePointer(
                                child: ExcludeSemantics(
                                  child: Text(
                                    widget.hintText!,
                                    style: style.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            IgnorePointer(
                              ignoring: !widget.enabled,
                              child: EditableText(
                                key: _editor,
                                controller: _controller,
                                focusNode: _focus,
                                style: style,
                                cursorColor: underlined
                                    ? colors.onSurface
                                    : colors.primary,
                                backgroundCursorColor: colors.secondary,
                                keyboardAppearance: colors.brightness,
                                selectionColor: colors.primary.withValues(
                                  alpha: .25,
                                ),
                                obscureText: widget.obscureText,
                                maxLines: widget.maxLines,
                                minLines: widget.minLines,
                                keyboardType: widget.keyboardType,
                                textInputAction: widget.textInputAction,
                                autofocus: widget.enabled && widget.autofocus,
                                readOnly: widget.readOnly || !widget.enabled,
                                enableInteractiveSelection: widget.enabled,
                                inputFormatters: [
                                  if (widget.maxLength != null)
                                    LengthLimitingTextInputFormatter(
                                      widget.maxLength,
                                    ),
                                ],
                                onChanged: widget.enabled && !widget.readOnly
                                    ? widget.onChanged
                                    : null,
                                onEditingComplete: widget.enabled
                                    ? widget.onEditingComplete
                                    : null,
                                onSubmitted: widget.enabled
                                    ? widget.onSubmitted
                                    : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.suffixIcon != null) ...[
                        const SizedBox(width: 8),
                        OneUiIcon(
                          widget.suffixIcon!,
                          color: colors.onSurfaceVariant,
                        ),
                      ],
                      if (showClear)
                        OneUiTappable(
                          onTap: _clear,
                          shape: const StadiumBorder(),
                          semanticsLabel: widget.clearLabel,
                          child: SizedBox(
                            width: 40,
                            height: 32,
                            child: Center(
                              child: OneUiIcon(
                                OneUiIcons.close,
                                size: 20,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 12),
              child: Semantics(
                liveRegion: widget.errorText != null,
                child: Text(
                  caption,
                  style: theme.textTheme.caption.copyWith(
                    color: widget.errorText != null
                        ? colors.error
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
