import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../catalog/controls.dart';
import '../gallery_l10n.dart';
import '../gallery_page.dart';

class PreviewSettings extends InheritedWidget {
  const PreviewSettings({
    super.key,
    required super.child,
    required this.mode,
    required this.accent,
    required this.blur,
    required this.onMode,
    required this.onAccent,
    required this.onBlur,
  });
  final OneUiThemeMode mode;
  final Color accent;
  final bool blur;
  final ValueChanged<OneUiThemeMode> onMode;
  final ValueChanged<Color> onAccent;
  final ValueChanged<bool> onBlur;

  static PreviewSettings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PreviewSettings>()!;

  @override
  bool updateShouldNotify(PreviewSettings oldWidget) =>
      mode != oldWidget.mode ||
      accent != oldWidget.accent ||
      blur != oldWidget.blur;
}

class SettingsDemoPage extends StatelessWidget {
  const SettingsDemoPage({super.key});

  static const accents = {
    'One UI Blue': Color(0xFF387AFF),
    'Galaxy Mint': Color(0xFF22C9A6),
    'Camera Amber': Color(0xFFFFCB0C),
    'Coral': Color(0xFFD93E36),
  };
  static const _accentNamesKo = {
    'One UI Blue': 'One UI 블루',
    'Galaxy Mint': '갤럭시 민트',
    'Camera Amber': '카메라 앰버',
    'Coral': '코랄',
  };

  String _accentName(GalleryL10n l10n, String name) =>
      l10n.t(name, _accentNamesKo[name] ?? name);

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    final settings = PreviewSettings.of(context);
    final locale = GalleryLocaleScope.maybeOf(context)!;
    return GalleryPage(
      title: l.settings,
      children: [
        OneUiCardGroup(
          children: [
            ChoiceControl<OneUiThemeMode>(
              label: l.t('Theme mode', '화면 모드'),
              values: OneUiThemeMode.values,
              value: settings.mode,
              name: (mode) => switch (mode) {
                OneUiThemeMode.system => l.t('System', '시스템'),
                OneUiThemeMode.light => l.t('Light', '라이트'),
                OneUiThemeMode.dark => l.t('Dark', '다크'),
              },
              onChanged: settings.onMode,
            ),
            GalleryCardBlock(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GalleryShowcaseLabel(
                    title: l.t('Accent color', '강조 색상'),
                    value: _accentName(
                      l,
                      accents.keys.firstWhere(
                        (k) => accents[k] == settings.accent,
                      ),
                    ),
                  ),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      for (final entry in accents.entries)
                        OneUiTappable(
                          key: ValueKey('accent-${entry.key}'),
                          semanticsLabel: _accentName(l, entry.key),
                          semanticsSelected: entry.value == settings.accent,
                          onTap: () => settings.onAccent(entry.value),
                          borderRadius: OneUiRadius.pillBorder,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: entry.value,
                              ),
                              child: entry.value == settings.accent
                                  ? OneUiIcon(
                                      OneUiIcons.check,
                                      color: entry.value.computeLuminance() > .4
                                          ? const Color(0xFF101010)
                                          : const Color(0xFFFFFFFF),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            ToggleControl(
              l.t('Backdrop blur', '배경 블러'),
              settings.blur,
              settings.onBlur,
            ),
            ChoiceControl<GalleryLanguage>(
              key: const ValueKey('gallery-language-tabs'),
              label: l.languageLabel,
              values: GalleryLanguage.values,
              value: locale.language,
              name: (lang) => lang == GalleryLanguage.system
                  ? l.t('System', '시스템')
                  : l.languageName(lang),
              onChanged: locale.onLanguageChanged,
            ),
          ],
        ),
        const SizedBox(height: 16),
        OneUiCard(
          child: Center(
            child: OneUiButton(
              label: l.t('Preview dialog', '다이얼로그 미리보기'),
              onPressed: () => showOneUiDialog<void>(
                context: context,
                builder: (ctx) => OneUiDialog(
                  title: l.settings,
                  description: l.t(
                    'Check the current colors and backdrop blur.',
                    '현재 색상과 배경 블러를 확인해 보세요.',
                  ),
                  actions: [
                    OneUiDialogAction(
                      label: l.t('Close', '닫기'),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
