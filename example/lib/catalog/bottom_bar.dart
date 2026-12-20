import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../gallery_l10n.dart';
import '../gallery_page.dart';
import 'controls.dart';
import 'registry.dart';
import 'sample_panel.dart';

part 'browser_icons.dart';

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
    final contrast = MediaQuery.highContrastOf(context);
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > size.height || size.shortestSide >= 600;
    // toolbar_layout contributes 12dp. ToolbarLayout.getLocationBarMargin
    // adds 2dp on a normal portrait page, 12dp in landscape/tablet mode.
    final horizontal = wide ? 24.0 : 14.0;
    final background = dark ? const Color(0xFF17171A) : const Color(0xFFF6F6F6);
    final ink = dark ? const Color(0xCCFFFFFF) : const Color(0xFF636368);
    final securityInk = contrast
        ? OneUiTheme.of(context).colorScheme.onSurface
        : Color(dark ? 0x9effffff : 0xffa6a6a9);
    final entries = [
      if (browser) ...[
        (_browserBack, l.t('Back', '뒤로')),
        (_browserForward, l.t('Forward', '앞으로')),
      ],
      (browser ? _browserHome : OneUiIcons.home, l.t('Home', '홈')),
      if (browser) (_browserAssist, l.t('Browsing assist', '브라우징 어시스트')),
      (
        browser ? _browserBookmarks : OneUiIcons.bookmark,
        l.t('Bookmarks', '북마크'),
      ),
      if (browser) (_browserTabs, l.t('Tabs', '탭')),
      (browser ? _browserMenu : OneUiIcons.menu, l.t('Tools', '도구')),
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
                margin: EdgeInsets.symmetric(
                  horizontal: horizontal,
                  vertical: 5,
                ),
                padding: const EdgeInsetsDirectional.only(start: 4),
                decoration: BoxDecoration(
                  borderRadius: OneUiRadius.xsBorder,
                  color: dark
                      ? const Color(0x1AFFFFFF)
                      : const Color(0xE6FFFFFF),
                ),
                child: Row(
                  children: [
                    OneUiIcon(_addressLock, size: 24, color: securityInk),
                    const SizedBox(width: 2),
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
                      // LocationBarTouchDelegate extends the 24dp view
                      // 4dp towards the URL and 12dp towards the outer edge.
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: 4,
                          end: 12,
                        ),
                        child: SizedBox(
                          height: 38,
                          width: 24,
                          child: Center(
                            child: OneUiIcon(
                              _addressReload,
                              size: 24,
                              color: contrast ? securityInk : ink,
                            ),
                          ),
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
      icon: ${_iconSource(entry.$1)},
      label: ${literal(entry.$2)},
      onPressed: () {},
    ),''').join('\n')}
  ],
)''',
    );
  }

  // Keep copied snippets self-contained when the app glyph differs from
  // the public icon with the same function.
  String _iconSource(OneUiIconData icon) {
    if (mode != _Mode.browser) return 'OneUiIcons.${icon.name}';
    final lines = [
      'const OneUiIconData(',
      '  name: ${literal(icon.name)},',
      if (icon.matchTextDirection) '  matchTextDirection: true,',
      if (icon.fillEvenOdd) '  fillEvenOdd: true,',
      if (icon.strokePathIndices.isNotEmpty)
        '  strokePathIndices: ${icon.strokePathIndices},',
      '  paths: [',
      for (final path in icon.paths) '    ${literal(path)},',
      '  ],',
      ')',
    ];
    return lines.join('\n      ');
  }
}
