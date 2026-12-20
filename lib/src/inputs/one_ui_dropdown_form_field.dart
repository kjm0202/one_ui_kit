import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/icons.dart';
import '../overlays/one_ui_menus.dart';

/// A form value selected from an anchored One UI drop-down menu.
class OneUiDropdownFormField<T extends Object> extends FormField<T> {
  /// Creates a menu-backed form field. Set an initial value from [items] and
  /// use the form validator or save callback to handle the selected value.
  OneUiDropdownFormField({
    super.key,
    required this.items,
    this.label,
    this.hintText,
    this.helperText,
    this.onChanged,
    this.barrierLabel = 'Dismiss',
    super.initialValue,
    super.enabled,
    super.validator,
    super.onSaved,
    super.onReset,
    super.autovalidateMode,
    super.forceErrorText,
  }) : super(
         builder: (field) =>
             (field as _OneUiDropdownFormFieldState<T>).buildField(),
       );

  /// Available choices. Each value identifies a single choice.
  final List<OneUiMenuItem<T>> items;

  /// Persistent label above the displayed choice.
  final String? label;

  /// Placeholder displayed before a choice is selected.
  final String? hintText;

  /// Supporting text shown below the field when there is no validation error.
  final String? helperText;

  /// Localized accessibility label for dismissing the open menu.
  final String barrierLabel;

  /// Called after the field accepts a new choice. The form state already
  /// holds that value.
  final ValueChanged<T>? onChanged;

  @override
  FormFieldState<T> createState() => _OneUiDropdownFormFieldState<T>();
}

class _OneUiDropdownFormFieldState<T extends Object> extends FormFieldState<T> {
  final _anchor = GlobalKey();
  final _anchorRemoved = ValueNotifier(false);
  bool _menuOpen = false;

  OneUiDropdownFormField<T> get _field => widget as OneUiDropdownFormField<T>;

  bool get _enabled =>
      _field.enabled && _field.items.any((item) => item.enabled);

  Future<void> _showOptions() async {
    if (_menuOpen || !_enabled) return;
    final anchor = _anchor.currentContext?.findRenderObject();
    if (anchor is! RenderBox || !anchor.hasSize) return;
    setState(() => _menuOpen = true);
    T? picked;
    try {
      picked = await showOneUiDropdownMenuFromKey<T>(
        context: context,
        anchorKey: _anchor,
        relayout: _anchorRemoved,
        barrierLabel: _field.barrierLabel,
        profile: OneUiDropdownMenuProfile.field,
        items: [
          for (final item in _field.items)
            OneUiMenuItem<T>(
              value: item.value,
              label: item.label,
              icon: item.icon,
              subtitle: item.subtitle,
              selected: item.value == value,
              destructive: item.destructive,
              enabled: item.enabled,
              badge: item.badge,
              dividerBefore: item.dividerBefore,
            ),
        ],
      );
    } finally {
      if (mounted) setState(() => _menuOpen = false);
    }
    if (!mounted || !widget.enabled || picked == null) return;
    if (!_field.items.any((item) => item.enabled && item.value == picked)) {
      return;
    }
    didChange(picked);
    _field.onChanged?.call(picked);
  }

  @override
  void dispose() {
    _anchorRemoved.value = true;
    _anchorRemoved.dispose();
    super.dispose();
  }

  Widget buildField() {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final caption = errorText ?? _field.helperText;
    final selected = _field.items
        .where((item) => item.value == value)
        .firstOrNull;
    final shape = OneUiSquircleBorder(
      borderRadius: OneUiRadius.mdBorder,
      side: BorderSide(
        color: hasError
            ? colors.error
            : _menuOpen
            ? colors.primary
            : colors.border,
        width: hasError || _menuOpen ? 2 : 1,
      ),
    );
    return Opacity(
      opacity: _enabled ? 1 : .4,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_field.label case final label?) ...[
            ExcludeSemantics(
              child: Text(label, style: theme.textTheme.labelLarge),
            ),
            const SizedBox(height: 6),
          ],
          MergeSemantics(
            child: Semantics(
              expanded: _menuOpen,
              value: selected?.label,
              child: OneUiTappable(
                key: _anchor,
                shape: shape,
                pressScale: 1,
                semanticsLabel: _field.label ?? _field.hintText,
                onTap: _enabled ? _showOptions : null,
                child: AnimatedContainer(
                  duration: OneUiMotion.resolveDuration(
                    context,
                    OneUiMotion.fast,
                  ),
                  constraints: const BoxConstraints(minHeight: 52),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: ShapeDecoration(
                    color: colors.containerBackground,
                    shape: shape,
                  ),
                  child: Row(
                    children: [
                      if (selected?.icon case final icon?) ...[
                        OneUiIcon(icon, color: colors.onSurfaceVariant),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: ExcludeSemantics(
                          child: Text(
                            selected?.label ?? _field.hintText ?? '',
                            style: selected == null
                                ? theme.textTheme.subheading.copyWith(
                                    color: colors.onSurfaceVariant,
                                  )
                                : theme.textTheme.subheading,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OneUiIcon(
                        _menuOpen
                            ? OneUiIcons.chevronUp
                            : OneUiIcons.chevronDown,
                        size: 20,
                        color: colors.onSurfaceVariant,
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
                liveRegion: hasError,
                child: Text(
                  caption,
                  style: theme.textTheme.caption.copyWith(
                    color: hasError ? colors.error : colors.onSurfaceVariant,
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
