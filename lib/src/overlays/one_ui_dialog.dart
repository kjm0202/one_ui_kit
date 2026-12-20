import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../app/route_motion.dart';
import '../foundation/foundation.dart';
import '../inputs/one_ui_checkbox.dart';
import '../inputs/one_ui_radio_indicator.dart';
import '../inputs/one_ui_text_field.dart';
import 'dialog_actions.dart';

export 'dialog_actions.dart' show OneUiDialogAction, OneUiDialogActionsAxis;

/// Layout and surface treatment for the dialog's content and actions.
enum OneUiDialogStyle {
  /// Translucent dialog with a blurred backdrop when enabled by the theme.
  modern,

  /// Opaque dialog with the same geometry as [modern] and the SESL window surface.
  legacy,

  /// Full-width selection rows above a separate confirmation area.
  appFilter,

  /// Calendar layout with an opaque surface and a dedicated action footer.
  datePicker,

  /// Prompt layout with room for an editor, keyboard inset, and confirmation.
  textInput,
}

/// A bottom-aligned One UI dialog with optional content and action slots.
class OneUiDialog extends StatelessWidget {
  /// Creates a dialog surface. Use [showOneUiDialog] to present it on a route
  /// with a dismissible barrier and a typed result.
  const OneUiDialog({
    super.key,
    this.style = OneUiDialogStyle.modern,
    this.icon,
    this.title,
    this.titleWidget,
    this.description,
    this.descriptionWidget,
    this.extraContent,
    this.actions = const [],
    this.actionsAxis = OneUiDialogActionsAxis.horizontal,
    this.alignment = Alignment.bottomCenter,
  });

  /// Controls the surface, heading layout, and action treatment.
  final OneUiDialogStyle style;

  /// Optional centered illustration or glyph above the heading.
  final Widget? icon;

  /// Dialog heading. [titleWidget] takes precedence when supplied.
  final String? title;

  /// Custom heading that replaces [title].
  final Widget? titleWidget;

  /// Supporting message below the heading. [descriptionWidget] takes
  /// precedence.
  final String? description;

  /// Custom supporting content in place of [description].
  final Widget? descriptionWidget;

  /// Additional dialog body. App filters use the full width for tappable rows.
  final Widget? extraContent;

  /// Actions displayed below the body. Each callback controls whether to
  /// close the route.
  final List<OneUiDialogAction> actions;

  /// Whether to lay out [actions] in a row or a column.
  final OneUiDialogActionsAxis actionsAxis;

