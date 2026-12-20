import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../icons/icons.dart';
import 'one_ui_text_field.dart';

/// A [OneUiTextField] with validation, saving and resetting through [Form].
class OneUiTextFormField extends FormField<String> {
  /// Creates a text field that participates in Flutter form validation, save,
  /// and reset. To seed the text, supply an initial value or a [controller]
  /// with text.
  OneUiTextFormField({
    super.key,
    String? initialValue,
    this.controller,
    this.focusNode,
    this.label,
    this.hintText,
    this.helperText,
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
    this.onChanged,
    this.onEditingComplete,
    this.onSubmitted,
    this.readOnly = false,
    this.autofocus = false,
    super.enabled,
    super.validator,
    super.onSaved,
    super.onReset,
    super.autovalidateMode,
    super.forceErrorText,
  }) : assert(initialValue == null || controller == null),
       super(
         initialValue: controller?.text ?? initialValue ?? '',
         builder: (field) => (field as _OneUiTextFormFieldState).buildField(),
       );

  /// Caller-owned controller. When supplied, its initial text becomes the
  /// form field's initial value.
  final TextEditingController? controller;

  /// Optional caller-owned focus node for the underlying editor.
  final FocusNode? focusNode;

  /// Persistent label for the editor.
  final String? label;

  /// Placeholder displayed when the editor is empty.
  final String? hintText;

  /// Supporting text replaced by a validation error when present.
  final String? helperText;

  /// Optional glyph before the editable text.
  final OneUiIconData? prefixIcon;

  /// Optional glyph after the editable text.
  final OneUiIconData? suffixIcon;

  /// Outline or underline treatment for the underlying editor.
  final OneUiTextFieldStyle style;

  /// Allows the user to clear the text in an enabled, editable field.
  final bool showClearButton;

  /// Accessible name of the clear action.
  final String clearLabel;

  /// Masks the characters. Requires a single line.
  final bool obscureText;

  /// Allows selection while preventing edits to the form field.
  final bool readOnly;

  /// Requests focus when the enabled form field first appears.
  final bool autofocus;

  /// Maximum visible line count. Null lets the editor grow with its content.
  final int? maxLines;

  /// Minimum visible line count when supplied.
  final int? minLines;

  /// Maximum number of user-perceived characters accepted from input.
  final int? maxLength;

  /// Keyboard layout requested from the platform.
  final TextInputType? keyboardType;

  /// Action requested for the keyboard's submit key.
  final TextInputAction? textInputAction;

  /// Reports user edits after the form field updates its value.
  final ValueChanged<String>? onChanged;

  /// Reports the text submitted from the keyboard.
  final ValueChanged<String>? onSubmitted;

  /// Overrides the underlying editor's default behavior at keyboard
  /// completion.
  final VoidCallback? onEditingComplete;

  @override
  FormFieldState<String> createState() => _OneUiTextFormFieldState();
}

class _OneUiTextFormFieldState extends FormFieldState<String> {
  late TextEditingController _controller;

  OneUiTextFormField get _field => widget as OneUiTextFormField;

  @override
  void initState() {
    super.initState();
    _controller =
        _field.controller ?? TextEditingController(text: widget.initialValue);
    _controller.addListener(_syncValue);
  }

  @override
  void didUpdateWidget(OneUiTextFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.controller, _field.controller)) return;
    final previousValue = _controller.value;
    _controller.removeListener(_syncValue);
    if (oldWidget.controller == null) _controller.dispose();
    _controller =
        _field.controller ?? TextEditingController.fromValue(previousValue);
    _controller.addListener(_syncValue);
    setValue(_controller.text);
  }

  @override
  void dispose() {
    _controller.removeListener(_syncValue);
    if (_field.controller == null) _controller.dispose();
    super.dispose();
  }

  void _syncValue() {
    final text = _controller.text;
    if (value != text) didChange(text);
  }

  @override
  void didChange(String? value) {
    final text = value ?? '';
    super.didChange(text);
    if (_controller.text != text) {
      _controller.value = TextEditingValue(text: text);
    }
  }

  @override
  void reset() {
    final text = widget.initialValue ?? '';
    setValue(text);
    _controller.value = TextEditingValue(text: text);
    super.reset();
    _field.onChanged?.call(text);
  }

  Widget buildField() => OneUiTextField(
    controller: _controller,
    focusNode: _field.focusNode,
    label: _field.label,
    hintText: _field.hintText,
    helperText: _field.helperText,
    errorText: errorText,
    prefixIcon: _field.prefixIcon,
    suffixIcon: _field.suffixIcon,
    style: _field.style,
    showClearButton: _field.showClearButton,
    clearLabel: _field.clearLabel,
    obscureText: _field.obscureText,
    maxLines: _field.maxLines,
    minLines: _field.minLines,
    maxLength: _field.maxLength,
    keyboardType: _field.keyboardType,
    textInputAction: _field.textInputAction,
    enabled: _field.enabled,
    readOnly: _field.readOnly,
    autofocus: _field.autofocus,
    onChanged: _field.onChanged,
    onEditingComplete: _field.onEditingComplete,
    onSubmitted: _field.onSubmitted,
  );
}
