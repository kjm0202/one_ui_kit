import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../gallery_l10n.dart';
import '../gallery_page.dart';
import 'controls.dart';
import 'registry.dart';
import 'sample_panel.dart';

enum _Mode { basic, dock, browser }

class BottomBarExample extends StatefulWidget {
  const BottomBarExample({super.key, this.variant});
  final SampleVariant? variant;
  @override
  State<BottomBarExample> createState() => _BottomBarExampleState();
}

class _BottomBarExampleState extends State<BottomBarExample> {
  late _Mode mode = switch (widget.variant) {
    SampleVariant.dock => _Mode.dock,
    SampleVariant.browser => _Mode.browser,
    _ => _Mode.basic,
  };
  static const apps = [
    GalaxyApp.phone,
    GalaxyApp.messages,
    GalaxyApp.gallery,
    GalaxyApp.clock,
  ];

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    final dark = OneUiTheme.of(context).isDark;
    final browser = mode == _Mode.browser;
    final background = dark ? const Color(0xFF17171A) : const Color(0xFFF6F6F6);
    final ink = dark ? const Color(0xCCFFFFFF) : const Color(0xFF636368);
    final entries = [
      if (browser) ...[
        (OneUiIcons.back, l.t('Back', '뒤로')),
        (OneUiIcons.forward, l.t('Forward', '앞으로')),
      ],
      (OneUiIcons.home, l.t('Home', '홈')),
      if (browser) (OneUiIcons.globe, l.t('Browsing assist', '브라우징 어시스트')),
      (OneUiIcons.bookmark, l.t('Bookmarks', '북마크')),
      if (browser) (OneUiIcons.copy, l.t('Tabs', '탭')),
      (OneUiIcons.menu, l.t('Tools', '도구')),
    ];
    final actions = [
      for (final (icon, label) in entries)
        OneUiToolbarAction(
          icon: icon,
          label: label,
          onPressed: () => showOneUiToast(context: context, message: label),
        ),
    ];
    final refresh = l.t('Refresh', '새로고침');
    return SamplePanel(
      api: switch (mode) {
        _Mode.basic => Sample.bottomBar.api,
        _Mode.dock => SampleVariant.dock.api,
        _Mode.browser => SampleVariant.browser.api,
      },
      padding: EdgeInsets.zero,
      preview: switch (mode) {
        _Mode.basic => OneUiBottomBar(actions: actions),
        _Mode.dock => OneUiBottomBar.dock(
          items: [
            for (final app in apps)
              OneUiAppIcon.image(
                key: ValueKey('galaxy-dock-${app.slug}'),
                semanticsLabel: app.title(l),
                image: app.icon,
                onTap: () => openGalleryRoute(context, app.launchRoute),
              ),
          ],
        ),
        _Mode.browser => ColoredBox(
          color: background,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Samsung Internet address bar and toolbar.
              Container(
                height: 38,
                margin: const EdgeInsets.all(5),
                padding: const EdgeInsetsDirectional.only(start: 8),
                decoration: BoxDecoration(
                  borderRadius: OneUiRadius.xsBorder,
                  color: dark
                      ? const Color(0x1AFFFFFF)
                      : const Color(0xE6FFFFFF),
                ),
                child: Row(
                  children: [
                    OneUiIcon(OneUiIcons.lock, color: ink),
                    const SizedBox(width: 4),
                    const Expanded(
                      child: Text(
                        'samsung.com',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    OneUiTappable(
                      semanticsLabel: refresh,
                      onTap: () =>
                          showOneUiToast(context: context, message: refresh),
                      child: SizedBox.square(
                        dimension: 38,
                        child: Center(
                          child: OneUiIcon(OneUiIcons.refresh, color: ink),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              OneUiBottomBar.browser(actions: actions),
            ],
          ),
        ),
      },
      options: [
        ChoiceControl(
          label: l.t('Layout', '구성'),
          values: _Mode.values,
          value: mode,
          name: (v) => [
            l.t('Basic', '기본'),
            l.t('App dock', '앱 독'),
            l.t('Browser', '브라우저'),
          ][v.index],
          onChanged: (v) => setState(() => mode = v),
        ),
      ],
      code: mode == _Mode.dock
          ? '''OneUiBottomBar.dock(
  items: [
${apps.map((app) => '''    OneUiAppIcon.image(
      semanticsLabel: ${literal(app.title(l))},
      image: AssetImage(${literal(app.icon.assetName)}),
      onTap: () {},
    ),''').join('\n')}
  ],
)'''
          : '''OneUiBottomBar${browser ? '.browser' : ''}(
  actions: [
${entries.map((entry) => '''    OneUiToolbarAction(
      icon: OneUiIcons.${entry.$1.name},
      label: ${literal(entry.$2)},
      onPressed: () {},
    ),''').join('\n')}
  ],
)''',
    );
  }
}