  /// Position within the safe dialog area when a route hasn't supplied its
  /// own alignment.
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final filter = style == OneUiDialogStyle.appFilter;
    final datePicker = style == OneUiDialogStyle.datePicker;
    final standard =
        style == OneUiDialogStyle.modern || style == OneUiDialogStyle.legacy;
    final list = standard && extraContent is _AlertChoices;
    final spacing = standard || datePicker
        ? AlertSpacing.forWindow(MediaQuery.sizeOf(context))
        : const AlertSpacing();
    final modern = style != OneUiDialogStyle.legacy;
    final blur =
        modern &&
        !datePicker &&
        theme.blurEnabled &&
        !MediaQuery.highContrastOf(context);
    final titleContent = titleWidget ?? (title == null ? null : Text(title!));
    final descriptionContent =
        descriptionWidget ?? (description == null ? null : Text(description!));
    final heading = <Widget>[
      if (icon != null) Align(alignment: Alignment.center, child: icon),
      if (titleContent != null)
        Padding(
          padding: EdgeInsets.only(
            bottom:
                standard &&
                    (list || extraContent == null || descriptionContent != null)
                ? spacing.titleBottom
                : 0,
          ),
          child: Semantics(
            header: true,
            child: DefaultTextStyle(
              style: dialogHeading(theme),
              child: titleContent,
            ),
          ),
        ),
      if (descriptionContent != null)
        Padding(
          // SESL puts the title-to-message gap on title_template alone.
          padding: EdgeInsets.only(
            bottom: standard ? spacing.messageBottom : 0,
          ),
          child: DefaultTextStyle(
            style: dialogText(theme.textTheme.body).copyWith(
              height: 23 / 14,
              color: MediaQuery.highContrastOf(context)
                  ? null
                  : theme.isDark
                  ? const Color(0xFFE9E9EC)
                  : const Color(0xFF252528),
            ),
            child: descriptionContent,
          ),
        ),
    ];
    final content = <Widget>[
      for (final item in heading)
        if (filter || list)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: filter ? 24 : 4),
            child: item,
          )
        else
          item,
      if (datePicker && extraContent != null)
        Center(
          child: ConstrainedBox(
            // sesl_date_picker_dialog uses sesl_picker_dialog_width. The
            // two 15dp calendar margins are already in the surface padding.
            constraints: BoxConstraints(
              maxWidth: switch (MediaQuery.sizeOf(context).shortestSide) {
                >= 673 => 310,
                >= 480 => 270,
                _ => double.infinity,
              },
            ),
            child: extraContent!,
          ),
        )
      else if (standard && !list && extraContent != null)
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Align(
            alignment: AlignmentDirectional.topStart,
            heightFactor: 1,
            child: SizedBox(width: double.infinity, child: extraContent),
          ),
        )
      else
        ?extraContent,
    ];
    final actionInset = switch (style) {
      OneUiDialogStyle.appFilter => 24.0,
      OneUiDialogStyle.datePicker => 9.0,
      OneUiDialogStyle.textInput => 5.0,
      _ => list ? 4.0 : 0.0,
    };
    final contentGap = switch (style) {
      OneUiDialogStyle.appFilter => 12.0,
      OneUiDialogStyle.textInput || OneUiDialogStyle.datePicker => 10.0,
      _ => 0.0,
    };
    final actionGap = switch (style) {
      OneUiDialogStyle.datePicker => 4.0,
      OneUiDialogStyle.appFilter => 12.0,
      OneUiDialogStyle.textInput => 20.0,
      _ => 0.0,
    };
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, item) in content.indexed) ...[
          if (index > 0) SizedBox(height: contentGap),
          item,
        ],
      ],
    );

    return SafeArea(
      minimum: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          spacing.inset,
          8,
          spacing.inset,
          MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Align(
          alignment: _DialogAlignment.maybeOf(context) ?? alignment,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: _dialogMaxWidth(context)),
            child: OneUiBlurSurface(
              cacheDuringTransition: true,
              borderRadius: OneUiRadius.dialogBorder,
              shape: const RoundedRectangleBorder(
                borderRadius: OneUiRadius.dialogBorder,
              ),
              borderSide: BorderSide.none,
              shadows: modern
                  ? OneUiElevation.large.shadowsFor(
                      theme.colorScheme.brightness,
                    )
                  : null,
              enableBlur: blur,
              color: _dialogSurface(theme, style, blur: blur),
              padding: switch (style) {
                OneUiDialogStyle.appFilter => const EdgeInsets.only(
                  top: 24,
                  bottom: 20,
                ),
                OneUiDialogStyle.datePicker => EdgeInsets.fromLTRB(
                  15,
                  20,
                  15,
                  spacing.actionsBottom,
                ),
                OneUiDialogStyle.textInput => const EdgeInsets.fromLTRB(
                  19,
                  24,
                  19,
                  20,
                ),
                _ when list => EdgeInsets.fromLTRB(
                  20,
                  spacing.top,
                  20,
                  actions.isEmpty ? 0 : spacing.actionsBottom,
                ),
                _ => EdgeInsets.fromLTRB(
                  24,
                  // AlertController removes middlePanel top padding when
                  // the custom panel supplies the entire body.
                  heading.isEmpty && extraContent != null ? 0 : spacing.top,
                  24,
                  actions.isEmpty ? 0 : spacing.actionsBottom,
                ),
              },
              child: LayoutBuilder(
                builder: (context, constraints) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (content.isNotEmpty)
                      Flexible(
                        child: SingleChildScrollView(
                          primary: false,
                          child: body,
                        ),
                      ),
                    if (actions.isNotEmpty)
                      // Keep actions visible while the message scrolls. Large
                      // action stacks must also leave room for the message.
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight:
                              constraints.maxHeight *
                              (content.isEmpty ? 1 : .65),
                        ),
                        child: SingleChildScrollView(
                          primary: false,
                          padding: EdgeInsets.fromLTRB(
                            actionInset,
                            content.isEmpty ? 0 : actionGap,
                            actionInset,
                            0,
                          ),
                          child: DialogActions(
                            actions: actions,
                            axis: actionsAxis,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// SESL supplies both widths; use the existing adaptive compact breakpoint.
double _dialogMaxWidth(BuildContext context) =>
    OneUiBreakpoints.isCompact(context) ? 380 : 420;

Color _dialogSurface(
  OneUiThemeData theme,
  OneUiDialogStyle style, {
  required bool blur,
}) {
  if (style == OneUiDialogStyle.legacy && !theme.isDark) {
    return OneUiColors.lightForeground;
  }
  final colors = theme.colorScheme;
  if (blur) {
    final defaultTint = theme.isDark
        ? OneUiColors.darkBlurTint
        : OneUiColors.lightBlurTint;
    if (colors.blurTint != defaultTint) return colors.blurTint;
    return theme.isDark ? const Color(0xD43F3F3F) : const Color(0xBFFBFBFD);
  }
  final defaultSurface = theme.isDark
      ? OneUiColors.darkContainerBackground
      : OneUiColors.lightContainerBackground;
  if (style != OneUiDialogStyle.datePicker &&
      colors.containerBackground != defaultSurface) {
    return colors.containerBackground;
  }
  return theme.isDark
      ? OneUiColors.darkForeground
      : OneUiColors.lightForeground;
}

class _DialogAlignment extends InheritedWidget {
  const _DialogAlignment({required this.alignment, required super.child});
  final AlignmentGeometry alignment;

  static AlignmentGeometry? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_DialogAlignment>()?.alignment;

  @override
  bool updateShouldNotify(_DialogAlignment oldWidget) =>
      alignment != oldWidget.alignment;
}

/// Presents a modal dialog and returns the value passed to [Navigator.pop].
///
/// Use the builder's context when closing the dialog. The launching context
/// supplies inherited themes, even when [useRootNavigator] selects a
/// navigator outside that subtree. Barrier and back dismissal return null.
///
/// ```dart
/// Future<bool> confirmRemoval(BuildContext context) async {
///   final remove = await showOneUiDialog<bool>(
///     context: context,
///     builder: (dialogContext) => OneUiDialog(
///       title: 'Remove this item?',
///       actions: [
///         OneUiDialogAction(
///           label: 'Cancel',
///           onPressed: () => Navigator.of(dialogContext).pop(false),
///         ),
///         OneUiDialogAction(
///           label: 'Remove',
///           isDestructive: true,
///           onPressed: () => Navigator.of(dialogContext).pop(true),
///         ),
///       ],
///     ),
///   );
///   return remove == true;
/// }
/// ```
Future<T?> showOneUiDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  String barrierLabel = 'Dismiss',
  Color? barrierColor,
  AlignmentGeometry alignment = Alignment.bottomCenter,
  bool useRootNavigator = true,
}) {
  final theme = OneUiTheme.of(context);
  final scrim = theme.colorScheme.scrim;
  // Base.V7.ThemeOverlay.AppCompat.[Light.]Dialog sets backgroundDimAmount
  // to .18 in light mode and .65 in dark mode, including picker dialogs.
  final defaultScrim = theme.isDark
      ? OneUiColors.darkScrim
      : OneUiColors.lightScrim;
  final dialogScrim = theme.isDark
      ? const Color(0xA6000000)
      : const Color(0x2E000000);
  final direction = Directionality.of(context);
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  return navigator.push(
    _OneUiDialogRoute<T>(
      source: context,
      target: navigator,
      barrierDismissible: barrierDismissible,
      barrierLabel: barrierLabel,
      barrierColor:
          barrierColor ?? (scrim == defaultScrim ? dialogScrim : scrim),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, _, _) => themes.wrap(
        Directionality(
          textDirection: direction,
          child: _DialogAlignment(
            alignment: alignment,
            child: Align(
              alignment: alignment,
              child: Builder(builder: builder),
            ),
          ),
        ),
      ),
    ),
  );
}

class _OneUiDialogRoute<T> extends MotionPopupRoute<T> {
  _OneUiDialogRoute({
    required super.source,
    required super.target,
    required super.pageBuilder,
    required super.barrierColor,
    required super.barrierLabel,
    required super.barrierDismissible,
    required super.transitionDuration,
  });

  // On the S25 the scrim fades linearly for 300ms in either direction.
  // The content travels the same distance independently of screen height.
  @override
  Curve get barrierCurve => Curves.linear;

  static const _fadeIn = Interval(0, 150 / 300, curve: OneUiMotion.sineOut80);
  static const _fadeOut = Interval(0, 100 / 300);

  CurvedAnimation? _opacity;
  CurvedAnimation? _position;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (transitionDuration == Duration.zero ||
        OneUiMotion.reduceMotionOf(context)) {
      return Offstage(
        offstage: animation.status == AnimationStatus.reverse,
        child: child,
      );
    }
    // Retain the active curve when a tap dismisses an entering dialog.
    final position = _position ??= CurvedAnimation(
      parent: animation,
      curve: OneUiMotion.sineOut80,
      reverseCurve: OneUiMotion.sineOut80.flipped,
    );
    return FadeTransition(
      opacity: _opacity ??= CurvedAnimation(
        parent: animation,
        curve: _fadeIn,
        reverseCurve: _fadeOut.flipped,
      ),
      child: AnimatedBuilder(
        animation: position,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, 32 * (1 - position.value)),
          child: child,
        ),
        child: child,
      ),
    );
  }

  @override
  void dispose() {
    _opacity?.dispose();
    _position?.dispose();
    super.dispose();
  }
}

