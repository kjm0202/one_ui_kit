import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/icons.dart';
import 'one_ui_text_field.dart';

/// A One UI text field with a keyboard- and touch-selectable suggestion list.
class OneUiAutocomplete<T extends Object> extends StatelessWidget {
  /// Creates a searchable field. Provide both a controller and a focus node
  /// to share them with the rest of the page, or provide neither and
  /// optionally seed the editor with an initial value.
  const OneUiAutocomplete({
    super.key,
    required this.optionsBuilder,
    this.displayStringForOption = RawAutocomplete.defaultStringForOption,
    this.onSelected,
    this.onChanged,
    this.onSubmitted,
    this.label,
    this.hintText,
    this.prefixIcon,
    this.keyboardType,
    this.textInputAction,
    this.controller,
    this.focusNode,
    this.initialValue,
    this.autofocus = false,
    this.enabled = true,
    this.optionsMaxHeight = 240,
  }) : assert((controller == null) == (focusNode == null)),
       assert(controller == null || initialValue == null),
       assert(optionsMaxHeight > 0 && optionsMaxHeight < double.infinity);

  /// Returns matching suggestions for the current editing value.
  final AutocompleteOptionsBuilder<T> optionsBuilder;

  /// Returns the label displayed in the list and inserted on selection.
  final AutocompleteOptionToString<T> displayStringForOption;

  /// Called with the option object when the user chooses a suggestion.
  final AutocompleteOnSelected<T>? onSelected;

  /// Called when the user edits the query.
  final ValueChanged<String>? onChanged;

  /// Called with the submitted text when the keyboard action is triggered.
  final ValueChanged<String>? onSubmitted;

  /// Persistent label that identifies the field.
  final String? label;

  /// Placeholder displayed while the editor is empty.
  final String? hintText;

  /// Optional glyph before the editable text.
  final OneUiIconData? prefixIcon;

  /// Keyboard layout requested from the platform.
  final TextInputType? keyboardType;

  /// Action requested for the keyboard's submit key.
  final TextInputAction? textInputAction;

  /// To manage the editor externally, supply both [controller] and [focusNode].
  final TextEditingController? controller;

  /// Caller-owned focus node. When supplied, [controller] is also required.
  final FocusNode? focusNode;

  /// Initial text and selection when the field owns its controller.
  final TextEditingValue? initialValue;

  /// Requests focus when the enabled field first appears.
  final bool autofocus;

  /// Allows the user to edit the query and choose a suggestion.
  final bool enabled;

  /// Maximum height of the scrollable suggestions pane, in logical pixels.
  final double optionsMaxHeight;

  @override
  Widget build(BuildContext context) {
    final fieldMedia = MediaQuery.of(context);
    return _AutocompleteOverlayInsets(
      child: RawAutocomplete<T>(
        optionsBuilder: (value) => enabled ? optionsBuilder(value) : <T>[],
        displayStringForOption: displayStringForOption,
        onSelected: onSelected,
        initialValue: initialValue,
        textEditingController: controller,
        focusNode: focusNode,
        optionsViewOpenDirection: OptionsViewOpenDirection.mostSpace,
        fieldViewBuilder: (context, controller, focusNode, submitOption) {
          void submit() {
            submitOption();
            onSubmitted?.call(controller.text);
          }

          return MediaQuery(
            data: fieldMedia,
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.enter): submit,
                const SingleActivator(LogicalKeyboardKey.numpadEnter): submit,
              },
              child: OneUiTextField(
                label: label,
                hintText: hintText,
                prefixIcon: prefixIcon,
                keyboardType: keyboardType,
                textInputAction: textInputAction,
                controller: controller,
                focusNode: focusNode,
                autofocus: autofocus,
                enabled: enabled,
                onChanged: onChanged,
                onSubmitted: (_) => submit(),
              ),
            ),
          );
        },
        optionsViewBuilder: (context, select, options) => _SuggestionList<T>(
          maxHeight: optionsMaxHeight,
          options: options.toList(growable: false),
          labelFor: displayStringForOption,
          onSelected: select,
        ),
      ),
    );
  }
}

