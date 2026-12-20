import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/pixel_aligned_label.dart';
import '../foundation/foundation.dart';
import '../icons/icons.dart';

/// A multiline conversation editor with collapsible attachment actions.
///
/// The caller owns [controller], clears the draft after a successful send and
/// places the composer above the keyboard and system insets.
class OneUiMessageComposer extends StatefulWidget {
  /// Creates a message editor with optional attachment and voice actions. The
  /// host handles sending and clearing the draft.
  const OneUiMessageComposer({
    super.key,
    required this.controller,
    required this.onSend,
    this.focusNode,
    this.onGallery,
    this.onCamera,
    this.onAttach,
    this.onSticker,
    this.onVoice,
    this.onSimPressed,
    this.onChanged,
    this.simLabel,
    this.simIcon,
    this.counterText,
    this.hintText = '',
    this.sendLabel = 'Send',
    this.galleryLabel = 'Gallery',
    this.cameraLabel = 'Camera',
    this.attachLabel = 'Add attachment',
    this.stickerLabel = 'Stickers',
    this.voiceLabel = 'Record voice message',
    this.expandLabel = 'Show attachments',
    this.maxLines = 5,
    this.autofocus = false,
  }) : assert(maxLines > 0);

  /// Caller-owned controller for reading, prefilling, and clearing the draft.
  final TextEditingController controller;

  /// Caller-owned focus node, useful for opening or dismissing the keyboard
  /// from the conversation.
  final FocusNode? focusNode;

  /// Called when the user sends a draft containing non-whitespace text. The
  /// callback can read and clear [controller].
  final VoidCallback? onSend;

  /// Handles the gallery attachment action.
  final VoidCallback? onGallery;

  /// Handles the camera attachment action.
  final VoidCallback? onCamera;

  /// Handles the file or other attachment action.
  final VoidCallback? onAttach;

  /// Opens the host's sticker chooser.
  final VoidCallback? onSticker;

  /// Handles the voice action shown when the draft is empty.
  final VoidCallback? onVoice;

  /// Invoked from the SIM selector when [simLabel] is provided.
  final VoidCallback? onSimPressed;

  /// Reports edits to the draft, for example to update [counterText].
  final ValueChanged<String>? onChanged;

  /// A null label hides the SIM selector.
  final String? simLabel;

  /// Overrides the SIM glyph shown next to [simLabel].
  final Widget? simIcon;

  /// Optional host-provided message length or segment count.
  final String? counterText;

  /// Placeholder displayed when the draft is empty.
  final String hintText;

  /// Accessible label for sending the draft.
  final String sendLabel;

  /// Accessible label for choosing a photo from the gallery.
  final String galleryLabel;

  /// Accessible label for opening the camera.
  final String cameraLabel;

  /// Accessible label for adding an attachment.
  final String attachLabel;

  /// Accessible label for choosing a sticker.
  final String stickerLabel;

  /// Accessible label for the voice-message action.
  final String voiceLabel;

  /// Accessible label for revealing the attachment actions.
  final String expandLabel;

  /// Maximum number of lines the editor grows to before scrolling.
  final int maxLines;

  /// Requests keyboard focus when the composer first appears.
  final bool autofocus;

  @override
  State<OneUiMessageComposer> createState() => _OneUiMessageComposerState();
}