/// A selectable entry in a single-choice dialog.
@immutable
class OneUiSelectionOption<T> {
  /// Creates a choice with a value for the caller and a label for the user.
  const OneUiSelectionOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.leading,
    this.enabled = true,
  });

  /// Value reported when this choice is selected. Use distinct values within
  /// a list.
  final T value;

  /// Primary text of the choice.
  final String label;

  /// Optional explanation below the primary label.
  final String? subtitle;

  /// Optional widget before the label and subtitle.
  final Widget? leading;

  /// Allows the row to be selected. Disabled options remain visible.
  final bool enabled;
}

/// A selection list that returns the tapped value by default.
class OneUiSelectionDialog<T> extends StatelessWidget {
  /// Creates a single-choice list. Add [confirmLabel] to stage the selection
  /// and return it only on confirmation.
  const OneUiSelectionDialog({
    super.key,
    this.title,
    required this.options,
    this.selectedValue,
    this.onSelected,
    this.cancelLabel,
    this.confirmLabel,
    this.onCancel,
    OneUiDialogStyle? style,
    this.showRadioIndicators = true,
    bool? showDividers,
  }) : style =
           style ??
           (confirmLabel == null
               ? OneUiDialogStyle.modern
               : OneUiDialogStyle.appFilter),
       showDividers = showDividers ?? false,
       _isMenu = false;

