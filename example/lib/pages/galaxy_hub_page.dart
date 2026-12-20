import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../catalog/components_home.dart';
import '../catalog/registry.dart';
import '../gallery_l10n.dart';
import '../gallery_page.dart';

class GalaxyHubPage extends StatelessWidget {
  const GalaxyHubPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    final theme = OneUiTheme.of(context);
    final height = GalleryPage.usableHeightOf(context);
    final short = height < 600;
    // Ease into the full row spacing over the next 100 logical pixels.
    // At intermediate heights the last labels need to clear the floating bar.
    final rowPadding = (2 + (height - 600) / 10).clamp(2.0, 12.0);
    final iconSize = (MediaQuery.heightOf(context) / 8).clamp(40.0, 54.0);
    return GalleryPage(
      title: l.tabApps,
      children: [
        GalleryGrid(
          minimumWidth: 88,
          spacing: short ? 6 : 10,
          children: [
            for (final app in GalaxyApp.values)
              OneUiTappable(
                key: ValueKey('galaxy-demo-${app.slug}'),
                borderRadius: OneUiRadius.cardBorder,
                onTap: () => openGalleryRoute(context, app.route),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: rowPadding),
                  child: Column(
                    children: [
                      if (short)
                        SizedBox.square(
                          dimension: iconSize,
                          child: FittedBox(child: _AppIcon(app)),
                        )
                      else
                        _AppIcon(app),
                      SizedBox(height: short ? 4 : 10),
                      Text(
                        app.title(l),
                        style: theme.textTheme.labelLarge.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _AppIcon extends StatelessWidget {
  const _AppIcon(this.app);
  final GalaxyApp app;
  @override
  Widget build(BuildContext context) =>
      OneUiAppIcon.image(size: OneUiAppIconSize.medium, image: app.icon);
}

class AppOverviewPage extends StatelessWidget {
  const AppOverviewPage(this.app, {super.key});
  final GalaxyApp app;

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    return GalleryPage(
      title: app.title(l),
      children: [
        OneUiCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              _AppIcon(app),
              const SizedBox(height: 14),
              Text(
                app.subtitle(l),
                style: OneUiTheme.of(context).textTheme.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OneUiButton(
                key: ValueKey('launch-${app.slug}'),
                label: l.t('Open example', '예제 실행'),
                onPressed: () => openGalleryRoute(context, app.launchRoute),
              ),
            ],
          ),
        ),
        OneUiSectionHeader(
          title: l.t('Components in this app', '이 앱의 관련 컴포넌트'),
        ),
        SampleList(app.samples, app: app),
      ],
    );
  }
}