// RawAutocomplete sizes its popup in overlay coordinates. A scaffold inside
// that overlay can already have consumed the keyboard and safe-area insets.
class _AutocompleteOverlayInsets extends StatefulWidget {
  const _AutocompleteOverlayInsets({required this.child});
  final Widget child;

  @override
  State<_AutocompleteOverlayInsets> createState() =>
      _AutocompleteOverlayInsetsState();
}

class _AutocompleteOverlayInsetsState extends State<_AutocompleteOverlayInsets>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeMetrics() => setState(() {});

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final local = MediaQuery.of(context);
    final overlay = Overlay.of(context).context
        .getInheritedWidgetOfExactType<MediaQuery>()
        ?.data;
    return MediaQuery(
      data: local.copyWith(
        viewInsets: overlay?.viewInsets,
        padding: overlay?.padding,
      ),
      child: widget.child,
    );
  }
}

class _SuggestionList<T extends Object> extends StatefulWidget {
  const _SuggestionList({
    required this.maxHeight,
    required this.options,
    required this.labelFor,
    required this.onSelected,
  });

  final double maxHeight;
  final List<T> options;
  final AutocompleteOptionToString<T> labelFor;
  final AutocompleteOnSelected<T> onSelected;

  @override
  State<_SuggestionList<T>> createState() => _SuggestionListState<T>();
}

class _SuggestionListState<T extends Object> extends State<_SuggestionList<T>> {
  final _controller = ScrollController();
  int? _lastHighlight;

  void _reveal(int index, double rowHeight) {
    _lastHighlight = index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _lastHighlight != index || !_controller.hasClients) {
        return;
      }
      final position = _controller.position;
      final top = index * rowHeight;
      final bottom = top + rowHeight;
      var offset = position.pixels;
      if (top < offset) {
        offset = top;
      } else if (bottom > offset + position.viewportDimension) {
        offset = bottom - position.viewportDimension;
      }
      offset = offset.clamp(0.0, position.maxScrollExtent);
      if (offset != position.pixels) _controller.jumpTo(offset);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final style = theme.textTheme.body;
    final textSize = MediaQuery.textScalerOf(context)
        .scale(style.fontSize ?? 16);
    final rowHeight = math.max(48.0, textSize * (style.height ?? 1.2) + 20);
    final highlighted = AutocompleteHighlightedOption.of(context);
    if (_lastHighlight != highlighted) _reveal(highlighted, rowHeight);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: widget.maxHeight),
      child: OneUiBlurSurface(
        borderRadius: OneUiRadius.mdBorder,
        width: double.infinity,
        padding: const EdgeInsets.all(4),
        shadows: [
          BoxShadow(
            color: const Color(0xFF000000)
                .withValues(alpha: theme.isDark ? .3 : .16),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
        child: NotificationListener<ScrollMetricsNotification>(
          onNotification: (notification) {
            if (notification.depth == 0) _reveal(highlighted, rowHeight);
            return false;
          },
          child: ListView.builder(
            controller: _controller,
            primary: false,
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            itemExtent: rowHeight,
            itemCount: widget.options.length,
            itemBuilder: (context, index) {
              final option = widget.options[index];
              final selected = index == highlighted;
              final label = widget.labelFor(option);
              return OneUiTappable(
                onTap: () => widget.onSelected(option),
                pressScale: 1,
                borderRadius: OneUiRadius.smBorder,
                semanticsSelected: selected,
                semanticsLabel: label,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: selected
                        ? colors.primary.withValues(alpha: .10)
                        : null,
                    borderRadius: OneUiRadius.smBorder,
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 12,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ExcludeSemantics(
                        child: Text(
                          label,
                          style: style,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