  /// Creates the compact, blurred One UI selection menu without radio
  /// indicators, row dividers or a separate cancel action.
  const OneUiSelectionDialog.menu({
    super.key,
    this.title,
    required this.options,
    this.selectedValue,
    this.onSelected,
  }) : cancelLabel = null,
       confirmLabel = null,
       onCancel = null,
       style = OneUiDialogStyle.modern,
       showRadioIndicators = false,
       showDividers = false,
       _isMenu = true;

  /// Optional heading above the options.
  final String? title;

  /// Available choices, in display order.
  final List<OneUiSelectionOption<T>> options;

  /// Value whose option is initially selected. Null leaves the selection
  /// empty for non-null values.
  final T? selectedValue;

  /// Receives the chosen value, after confirmation when applicable. With no
  /// callback, the dialog route pops with the value.
  final ValueChanged<T>? onSelected;

  /// Text for the optional cancel action. Null omits the button.
  final String? cancelLabel;

  /// Stages row selections until this action is pressed, like a Galaxy app filter.
  final String? confirmLabel;

  /// Overrides the default cancel action that closes the dialog without a
  /// value.
  final VoidCallback? onCancel;

  /// Surface treatment. Defaults to the app filter style when [confirmLabel]
  /// is provided.
  final OneUiDialogStyle style;

  /// Shows a radio indicator on each choice. A row can still show selection
  /// through emphasis when this is false.
  final bool showRadioIndicators;

  /// Inserts separators between choices in the dialog list.
  final bool showDividers;
  final bool _isMenu;

