import 'package:flutter/widgets.dart';

enum GalleryLanguage { system, ko, en }

/// Provides the gallery's optional live language override.
class GalleryLocaleScope extends InheritedWidget {
  const GalleryLocaleScope({
    super.key,
    required this.language,
    required this.onLanguageChanged,
    required super.child,
  });

  final GalleryLanguage language;
  final ValueChanged<GalleryLanguage> onLanguageChanged;

  static GalleryLocaleScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GalleryLocaleScope>();

  static bool isKorean(BuildContext context) {
    final language = maybeOf(context)?.language;
    if (language == GalleryLanguage.ko) return true;
    if (language == GalleryLanguage.en) return false;

    final locale =
        Localizations.maybeLocaleOf(context) ??
        View.maybeOf(context)?.platformDispatcher.locale ??
        WidgetsBinding.instance.platformDispatcher.locale;
    return locale.languageCode.toLowerCase() == 'ko';
  }

  @override
  bool updateShouldNotify(GalleryLocaleScope oldWidget) =>
      language != oldWidget.language ||
      onLanguageChanged != oldWidget.onLanguageChanged;
}

/// Shared bilingual labels for the gallery's chrome and showcase pages.
class GalleryL10n {
  const GalleryL10n({required this.ko});

  factory GalleryL10n.of(BuildContext context) =>
      GalleryL10n(ko: GalleryLocaleScope.isKorean(context));

  final bool ko;

  String t(String en, String koText) => ko ? koText : en;

  String get appTitle => t('One UI Gallery', 'One UI 갤러리');
  String get tabComponents => t('Components', '컴포넌트');
  String get tabApps => t('Apps', '앱 예제');
  String get tabStyles => t('Styles', '스타일');
  String get settings => t('Preview settings', '미리보기 설정');

  String tabSemantics(String enLabel, String koLabel) =>
      ko ? '$koLabel 열기' : 'Open $enLabel';

  String get languageLabel => t('Language', '언어');

  String languageName(GalleryLanguage lang) => switch (lang) {
    GalleryLanguage.system => t('System default', '시스템 기본값'),
    GalleryLanguage.ko => '한국어',
    GalleryLanguage.en => 'English',
  };
}
