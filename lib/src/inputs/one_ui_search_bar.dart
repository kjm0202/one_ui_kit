import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../app/one_ui_page_route.dart';
import '../foundation/foundation.dart';
import '../icons/icons.dart';

/// Visual treatment of a One UI search bar.
enum OneUiSearchBarStyle {
  /// Neutral pill with the active theme's search colors.
  standard,

  /// Pill with a Galaxy AI gradient accent.
  galaxyAi,
}

/// A pill-shaped editable One UI search bar.
class OneUiSearchBar extends StatefulWidget {
  /// Creates a pill that accepts a query. Use [onChanged] for live filtering
  /// or [onSubmitted] to run a search on keyboard submission.
  const OneUiSearchBar({
    super.key,
    this.hintText = 'Search',
    this.trailing,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.autofocus = false,
    this.enabled = true,
    this.useBlur = false,
    this.style = OneUiSearchBarStyle.standard,
    this.textStyle,
    this.compact = false,
    this.showLeadingIcon = false,
    this.voiceLabel = 'Voice search',
    this.clearLabel = 'Clear search',
    this.showVoiceIcon = true,
    this.onVoicePressed,
  });

  /// Placeholder displayed when the query is empty.
  final String hintText;

  /// Custom control after the built-in actions, such as a filter button.
  final Widget? trailing;

  /// Caller-owned query controller. When omitted, the bar manages its own.
  final TextEditingController? controller;

  /// Caller-owned focus node. When omitted, the bar creates and disposes its
  /// own.
  final FocusNode? focusNode;

  /// Called on query edits and with an empty string when the user taps clear.
  final ValueChanged<String>? onChanged;

  /// Called with the current query when the search key is pressed.
  final ValueChanged<String>? onSubmitted;

  /// Called after the built-in clear action empties the query.
  final VoidCallback? onClear;

  /// Requests focus as soon as the enabled search bar is shown.
  final bool autofocus;

  /// Allows query editing and action taps. A disabled bar also disables its
  /// trailing control.
  final bool enabled;

  /// Requests a glass surface, subject to the theme and accessibility
  /// settings.
  final bool useBlur;

  /// Visual treatment for the search pill and action icons.
  final OneUiSearchBarStyle style;

  /// Overrides the hint and query typography without changing the bar size.
  /// The standard SESL search field uses 21sp; the compact background variant uses 17sp.
  final TextStyle? textStyle;

  /// Uses the 52dp compact floating field. Its hint is emphasised and
  /// its action icons keep their foreground color in the Galaxy AI style.
  final bool compact;

  /// Whether to show the optional leading search icon.
  final bool showLeadingIcon;

  /// Accessible names for the microphone and clear actions.
  final String voiceLabel, clearLabel;

  /// Whether to display a microphone even without a voice callback.
  final bool showVoiceIcon;

  /// Invoked when the microphone is activated; also makes it visible.
  final VoidCallback? onVoicePressed;

  @override
  State<OneUiSearchBar> createState() => _OneUiSearchBarState();
}