  @override
  Widget build(BuildContext context) {
    if (confirmLabel != null) return _ConfirmedSelection<T>(dialog: this);
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final plain = !_isMenu && _plainChoices(style, options);
    final rows = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0 && showDividers)
            SizedBox(
              height: 1 / MediaQuery.devicePixelRatioOf(context),
              width: double.infinity,
              child: ColoredBox(color: colors.divider),
            ),
          if (i > 0 && _isMenu) const SizedBox(height: 16),
          _SelectionRow<T>(
            option: options[i],
            selected: options[i].value == selectedValue,
            showRadioIndicator: showRadioIndicators,
            compact: _isMenu,
            plain: plain,
            filter: style == OneUiDialogStyle.appFilter,
            onTap: () {
              final value = options[i].value;
              if (onSelected != null) {
                onSelected!(value);
              } else {
                Navigator.of(context).pop<T>(value);
              }
            },
          ),
        ],
      ],
    );
    if (_isMenu) {
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            20 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Align(
            alignment:
                _DialogAlignment.maybeOf(context) ?? Alignment.bottomCenter,
            child: OneUiBlurSurface(
              cacheDuringTransition: true,
              constraints: const BoxConstraints(maxWidth: 354),
              width: double.infinity,
              borderRadius: OneUiRadius.popupBorder,
              color:
                  (theme.isDark
                          ? const Color(0xFF000000)
                          : const Color(0xFFFFFFFF))
                      .withValues(alpha: 0.5),
              padding: const EdgeInsets.all(24),
              child: SingleChildScrollView(
                primary: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (title != null) ...[
                      Semantics(
                        header: true,
                        child: Text(
                          title!,
                          style: theme.textTheme.subtitle.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (options.isNotEmpty) const SizedBox(height: 24),
                    ],
                    rows,
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return OneUiDialog(
      style: style,
      title: title,
      extraContent: plain
          ? _AlertChoices(hasButton: cancelLabel != null, child: rows)
          : cancelLabel == null &&
                (style == OneUiDialogStyle.modern ||
                    style == OneUiDialogStyle.legacy)
          ? Padding(padding: const EdgeInsets.only(bottom: 24), child: rows)
          : rows,
      actions: [
        if (cancelLabel != null)
          OneUiDialogAction(
            label: cancelLabel!,
            onPressed: onCancel ?? () => Navigator.of(context).pop(),
          ),
      ],
    );
  }
}

bool _plainChoices<T>(
  OneUiDialogStyle style,
  List<OneUiSelectionOption<T>> options,
) =>
    (style == OneUiDialogStyle.modern || style == OneUiDialogStyle.legacy) &&
    options.every(
      (option) => option.leading == null && option.subtitle == null,
    );

// RecycleListView sits in contentPanel, not the custom view slot.
class _AlertChoices extends StatelessWidget {
  const _AlertChoices({required this.hasButton, required this.child});
  final bool hasButton;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final bottom = !hasButton
        ? 20.0
        : size.width <= size.height
        ? 16.0
        : size.height.round() >= 412
        ? 26.0
        : 12.0;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: child,
    );
  }
}

class _ConfirmedSelection<T> extends StatefulWidget {
  const _ConfirmedSelection({required this.dialog});
  final OneUiSelectionDialog<T> dialog;

  @override
  State<_ConfirmedSelection<T>> createState() => _ConfirmedSelectionState<T>();
}

class _ConfirmedSelectionState<T> extends State<_ConfirmedSelection<T>> {
  late T? _value = widget.dialog.selectedValue;

  @override
  void didUpdateWidget(_ConfirmedSelection<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dialog.selectedValue != widget.dialog.selectedValue) {
      _value = widget.dialog.selectedValue;
    }
  }

  OneUiSelectionOption<T>? get _selected => widget.dialog.options
      .where((option) => option.enabled && option.value == _value)
      .firstOrNull;

  void _confirm() {
    final selected = _selected;
    if (selected == null) return;
    final callback = widget.dialog.onSelected;
    if (callback != null) {
      callback(selected.value);
    } else {
      Navigator.of(context).pop<T>(selected.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dialog = widget.dialog;
    final plain = _plainChoices(dialog.style, dialog.options);
    final rows = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, option) in dialog.options.indexed) ...[
          if (index > 0 && dialog.showDividers)
            SizedBox(
              height: 1 / MediaQuery.devicePixelRatioOf(context),
              width: double.infinity,
              child: ColoredBox(
                color: OneUiTheme.of(context).colorScheme.divider,
              ),
            ),
          _SelectionRow<T>(
            option: option,
            selected: option.value == _value,
            showRadioIndicator: dialog.showRadioIndicators,
            compact: false,
            plain: plain,
            filter: dialog.style == OneUiDialogStyle.appFilter,
            onTap: () => setState(() => _value = option.value),
          ),
        ],
      ],
    );
    return OneUiDialog(
      style: dialog.style,
      title: dialog.title,
      extraContent: plain ? _AlertChoices(hasButton: true, child: rows) : rows,
      actions: [
        if (dialog.cancelLabel case final label?)
          OneUiDialogAction(
            label: label,
            onPressed: dialog.onCancel ?? () => Navigator.of(context).pop(),
          ),
        OneUiDialogAction(
          label: dialog.confirmLabel!,
          onPressed: _selected == null ? null : _confirm,
        ),
      ],
    );
  }
}

