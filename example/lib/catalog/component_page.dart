import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../gallery_l10n.dart';
import '../gallery_page.dart';
import 'actions.dart';
import 'cards.dart';
import 'feedback.dart';
import 'inputs.dart';
import 'navigation.dart';
import 'overlays.dart';
import 'registry.dart';

class ComponentPage extends StatelessWidget {
  const ComponentPage(this.sample, {super.key});
  final Sample sample;

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    final argument = ModalRoute.settingsOf(context)?.arguments;
    final variant = argument is SampleVariant && argument.sample == sample
        ? argument
        : null;
    final composition = const {
      Sample.form,
      Sample.range,
      Sample.drawer,
      Sample.expansion,
      Sample.refresh,
      Sample.date,
      Sample.topNavigation,
    }.contains(sample);
    return GalleryPage(
      title: sample.title(l),
      preview: switch (sample.group) {
        Category.actions => ActionExamples(sample, variant: variant),
        Category.inputs => InputExamples(sample, variant: variant),
        Category.overlays => OverlayExamples(sample, variant: variant),
        Category.navigation => NavigationExamples(sample),
        Category.cards => CardExamples(sample),
        Category.feedback => FeedbackExamples(sample, variant: variant),
      },
      children: [
        if (sample.apps.isNotEmpty || composition) ...[
          OneUiSectionHeader(title: l.t('Try in an example', '앱에서 사용해 보기')),
          OneUiCardGroup(
            children: [
              for (final app in sample.apps)
                OneUiListTile(
                  key: ValueKey('related-${app.slug}'),
                  title: app.title(l),
                  subtitle: sample == Sample.dialog && app == GalaxyApp.gallery
                      ? l.t(
                          'Menu → Settings → Albums per row',
                          '메뉴 → 설정 → 앨범 한 줄에 표시할 개수',
                        )
                      : null,
                  leading: app.leadingIcon,
                  trailing: const OneUiChevron(),
                  onTap: () => openGalleryRoute(context, app.launchRoute),
                ),
              if (composition)
                OneUiListTile(
                  title: l.t('Form and filters', '폼과 필터'),
                  leading: const OneUiIcon(OneUiIcons.tune),
                  trailing: const OneUiChevron(),
                  onTap: () => openGalleryRoute(context, '/galaxy-controls'),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
