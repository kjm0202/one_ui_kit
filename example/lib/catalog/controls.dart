import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../gallery_l10n.dart';
import '../gallery_page.dart';

/// Use connected tabs for short labels and keep longer choices legible.
class ChoiceControl<T> extends StatelessWidget {
  const ChoiceControl({
    super.key,
    required this.label,
    required this.values,
    required this.value,
    required this.name,
    required this.onChanged,
  });

  final String label;
  final List<T> values;
  final T value;
  final String Function(T) name;
  final ValueChanged<T> onChanged;

  List<String> get labels => values.map(name).toList();

  @override
  Widget build(BuildContext context) {
    final names = labels;
    final scaler = MediaQuery.textScalerOf(context);
    final longest = names
        .map((s) => s.runes.length)
        .reduce((a, b) => a > b ? a : b);
    return GalleryCardBlock(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GalleryShowcaseLabel(title: label),
          LayoutBuilder(
            builder: (context, constraints) {
              if (values.length <= 4 &&
                  scaler.scale(14) <= 20 &&
                  constraints.maxWidth >=
                      values.length * (22 + scaler.scale(13) * longest * .83)) {
                return OneUiConnectedTab(
                  tabs: names,
                  selectedIndex: values.indexOf(value),
                  onSelected: (i) => onChanged(values[i]),
                );
              }
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in values)
                    OneUiChip(
                      label: name(item),
                      selected: item == value,
                      onSelected: (_) => onChanged(item),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class ToggleControl extends StatelessWidget {
  const ToggleControl(this.title, this.value, this.onChanged, {super.key});
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => OneUiListTile(
    title: title,
    onTap: () => onChanged(!value),
    trailing: OneUiSwitch(
      value: value,
      compact: true,
      onChanged: onChanged,
      semanticsLabel: title,
    ),
  );
}

Future<void> copyToClipboard(BuildContext context, String text) async {
  final l = GalleryL10n.of(context);
  String message;
  try {
    await Clipboard.setData(ClipboardData(text: text));
    message = l.t('Copied to clipboard', '클립보드에 복사했습니다');
  } on PlatformException {
    message = l.t('Could not copy to clipboard', '클립보드에 복사하지 못했습니다');
  } on MissingPluginException {
    message = l.t('Clipboard unavailable', '클립보드를 사용할 수 없습니다');
  }
  if (context.mounted && (ModalRoute.isCurrentOf(context) ?? true)) {
    showOneUiToast(context: context, message: message);
  }
}
