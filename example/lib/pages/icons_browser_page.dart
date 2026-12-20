import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../catalog/controls.dart';
import '../gallery_l10n.dart';
import '../gallery_page.dart';

class IconsBrowserPage extends StatefulWidget {
  const IconsBrowserPage({super.key});

  @override
  State<IconsBrowserPage> createState() => _IconsBrowserPageState();
}

class _IconsBrowserPageState extends State<IconsBrowserPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final matches = OneUiIcons.all
        .where((icon) => icon.name.toLowerCase().contains(query))
        .toList();
    final l10n = GalleryL10n.of(context);
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final caption = theme.textTheme.caption;
    final fontSize = MediaQuery.textScalerOf(context).scale(caption.fontSize!);
    final lineHeight = (fontSize * caption.height!).ceilToDouble();
    return GalleryPage(
      title: l10n.t('Icons', '아이콘'),
      subtitle: l10n.t(
        'Tap an icon to copy its Dart name.',
        '아이콘을 누르면 Dart 이름이 복사됩니다.',
      ),
      search: OneUiSearchBar(
        key: const ValueKey('icon-search'),
        controller: _search,
        hintText: l10n.t('Search icons', '아이콘 검색'),
        showVoiceIcon: false,
        showLeadingIcon: true,
        compact: true,
        clearLabel: l10n.t("Clear search", "검색어 지우기"),
        onChanged: (_) => setState(() {}),
      ),
      trailingSliver: SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: (fontSize * 8).clamp(110, 220),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          // Icon, gap and card insets take 50 dp. Keep both caption lines.
          mainAxisExtent: (50 + 2 * lineHeight).clamp(92, double.infinity),
        ),
        itemCount: matches.length,
        itemBuilder: (context, i) {
          final icon = matches[i];
          return OneUiCard(
            key: ValueKey('icon-${icon.name}'),
            padding: const EdgeInsets.all(6),
            semanticsLabel: l10n.t('Icon ${icon.name}', '${icon.name} 아이콘'),
            onTap: () => copyToClipboard(context, 'OneUiIcons.${icon.name}'),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OneUiIcon(icon, size: 30),
                const SizedBox(height: 8),
                Text(
                  icon.name,
                  style: caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        },
      ),
      children: [
        OneUiSectionHeader(
          title: l10n.t(
            '${matches.length} of ${OneUiIcons.all.length} icons',
            '아이콘 ${matches.length} / ${OneUiIcons.all.length}개',
          ),
        ),
        if (matches.isEmpty)
          OneUiCard(
            child: Column(
              children: [
                OneUiIcon(
                  OneUiIcons.search,
                  size: 28,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.t('No matching icons', '일치하는 아이콘이 없어요.'),
                  style: theme.textTheme.body,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