class _SelectionRow<T> extends StatelessWidget {
  const _SelectionRow({
    required this.option,
    required this.selected,
    required this.onTap,
    required this.showRadioIndicator,
    required this.compact,
    this.filter = false,
    this.plain = false,
    this.multiChoice = false,
  });
  final OneUiSelectionOption<T> option;
  final bool selected;
  final VoidCallback onTap;
  final bool showRadioIndicator;
  final bool compact;
  final bool filter;
  final bool plain;
  final bool multiChoice;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final indicator = multiChoice
        ? IgnorePointer(
            child: ExcludeFocus(
              child: ExcludeSemantics(
                child: OneUiCheckbox(value: selected, onChanged: (_) {}),
              ),
            ),
          )
        : OneUiRadioIndicator(
            selected: selected,
            activeColor: colors.primary,
            inactiveBorder: BorderSide(
              color: theme.isDark || MediaQuery.highContrastOf(context)
                  ? colors.onSurfaceVariant
                  : colors.onSurface.withValues(alpha: 0.26),
              width: 1.5,
            ),
          );
    return Semantics(
      inMutuallyExclusiveGroup: showRadioIndicator && !multiChoice,
      child: OneUiTappable(
        onTap: option.enabled ? onTap : null,
        enabled: option.enabled,
        listRipple: true,
        semanticsButton: !showRadioIndicator && !multiChoice,
        semanticsChecked: showRadioIndicator || multiChoice ? selected : null,
        semanticsSelected: showRadioIndicator || multiChoice ? null : selected,
        pressScale: 1,
        borderRadius: OneUiRadius.smBorder,
        child: Opacity(
          opacity: option.enabled ? 1 : OneUiColors.disabledAlpha,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: compact
                  ? 30
                  : plain
                  ? 52
                  : 56,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: filter
                    ? (multiChoice ? 24 : 18)
                    : plain && !showRadioIndicator && !multiChoice
                    ? 4
                    : 0,
                vertical: compact
                    ? 4
                    : plain
                    ? 14
                    : 8,
              ),
              child: Row(
                children: [
                  if (plain && (multiChoice || showRadioIndicator)) ...[
                    // Both 32dp listChoiceIndicator drawables begin at
                    // -2dp. They are drawn over CheckedTextView's padding.
                    const SizedBox(width: 4),
                    SizedBox.square(
                      dimension: 20,
                      child: OverflowBox(
                        minWidth: 32,
                        maxWidth: 32,
                        minHeight: 32,
                        maxHeight: 32,
                        child: Center(child: indicator),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ] else if (multiChoice) ...[
                    indicator,
                    const SizedBox(width: 8),
                  ] else if (filter && showRadioIndicator) ...[
                    SizedBox.square(
                      dimension: 32,
                      child: Center(child: indicator),
                    ),
                    const SizedBox(width: 12),
                  ] else if (showRadioIndicator) ...[
                    const SizedBox(width: 2),
                    indicator,
                    const SizedBox(width: 20),
                  ],
                  if (option.leading != null) ...[
                    option.leading!,
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (showRadioIndicator && !filter && !plain)
                          SizedBox(
                            height: 2 / MediaQuery.devicePixelRatioOf(context),
                          ),
                        Text(
                          option.label,
                          style: compact
                              ? theme.textTheme.subheading
                              : dialogText(theme.textTheme.subheading)
                                    .copyWith(fontSize: 17),
                        ),
                        if (option.subtitle != null)
                          Text(
                            option.subtitle!,
                            style: compact
                                ? theme.textTheme.caption.copyWith(fontSize: 13)
                                : dialogText(theme.textTheme.caption)
                                      .copyWith(fontSize: 13),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Presents a single-choice list and returns the selected value.
///
/// By default, tapping an enabled option finishes the route. Supply
/// [confirmLabel] to require a separate confirmation. Initial selection comes
/// from [selectedValue]. Dismissing or cancelling the dialog returns null.
Future<T?> showOneUiSelectionDialog<T>({
  required BuildContext context,
  String? title,
  required List<OneUiSelectionOption<T>> options,
  T? selectedValue,
  String? cancelLabel = 'Cancel',
  String? confirmLabel,
  OneUiDialogStyle? style,
  bool showRadioIndicators = true,
  bool? showDividers,
  bool barrierDismissible = true,
  String barrierLabel = 'Dismiss',
  Color? barrierColor,
  AlignmentGeometry alignment = Alignment.bottomCenter,
  bool useRootNavigator = true,
}) => showOneUiDialog<T>(
  context: context,
  barrierDismissible: barrierDismissible,
  barrierLabel: barrierLabel,
  barrierColor: barrierColor,
  alignment: alignment,
  useRootNavigator: useRootNavigator,
  builder: (context) => OneUiSelectionDialog<T>(
    title: title,
    options: options,
    selectedValue: selectedValue,
    cancelLabel: cancelLabel,
    confirmLabel: confirmLabel,
    style: style,
    showRadioIndicators: showRadioIndicators,
    showDividers: showDividers,
  ),
);

/// Presents the compact One UI selection menu and returns the chosen option.
Future<T?> showOneUiSelectionMenu<T>({
  required BuildContext context,
  String? title,
  required List<OneUiSelectionOption<T>> options,
  T? selectedValue,
  bool barrierDismissible = true,
  String barrierLabel = 'Dismiss',
  Color? barrierColor,
  AlignmentGeometry alignment = Alignment.bottomCenter,
  bool useRootNavigator = true,
}) => showOneUiDialog<T>(
  context: context,
  barrierDismissible: barrierDismissible,
  barrierLabel: barrierLabel,
  barrierColor: barrierColor,
  alignment: alignment,
  useRootNavigator: useRootNavigator,
  builder: (_) => OneUiSelectionDialog<T>.menu(
    title: title,
    options: options,
    selectedValue: selectedValue,
  ),
);

/// Lets users stage several selections and submit them together.
class OneUiMultiChoiceDialog<T> extends StatefulWidget {
  /// Creates a staged checklist. Changes are held by the dialog until the
  /// user confirms.
  const OneUiMultiChoiceDialog({
    super.key,
    required this.options,
    this.initialValues = const {},
    this.title,
    this.cancelLabel,
    this.confirmLabel,
    this.onCancel,
    this.onConfirmed,
    this.style = OneUiDialogStyle.appFilter,
  });

  /// Options in display order. Their values identify the returned selections.
  final List<OneUiSelectionOption<T>> options;

  /// Values used to seed the checked rows. A changed set of values replaces
  /// staged edits.
  final Set<T> initialValues;

  /// Optional heading above the checklist.
  final String? title;

  /// Override for the localized cancel action label.
  final String? cancelLabel;

  /// Override for the localized confirmation action label.
  final String? confirmLabel;

  /// Overrides the action that closes the dialog without committing edits.
  final VoidCallback? onCancel;

  /// Receives an unmodifiable set of checked option values. With no callback,
  /// the route pops with the set.
  final ValueChanged<Set<T>>? onConfirmed;

  /// Layout and surface treatment for the checklist and actions.
  final OneUiDialogStyle style;

  @override
  State<OneUiMultiChoiceDialog<T>> createState() =>
      _OneUiMultiChoiceDialogState<T>();
}

class _OneUiMultiChoiceDialogState<T> extends State<OneUiMultiChoiceDialog<T>> {
  late Set<T> _selected = Set.of(widget.initialValues);

  @override
  void didUpdateWidget(covariant OneUiMultiChoiceDialog<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.initialValues;
    final previous = oldWidget.initialValues;
    if (previous.length != next.length || !previous.containsAll(next)) {
      _selected = Set.of(next);
    }
  }

  void _confirm() {
    final result = Set<T>.unmodifiable([
      for (final option in widget.options)
        if (_selected.contains(option.value)) option.value,
    ]);
    final callback = widget.onConfirmed;
    if (callback != null) {
      callback(result);
    } else {
      Navigator.of(context).pop(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = _DialogInputLabels.of(context);
    final plain = _plainChoices(widget.style, widget.options);
    final rows = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final option in widget.options)
          _SelectionRow(
            option: option,
            selected: _selected.contains(option.value),
            showRadioIndicator: false,
            multiChoice: true,
            compact: false,
            plain: plain,
            filter: widget.style == OneUiDialogStyle.appFilter,
            onTap: () => setState(() {
              if (!_selected.remove(option.value)) {
                _selected.add(option.value);
              }
            }),
          ),
      ],
    );
    return OneUiDialog(
      style: widget.style,
      title: widget.title,
      extraContent: plain ? _AlertChoices(hasButton: true, child: rows) : rows,
      actions: [
        OneUiDialogAction(
          label: widget.cancelLabel ?? labels.cancel,
          onPressed: widget.onCancel ?? () => Navigator.of(context).pop(),
        ),
        OneUiDialogAction(
          label: widget.confirmLabel ?? labels.done,
          onPressed: _confirm,
        ),
      ],
    );
  }
}

/// Presents a multi-choice dialog. Confirming an empty selection returns an
/// empty set. Dismissing the dialog returns null.
Future<Set<T>?> showOneUiMultiChoiceDialog<T>({
  required BuildContext context,
  required List<OneUiSelectionOption<T>> options,
  Set<T> initialValues = const {},
  String? title,
  String? cancelLabel,
  String? confirmLabel,
  OneUiDialogStyle style = OneUiDialogStyle.appFilter,
  bool barrierDismissible = true,
  String? barrierLabel,
  Color? barrierColor,
  AlignmentGeometry alignment = Alignment.bottomCenter,
  bool useRootNavigator = true,
}) => showOneUiDialog<Set<T>>(
  context: context,
  barrierDismissible: barrierDismissible,
  barrierLabel: barrierLabel ?? _DialogInputLabels.of(context).dismiss,
  barrierColor: barrierColor,
  alignment: alignment,
  useRootNavigator: useRootNavigator,
  builder: (_) => OneUiMultiChoiceDialog<T>(
    options: options,
    initialValues: initialValues,
    title: title,
    cancelLabel: cancelLabel,
    confirmLabel: confirmLabel,
    style: style,
  ),
);

/// A text prompt that validates the value before submitting it.
class OneUiTextInputDialog extends StatefulWidget {
  /// Creates a prompt that can be confirmed from its action row or the
  /// keyboard. A validation error keeps the editor open.
  const OneUiTextInputDialog({
    super.key,
    this.title,
    this.description,
    this.label,
    this.hintText,
    this.helperText,
    this.initialValue = '',
    this.validator,
    this.keyboardType,
    this.maxLength,
    this.obscureText = false,
    this.autofocus = true,
    this.cancelLabel,
    this.confirmLabel,
    this.onCancel,
    this.onConfirmed,
    this.style = OneUiDialogStyle.textInput,
  });

  /// Optional heading above the description and editor.
  final String? title;

  /// Supporting instruction displayed before the field.
  final String? description;

  /// Persistent label for the text editor.
  final String? label;

  /// Placeholder displayed while the field is empty.
  final String? hintText;

  /// Supporting text below the editor, replaced by a validation error when
  /// present.
  final String? helperText;

  /// Text used to populate the editor when it is created.
  final String initialValue;

  /// Returns an error message, or null when the value can be submitted.
  final String? Function(String value)? validator;

  /// Keyboard layout requested for the prompt.
  final TextInputType? keyboardType;

  /// Maximum number of user-perceived characters accepted from input.
  final int? maxLength;

  /// Masks the entered characters in the prompt.
  final bool obscureText;

  /// Requests focus and the keyboard when the prompt opens.
  final bool autofocus;

  /// Override for the localized cancel label.
  final String? cancelLabel;

  /// Override for the localized confirmation label.
  final String? confirmLabel;

  /// Overrides the cancel action that closes the route without a value.
  final VoidCallback? onCancel;

  /// Receives the validated text. With no callback, the dialog route pops
  /// with the text.
  final ValueChanged<String>? onConfirmed;

  /// Layout and surface treatment for the prompt.
  final OneUiDialogStyle style;

  @override
  State<OneUiTextInputDialog> createState() => _OneUiTextInputDialogState();
}

class _OneUiTextInputDialogState extends State<OneUiTextInputDialog> {
  late final _controller = TextEditingController(text: widget.initialValue);
  bool _submitted = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    final value = _controller.text;
    final error = widget.validator?.call(value);
    if (error != null) {
      setState(() {
        _submitted = true;
        _error = error;
      });
      return;
    }
    final callback = widget.onConfirmed;
    if (callback != null) {
      callback(value);
    } else {
      Navigator.of(context).pop(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = _DialogInputLabels.of(context);
    return OneUiDialog(
      style: widget.style,
      title: widget.title,
      description: widget.description,
      extraContent: OneUiTextField(
        label: widget.label,
        hintText: widget.hintText,
        helperText: widget.helperText,
        errorText: _error,
        controller: _controller,
        autofocus: widget.autofocus,
        obscureText: widget.obscureText,
        keyboardType: widget.keyboardType,
        maxLength: widget.maxLength,
        textInputAction: TextInputAction.done,
        onChanged: (value) {
          if (_submitted) {
            setState(() => _error = widget.validator?.call(value));
          }
        },
        onSubmitted: (_) => _confirm(),
      ),
      actions: [
        OneUiDialogAction(
          label: widget.cancelLabel ?? labels.cancel,
          onPressed: widget.onCancel ?? () => Navigator.of(context).pop(),
        ),
        OneUiDialogAction(
          label: widget.confirmLabel ?? labels.done,
          onPressed: _confirm,
        ),
      ],
    );
  }
}

/// Prompts for text and returns the current value when it passes validation.
///
/// Return a message from [validator] to keep the prompt open and explain the
/// error below the field. Return null from the validator to accept the text.
/// The dialog result is null when the user cancels or dismisses the route.
Future<String?> showOneUiTextInputDialog({
  required BuildContext context,
  String? title,
  String? description,
  String? label,
  String? hintText,
  String? helperText,
  String initialValue = '',
  String? Function(String value)? validator,
  TextInputType? keyboardType,
  int? maxLength,
  bool obscureText = false,
  bool autofocus = true,
  String? cancelLabel,
  String? confirmLabel,
  OneUiDialogStyle style = OneUiDialogStyle.textInput,
  bool barrierDismissible = true,
  String? barrierLabel,
  Color? barrierColor,
  AlignmentGeometry alignment = Alignment.bottomCenter,
  bool useRootNavigator = true,
}) => showOneUiDialog<String>(
  context: context,
  barrierDismissible: barrierDismissible,
  barrierLabel: barrierLabel ?? _DialogInputLabels.of(context).dismiss,
  barrierColor: barrierColor,
  alignment: alignment,
  useRootNavigator: useRootNavigator,
  builder: (_) => OneUiTextInputDialog(
    title: title,
    description: description,
    label: label,
    hintText: hintText,
    helperText: helperText,
    initialValue: initialValue,
    validator: validator,
    keyboardType: keyboardType,
    maxLength: maxLength,
    obscureText: obscureText,
    autofocus: autofocus,
    cancelLabel: cancelLabel,
    confirmLabel: confirmLabel,
    style: style,
  ),
);

class _DialogInputLabels {
  const _DialogInputLabels(this.isKorean);

  static _DialogInputLabels of(BuildContext context) => _DialogInputLabels(
    Localizations.maybeLocaleOf(context)?.languageCode == 'ko',
  );

  final bool isKorean;

  String get cancel => isKorean ? '취소' : 'Cancel';
  String get done => isKorean ? '완료' : 'Done';
  String get dismiss => isKorean ? '닫기' : 'Dismiss';
}