class _OneUiSearchBarState extends State<OneUiSearchBar> {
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
  }

  @override
  void didUpdateWidget(OneUiSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      final value = _controller.value;
      _controller.removeListener(_refresh);
      if (oldWidget.controller == null) _controller.dispose();
      _controller = widget.controller ?? TextEditingController.fromValue(value);
      _controller.addListener(_refresh);
    }
    if (oldWidget.focusNode != widget.focusNode) {
      if (oldWidget.focusNode == null) _focus.dispose();
      _focus = widget.focusNode ?? FocusNode();
    }
    if (!widget.enabled && _focus.hasFocus) _focus.unfocus();
  }

  @override
  void dispose() {
    _controller.removeListener(_refresh);
    if (widget.controller == null) _controller.dispose();
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
    widget.onClear?.call();
    _editor.currentState?.requestKeyboard();
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final compact = widget.compact;
    final body = theme.textTheme.body;
    // Keep app-specific body typography supplied by existing themes.
    final defaultStyle = compact
        ? theme.textTheme.subheadingEmphasised.copyWith(fontSize: 17)
        : body.fontSize == OneUiTypography.body.fontSize &&
              body.fontWeight == OneUiTypography.body.fontWeight &&
              body.fontVariations == null
        ? body.copyWith(fontSize: 21, fontWeight: FontWeight.w600)
        : body;
    final style = defaultStyle.merge(widget.textStyle);
    final gradient = _searchGradient(colors, widget.style, compact);
    final iconGradient = compact ? null : gradient;
    final content = SizedBox(
      height: _searchPlateHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final scale = (width / (compact ? 200 : 176)).clamp(0.0, 1.0);
          return Padding(
            padding: EdgeInsetsDirectional.only(
              start: 16 * scale,
              end: 2 * scale,
              top: compact ? 1 : 0,
            ),
            child: Row(
              children: [
                if (widget.showLeadingIcon) ...[
                  GestureDetector(
                    onTap: widget.enabled
                        ? () => _editor.currentState?.requestKeyboard()
                        : null,
                    child: _gradientForeground(
                      iconGradient,
                      OneUiIcon(
                        compact ? OneUiIcons.searchCompact : OneUiIcons.search,
                        size: 24 * scale,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  SizedBox(width: 8 * scale),
                ],
                Expanded(child: _input(style, colors, gradient)),
                if (_controller.text.isNotEmpty)
                  OneUiTappable(
                    semanticsLabel: widget.clearLabel,
                    borderRadius: OneUiRadius.pillBorder,
                    onTap: widget.enabled ? _clear : null,
                    child: SizedBox(
                      width: 36 * scale,
                      height: 36,
                      child: Center(
                        child: _gradientForeground(
                          iconGradient,
                          OneUiIcon(
                            OneUiIcons.close,
                            size: 20 * scale,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (widget.showVoiceIcon || widget.onVoicePressed != null)
                  _SearchVoiceButton(
                    gradient: iconGradient,
                    compact: compact,
                    label: widget.voiceLabel,
                    slotWidth: (compact ? 36 : 40) * scale,
                    verticalOffset: compact ? 1 / 9 : 0,
                    size: 24 * scale,
                    onPressed: widget.enabled ? widget.onVoicePressed : null,
                  ),
                if (widget.trailing != null)
                  ExcludeFocus(
                    excluding: !widget.enabled,
                    child: IgnorePointer(
                      ignoring: !widget.enabled,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: width * .22),
                        child: widget.trailing!,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
    final field = Opacity(
      opacity: widget.enabled ? 1 : OneUiColors.disabledAlpha,
      child: _searchSurface(
        colors,
        gradient,
        widget.useBlur,
        content,
        compact: compact,
      ),
    );
    if (!compact) return field;
    final route = ModalRoute.of(context);
    if (route is! OneUiPageRoute || !route.isSearch) return field;
    final reduced = OneUiMotion.reduceMotionOf(context);
    // Keep the two actions at their natural size while the field widens.
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (!width.isFinite) return field;
        final from = width.clamp(0.0, _compactWidth);
        final animation = route.animation!;
        return AnimatedBuilder(
          animation: animation,
          child: field,
          builder: (context, child) {
            final t = reduced
                ? 1.0
                : const Cubic(.16, 1, .3, 1).transform(animation.value);
            return Align(
              heightFactor: 1,
              child: SizedBox(width: from + (width - from) * t, child: child),
            );
          },
        );
      },
    );
  }

  Widget _input(
    TextStyle style,
    OneUiColorScheme colors,
    LinearGradient? gradient,
  ) {
    final useSystemHint =
        widget.compact &&
        style.fontVariations == null &&
        style.fontWeight == FontWeight.w600 &&
        OneUiTypography.usesNarrowHangul(style, text: widget.hintText);
    final hintStyle = useSystemHint
        ? style.copyWith(fontVariations: const [FontVariation('wght', 620)])
        : style;
    return Transform.translate(
      offset: Offset(0, widget.compact ? 1 / 3 : 0),
      child: Semantics(
        label: widget.hintText,
        enabled: widget.enabled,
        child: ExcludeFocus(
          excluding: !widget.enabled,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapUp: widget.enabled
                ? (details) {
                    _editor.currentState?.renderEditable.selectPositionAt(
                      from: details.globalPosition,
                      cause: SelectionChangedCause.tap,
                    );
                    _editor.currentState?.requestKeyboard();
                  }
                : null,
            child: Stack(
              alignment: AlignmentDirectional.centerStart,
              children: [
                if (_controller.text.isEmpty)
                  IgnorePointer(
                    child: ExcludeSemantics(
                      child: _gradientForeground(
                        gradient,
                        Text(
                          widget.hintText,
                          style: hintStyle.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                IgnorePointer(
                  ignoring: !widget.enabled,
                  child: LayoutBuilder(
                    builder: (context, constraints) => EditableText(
                      key: _editor,
                      controller: _controller,
                      focusNode: _focus,
                      style: gradient == null
                          ? style
                          : style.copyWith(
                              foreground: Paint()
                                ..shader = gradient.createShader(
                                  Rect.fromLTWH(
                                    0,
                                    0,
                                    constraints.maxWidth,
                                    style.fontSize ?? 16,
                                  ),
                                  textDirection: Directionality.of(context),
                                ),
                            ),
                      cursorColor: colors.primary,
                      backgroundCursorColor: colors.secondary,
                      keyboardAppearance: colors.brightness,
                      selectionColor: colors.primary.withValues(alpha: .25),
                      autofocus: widget.autofocus && widget.enabled,
                      readOnly: !widget.enabled,
                      enableInteractiveSelection: widget.enabled,
                      textInputAction: TextInputAction.search,
                      onChanged: widget.enabled ? widget.onChanged : null,
                      onSubmitted: widget.enabled ? widget.onSubmitted : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// SESL search plate geometry.
const _compactWidth = 245.0;
const _searchPlateHeight = 52.0;
const _searchPlateRadius = BorderRadius.all(Radius.circular(26));
// 26.5px after the 40dp microphone slot on a 3x Galaxy display.
const _compactEndPadding = 53 / 6;

/// A compact search trigger that expands into an editable search bar.
class OneUiCollapsedSearch extends StatefulWidget {
  /// Creates an expanding search pill. Omit [expanded] for local state, or
  /// update it from [onExpandedChanged] to control expansion from the parent.
  const OneUiCollapsedSearch({
    super.key,
    this.expanded,
    this.onExpandedChanged,
    this.hintText = 'Search',
    this.controller,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.trailing,
    this.enabled = true,
    this.useBlur = false,
    this.cancelLabel = 'Cancel search',
    this.compact = false,
    this.style = OneUiSearchBarStyle.standard,
    this.voiceLabel = 'Voice search',
    this.clearLabel = 'Clear search',
    this.showVoiceIcon = true,
    this.onVoicePressed,
  });

  /// Externally controlled opening state. Null lets the widget manage its own
  /// state.
  final bool? expanded;

  /// Called when the user requests to open or close the search editor.
  final ValueChanged<bool>? onExpandedChanged;

  /// Placeholder in the expanded editor.
  final String hintText;

  /// Accessible name for the button that returns to the collapsed state.
  final String cancelLabel;

  /// Centers the shorter search pill used at the bottom of My Files.
  final bool compact;

  /// Caller-owned query controller shared by both states of the search.
  final TextEditingController? controller;

  /// Caller-owned focus node for the expanded editor.
  final FocusNode? focusNode;

  /// Reports edits to the expanded query, including clearing it.
  final ValueChanged<String>? onChanged;

  /// Reports the current query when the keyboard search action is used.
  final ValueChanged<String>? onSubmitted;

  /// Called after the user clears the query in the expanded editor.
  final VoidCallback? onClear;

  /// Optional trailing control, such as a filter button, carried across both
  /// states.
  final Widget? trailing;

  /// Allows opening, editing, and activating the bar's actions.
  final bool enabled;

  /// Requests a glass search surface where the theme allows blur.
  final bool useBlur;

  /// Visual treatment used in both the collapsed and expanded states.
  final OneUiSearchBarStyle style;

  /// Accessible names for the microphone and clear actions.
  final String voiceLabel, clearLabel;

  /// Whether to display a microphone even without a voice callback.
  final bool showVoiceIcon;

  /// Invoked when the microphone is activated in either search state.
  final VoidCallback? onVoicePressed;

  @override
  State<OneUiCollapsedSearch> createState() => _OneUiCollapsedSearchState();
}

class _OneUiCollapsedSearchState extends State<OneUiCollapsedSearch>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;
  late TextEditingController _controller;
  late FocusNode _focus;
  late final AnimationController _progress = AnimationController(
    vsync: this,
    value: _open ? 1 : 0,
  );
  bool get _open => widget.expanded ?? _expanded;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _focus = widget.focusNode ?? FocusNode();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (OneUiMotion.reduceMotionOf(context)) _progress.value = _open ? 1 : 0;
  }

  @override
  void didUpdateWidget(OneUiCollapsedSearch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      final value = _controller.value;
      if (oldWidget.controller == null) _controller.dispose();
      _controller = widget.controller ?? TextEditingController.fromValue(value);
    }
    if (oldWidget.focusNode != widget.focusNode) {
      if (oldWidget.focusNode == null) _focus.dispose();
      _focus = widget.focusNode ?? FocusNode();
    }
    if (!_open || !widget.enabled) _focus.unfocus();
    if ((oldWidget.expanded ?? _expanded) != _open) _animate();
  }

  @override
  void dispose() {
    _progress.dispose();
    if (widget.controller == null) _controller.dispose();
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  void _change(bool value) {
    if (!widget.enabled) return;
    if (widget.expanded == null && _expanded != value) {
      setState(() => _expanded = value);
      _animate();
    }
    if (!value && !_open) _focus.unfocus();
    widget.onExpandedChanged?.call(value);
  }

  void _animate() {
    final target = _open ? 1.0 : 0.0;
    final duration = OneUiMotion.resolveDuration(context, OneUiMotion.normal);
    if (duration == Duration.zero) {
      _progress.value = target;
    } else {
      _progress.animateTo(
        target,
        duration: duration,
        curve: OneUiMotion.standard,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final fullWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : 392.0;
        final preferredWidth = widget.compact ? _compactWidth : 275.0;
        final collapsedWidth = fullWidth.clamp(0.0, preferredWidth);
        return Align(
          alignment: widget.compact
              ? Alignment.center
              : AlignmentDirectional.centerStart,
          heightFactor: widget.compact ? 1 : null,
          child: AnimatedBuilder(
            animation: _progress,
            builder: (context, child) {
              final progress = _progress.value;
              final width =
                  collapsedWidth + (fullWidth - collapsedWidth) * progress;
              final leadingWidth = (width / 2).clamp(0.0, 40.0) * progress;
              final contentWidth = width - leadingWidth;
              return SizedBox(
                key: const ValueKey('one-ui-collapsed-search-track'),
                width: width,
                height: _searchPlateHeight,
                child: Row(
                  children: [
                    _backButton(leadingWidth, progress),
                    Expanded(
                      child: _open
                          ? OneUiSearchBar(
                              hintText: widget.hintText,
                              controller: _controller,
                              focusNode: _focus,
                              onChanged: widget.onChanged,
                              onSubmitted: widget.onSubmitted,
                              onClear: widget.onClear,
                              trailing: widget.trailing,
                              autofocus: true,
                              enabled: widget.enabled,
                              useBlur: widget.useBlur,
                              style: widget.style,
                              showVoiceIcon: widget.showVoiceIcon,
                              voiceLabel: widget.voiceLabel,
                              clearLabel: widget.clearLabel,
                              onVoicePressed: widget.onVoicePressed,
                            )
                          : _closed(context, contentWidth),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _backButton(double leadingWidth, double progress) => SizedBox(
    width: leadingWidth,
    child: ClipRect(
      child: OverflowBox(
        minWidth: 40,
        maxWidth: 40,
        alignment: AlignmentDirectional.centerEnd.resolve(
          Directionality.of(context),
        ),
        child: Opacity(
          opacity: progress,
          child: ExcludeSemantics(
            excluding: !_open,
            child: OneUiTappable(
              onTap: widget.enabled && _open ? () => _change(false) : null,
              semanticsLabel: widget.cancelLabel,
              borderRadius: OneUiRadius.pillBorder,
              child: const SizedBox.square(
                dimension: 40,
                child: Center(child: OneUiIcon(OneUiIcons.back)),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _triggerLabel(
    BuildContext context,
    Color hintColor,
    LinearGradient? gradient,
    double scale,
  ) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final compact = widget.compact;
    return OneUiTappable(
      onTap: widget.enabled ? () => _change(true) : null,
      semanticsLabel: widget.hintText,
      borderRadius: OneUiRadius.pillBorder,
      child: Container(
        height: _searchPlateHeight,
        padding: EdgeInsetsDirectional.only(
          start: (compact ? 16.5 : 20) * scale,
          end: 8 * scale,
          bottom: compact ? 1 / 3 : 0,
        ),
        child: Row(
          children: [
            _gradientForeground(
              gradient,
              OneUiIcon(
                compact ? OneUiIcons.searchCompact : OneUiIcons.search,
                size: 24 * scale,
                color: compact ? hintColor : colors.onSurface,
              ),
            ),
            SizedBox(width: (compact ? 6 : 7) * scale),
            Expanded(
              child: ExcludeSemantics(
                child: Padding(
                  padding: EdgeInsets.only(top: compact ? 2 / 3 : 0),
                  child: _gradientForeground(
                    gradient,
                    Text(
                      widget.hintText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.subheadingEmphasised.copyWith(
                        color: hintColor,
                        fontSize: widget.compact ? 17 : 21,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _closed(BuildContext context, double contentWidth) {
    final compact = widget.compact;
    final scale = (contentWidth / (widget.trailing == null ? 132 : 164)).clamp(
      0.0,
      1.0,
    );
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final hintColor = colors.onSurfaceVariant;
    final gradient = _searchGradient(colors, widget.style, compact);

    return Opacity(
      opacity: widget.enabled ? 1 : OneUiColors.disabledAlpha,
      child: _searchSurface(
        colors,
        gradient,
        widget.useBlur,
        Padding(
          padding: EdgeInsetsDirectional.only(
            end: (compact ? _compactEndPadding : 16) * scale,
          ),
          child: Row(
            children: [
              Expanded(
                child: _triggerLabel(context, hintColor, gradient, scale),
              ),
              if (widget.showVoiceIcon || widget.onVoicePressed != null)
                _SearchVoiceButton(
                  gradient: compact ? null : gradient,
                  compact: compact,
                  label: widget.voiceLabel,
                  size: (compact ? 24 : 32) * scale,
                  slotWidth: 40 * scale,
                  verticalOffset: compact ? -1 / 6 : 0,
                  onPressed: widget.enabled ? widget.onVoicePressed : null,
                ),
              if (widget.trailing != null)
                ExcludeFocus(
                  excluding: !widget.enabled,
                  child: IgnorePointer(
                    ignoring: !widget.enabled,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: contentWidth * .22),
                      child: widget.trailing!,
                    ),
                  ),
                ),
            ],
          ),
        ),
        compact: compact,
      ),
    );
  }
}

// The floating My Files hint moves from violet through blue to aqua.
// Keep the caller's gradient when the app supplies its own color scheme.
const _compactGradient = LinearGradient(
  begin: AlignmentDirectional.centerStart,
  end: AlignmentDirectional.centerEnd,
  colors: [
    Color(0xFF785CF0),
    Color(0xFF377FFF),
    Color(0xFF31B1FF),
    Color(0xFF79CACC),
  ],
  stops: [0, .38, .80, 1],
);

LinearGradient? _searchGradient(
  OneUiColorScheme colors,
  OneUiSearchBarStyle style,
  bool compact,
) {
  if (style != OneUiSearchBarStyle.galaxyAi) return null;
  if (compact && colors.galaxyAiGradient == OneUiColors.galaxyAiGradient) {
    return _compactGradient;
  }
  return colors.galaxyAiGradient;
}

Widget _gradientForeground(LinearGradient? gradient, Widget child) =>
    gradient == null
    ? child
    : Builder(
        builder: (context) => ShaderMask(
          shaderCallback: (bounds) => gradient.createShader(
            bounds,
            textDirection: Directionality.of(context),
          ),
          blendMode: BlendMode.srcIn,
          child: child,
        ),
      );

Widget _searchSurface(
  OneUiColorScheme colors,
  LinearGradient? gradient,
  bool useBlur,
  Widget child, {
  required bool compact,
}) {
  final dark = colors.brightness == Brightness.dark;
  final fillColor = dark
      ? OneUiColors.darkComponent
      : OneUiColors.lightForeground;
  final content = DecoratedBox(
    decoration: BoxDecoration(
      color: useBlur || gradient != null ? null : fillColor,
      border: compact ? Border.all(color: colors.divider, width: 0.5) : null,
      boxShadow: compact && !useBlur
          ? const [
              BoxShadow(
                color: Color(0x19000000),
                offset: Offset(0, 2),
                blurRadius: 7,
              ),
            ]
          : null,
      gradient: gradient == null
          ? null
          : !useBlur && !dark && gradient == _compactGradient
          ? const LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
              colors: [Color(0xFFF3F0FF), Color(0xFFE5F2FF), Color(0xFFEDFFFB)],
            )
          : LinearGradient(
              begin: gradient.begin,
              end: gradient.end,
              stops: gradient.stops,
              tileMode: gradient.tileMode,
              transform: gradient.transform,
              colors: [
                for (final color in gradient.colors)
                  if (useBlur)
                    color.withValues(alpha: .12)
                  else
                    Color.alphaBlend(color.withValues(alpha: .12), fillColor),
              ],
            ),
      borderRadius: _searchPlateRadius,
    ),
    child: child,
  );
  return useBlur
      ? OneUiBlurSurface(
          shape: const RoundedRectangleBorder(borderRadius: _searchPlateRadius),
          child: content,
        )
      : content;
}

class _SearchVoiceButton extends StatelessWidget {
  const _SearchVoiceButton({
    required this.gradient,
    required this.onPressed,
    required this.compact,
    required this.label,
    this.size = 24,
    this.slotWidth = 40,
    this.verticalOffset = 0,
  });
  final bool compact;
  final String label;
  final double size;
  final double slotWidth;
  final double verticalOffset;

  final LinearGradient? gradient;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OneUiTappable(
    semanticsLabel: label,
    borderRadius: OneUiRadius.pillBorder,
    onTap: onPressed,
    child: SizedBox(
      width: slotWidth,
      height: 40,
      child: Center(
        child: Transform.translate(
          offset: Offset(0, verticalOffset),
          child: _gradientForeground(
            gradient,
            OneUiIcon(
              compact ? OneUiIcons.searchVoice : OneUiIcons.mic,
              size: size,
              color: compact
                  ? (OneUiTheme.of(context).isDark
                        ? OneUiColors.lightContainerBackground
                        : const Color(0xFF252528))
                  : OneUiTheme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    ),
  );
}