class _OneUiMessageComposerState extends State<OneUiMessageComposer> {
  final _editor = GlobalKey<EditableTextState>();
  final _internalFocus = FocusNode();
  FocusNode get _focus => widget.focusNode ?? _internalFocus;
  late bool _expanded;
  bool _moving = false;
  late String _draft;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
    _attachController();
  }

  void _attachController() {
    _draft = widget.controller.text;
    _expanded = _draft.isEmpty && !_focus.hasFocus;
    widget.controller.addListener(_updateDraft);
  }

  @override
  void didUpdateWidget(OneUiMessageComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _internalFocus).removeListener(_onFocus);
      _focus.addListener(_onFocus);
      if (_focus.hasFocus) _expanded = false;
    }
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_updateDraft);
      _attachController();
    }
  }

  void _updateDraft() {
    final text = widget.controller.text;
    if (text == _draft) return;
    setState(() {
      _draft = text;
      if (text.isNotEmpty) _expanded = false;
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_updateDraft);
    _focus.removeListener(_onFocus);
    _internalFocus.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (_focus.hasFocus) _collapse();
  }

  void _collapse() {
    if (_expanded) {
      setState(() {
        _expanded = false;
        _moving = !OneUiMotion.reduceMotionOf(context);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final dark = theme.isDark;
    final ink = dark ? const Color(0xfffafafa) : const Color(0xff252525);
    final muted = dark ? const Color(0xff999999) : const Color(0xff7a7a7a);
    final baseStyle = theme.textTheme.body.copyWith(
      fontSize: 15,
      height: 1.4,
      fontWeight: FontWeight.w400,
      letterSpacing: .1,
      color: ink,
    );
    final style = OneUiTheme.withDeviceContrast(context, baseStyle, opacity: 1);
    Widget count(String counter) {
      final label = Text(
        counter,
        style: OneUiTheme.withDeviceContrast(
          context,
          baseStyle.copyWith(color: muted, fontSize: 11, letterSpacing: 0),
          opacity: .45,
        ),
      );
      return Directionality.of(context) == TextDirection.ltr &&
              OneUiTypography.usesNarrowHangul(baseStyle)
          ? PixelAlignedLabel.end(child: label)
          : label;
    }

    final duration = OneUiMotion.resolveDuration(
      context,
      const Duration(milliseconds: 300),
    );

    Widget action(
      OneUiIconData icon,
      String label,
      VoidCallback? callback, {
      double width = 38,
      Color? fill,
    }) => OneUiTappable(
      shape: const CircleBorder(),
      onTap: callback,
      semanticsLabel: label,
      child: Container(
        width: width,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: fill),
        child: OneUiIcon(
          icon,
          size: 24,
          // InputVoiceButtonLayout and SendButtonLayout dim only the icon.
          color: (fill == null ? ink : const Color(0xfffafafa)).withAlpha(
            callback == null &&
                    (icon == OneUiIcons.messageVoice ||
                        icon == OneUiIcons.messageSend)
                ? 77
                : 255,
          ),
        ),
      ),
    );

    final editor = Listener(
      // Android Back can hide the IME without moving focus. When a tap
      // keeps the same caret, EditableText may win the gesture without
      // sending a selection change or requesting the keyboard again.
      onPointerDown: (_) {
        if (!_focus.hasFocus) return;
        _collapse();
        if (View.of(context).viewInsets.bottom == 0) {
          _editor.currentState?.requestKeyboard();
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapUp: (details) {
          _collapse();
          final editor = _editor.currentState!;
          editor.renderEditable.selectPositionAt(
            from: details.globalPosition,
            cause: SelectionChangedCause.tap,
          );
          editor.requestKeyboard();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 38),
          child: Align(
            heightFactor: 1,
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(19, 6, 0, 6),
              child: Stack(
                alignment: AlignmentDirectional.centerStart,
                children: [
                  if (!_expanded &&
                      !_moving &&
                      _draft.isEmpty &&
                      widget.hintText.isNotEmpty)
                    ExcludeSemantics(
                      child: Text(
                        widget.hintText,
                        style: OneUiTheme.withDeviceContrast(
                          context,
                          baseStyle.copyWith(color: muted),
                          opacity: .45,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  Semantics(
                    label: widget.hintText.isEmpty ? null : widget.hintText,
                    child: EditableText(
                      key: _editor,
                      controller: widget.controller,
                      focusNode: _focus,
                      autofocus: widget.autofocus,
                      keyboardAppearance: theme.colorScheme.brightness,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      textCapitalization: TextCapitalization.sentences,
                      minLines: 1,
                      maxLines: widget.maxLines,
                      style: style,
                      cursorColor: const Color(0xff387aff),
                      backgroundCursorColor: muted,
                      selectionColor: const Color(0x40387aff),
                      onChanged: widget.onChanged,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final attachments = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        action(
          OneUiIcons.messageGallery,
          widget.galleryLabel,
          widget.onGallery,
          width: 42,
        ),
        action(
          OneUiIcons.messageCamera,
          widget.cameraLabel,
          widget.onCamera,
          width: 42,
        ),
        action(
          OneUiIcons.messageAdd,
          widget.attachLabel,
          widget.onAttach,
          width: 42,
        ),
      ],
    );
    final expand = action(
      OneUiIcons.messageExpand,
      widget.expandLabel,
      () => setState(() => _expanded = true),
    );
    final inputRow = Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: dark ? const Color(0xff262626) : const Color(0xfff2f2f2),
              borderRadius: BorderRadius.circular(23),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: editor),
                action(
                  OneUiIcons.messageSticker,
                  widget.stickerLabel,
                  widget.onSticker,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        if (_draft.isEmpty)
          action(OneUiIcons.messageVoice, widget.voiceLabel, widget.onVoice)
        else
          action(
            OneUiIcons.messageSend,
            widget.sendLabel,
            _draft.trim().isEmpty ? null : widget.onSend,
            fill: dark ? const Color(0xff099896) : const Color(0xff00a287),
          ),
      ],
    );
    final bar = LayoutBuilder(
      builder: (context, constraints) {
        // Keep at least 64 dp for typing after the attachment rail, editor
        // inset, sticker, gap and send button. Outer padding is already gone.
        final stacked = constraints.maxWidth < 144 + 19 + 38 + 6 + 38 + 64;
        return TweenAnimationBuilder<double>(
          tween: Tween(end: _expanded ? 1.0 : 0.0),
          duration: duration,
          curve: const _AttachmentCurve(),
          onEnd: () {
            if (_moving) setState(() => _moving = false);
          },
          child: inputRow,
          builder: (context, progress, child) {
            final tools = IgnorePointer(
              ignoring: !_expanded,
              child: Opacity(opacity: progress, child: attachments),
            );
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (stacked && progress > 0)
                  ClipRect(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      heightFactor: progress,
                      child: tools,
                    ),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // On S25 the rail slides away as the editor grows 106 dp.
                    SizedBox(
                      width: stacked
                          ? 38 * (1 - progress)
                          : 38 + 106 * progress,
                      height: 38,
                      child: Stack(
                        clipBehavior: Clip.hardEdge,
                        children: [
                          if (!stacked && progress > 0)
                            PositionedDirectional(
                              start: 8 - 151 * (1 - progress),
                              child: tools,
                            ),
                          if (progress < 1 || !_expanded)
                            PositionedDirectional(
                              start: (stacked ? -38 : 151) * progress,
                              child: IgnorePointer(
                                ignoring: _expanded,
                                child: Opacity(
                                  opacity: 1 - progress,
                                  alwaysIncludeSemantics: !_expanded,
                                  child: expand,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(child: child!),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
    return TextFieldTapRegion(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (widget.simLabel case final label?)
            Padding(
              // The inflated sim_change_button_layout inherits the stub's
              // margins, but not paddingTop on the replaced ViewStub.
              padding: const EdgeInsetsDirectional.only(end: 12, bottom: 12),
              child: OneUiTappable(
                shape: const OneUiSquircleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(18)),
                ),
                onTap: widget.onSimPressed,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: dark
                        ? const Color(0xff171717)
                        : const Color(0xfffcfcfc),
                    shape: OneUiSquircleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: dark ? ink : const Color(0xff8c8c8c),
                      ),
                    ),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 120,
                      minHeight: 32,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          widget.simIcon ?? const OneUiMessageSimIcon(),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              label,
                              style: style,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ColoredBox(
            color: dark ? const Color(0xe617171a) : const Color(0xe6fcfcff),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(7, 0, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.counterText case final counter?)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 14),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 20),
                        child: Align(
                          heightFactor: 1,
                          alignment: AlignmentDirectional.centerEnd,
                          child: Transform.translate(
                            offset: const Offset(0, -2 / 3),
                            child: count(counter),
                          ),
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 10),
                  bar,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttachmentCurve extends Curve {
  const _AttachmentCurve();

  @override
  double transformInternal(double t) => (1 - math.cos(math.pi * t)) / 2;
}
