import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import 'catalog/component_page.dart';
import 'catalog/components_home.dart';
import 'catalog/registry.dart';
import 'catalog/styles_page.dart';
import 'gallery_l10n.dart';
import 'pages/galaxy_controls_page.dart';
import 'pages/galaxy_demos/galaxy_demo_index.dart';
import 'pages/galaxy_demos/galaxy_demo_navigation.dart';
import 'pages/galaxy_hub_page.dart';
import 'pages/icons_browser_page.dart';
import 'pages/settings_demo_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await OneUiTypography.loadDeviceFonts();
  runApp(const OneUiGalleryApp());
}

class OneUiGalleryApp extends StatefulWidget {
  const OneUiGalleryApp({
    super.key,
    this.initialRoute,
    this.initialLanguage = GalleryLanguage.system,
  });

  final String? initialRoute;
  final GalleryLanguage initialLanguage;

  @override
  State<OneUiGalleryApp> createState() => _OneUiGalleryAppState();
}

class _OneUiGalleryAppState extends State<OneUiGalleryApp> {
  late GalleryLanguage language = widget.initialLanguage;
  OneUiThemeMode mode = OneUiThemeMode.system;
  Color accent = const Color(0xFF387AFF);
  bool blur = true;
  static const _appIndexes = {'/galaxy-apps', galaxyDemoIndexRoute};
  static final _fullscreenRoutes = <String>{
    '/galaxy-controls',
    for (final app in GalaxyApp.values) app.launchRoute,
  };

  final _heroController = HeroController();
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _navigatorSubtreeKey = GlobalKey();
  final _railExpanded = ValueNotifier<bool>(false);

  // Details keep the tab that opened them, including links from an app.
  // A tab change affects the home frame only. Rebuilding OneUiApp here would
  // also rebuild the pages that Navigator is in the middle of dismissing.
  late final _index = ValueNotifier<int>(_initialTab());
  late final _visited = <int>{_index.value};
  late final _shellState = ValueNotifier<_ShellRouteState>(
    _ShellRouteState(
      showRail: !_fullscreenRoutes.contains(_initialRoute),
      fixedTab: _routeTab(_initialRoute),
    ),
  );
  late final _routeObserver = _GalleryRouteObserver(
    fullscreenRoutes: _fullscreenRoutes,
    routeTab: _routeTab,
    state: _shellState,
  );

  @override
  void dispose() {
    _index.dispose();
    _railExpanded.dispose();
    _shellState.dispose();
    super.dispose();
  }

  static int? _routeTab(String? route) {
    if (route == null) return null;
    if (_appIndexes.contains(route) ||
        GalaxyApp.values.any((app) => app.route == route)) {
      return 1;
    }
    if (StyleSection.values.any((style) => style.route == route)) return 2;
    return null;
  }

  String get _initialRoute {
    final platformRoute =
        WidgetsBinding.instance.platformDispatcher.defaultRouteName;
    return platformRoute != '/' ? platformRoute : widget.initialRoute ?? '/';
  }

  int _initialTab() {
    final route = _initialRoute;
    if (_appIndexes.contains(route) ||
        GalaxyApp.values.any(
          (app) => app.route == route || app.launchRoute == route,
        )) {
      return 1;
    }
    if (StyleSection.values.any((style) => style.route == route)) return 2;
    return 0;
  }

  void _select(int tab) {
    if (_index.value == tab) return;
    FocusManager.instance.primaryFocus?.unfocus();
    _visited.add(tab);
    _index.value = tab;
  }

  WidgetBuilder _page(Widget page, {int? tab}) =>
      (context) => _GalleryFrame(
        index: tab ?? _index.value,
        onSelect: (newIndex) {
          _select(newIndex);
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
        child: page,
      );

  late final _routes = <String, WidgetBuilder>{
    '/': _home,
    '/preview-settings': _page(const SettingsDemoPage()),
    for (final group in Category.values)
      group.route: _page(CategoryPage(group)),
    for (final sample in Sample.values)
      sample.route: _page(ComponentPage(sample)),
    for (final app in GalaxyApp.values)
      app.route: _page(AppOverviewPage(app), tab: 1),
    for (final section in StyleSection.values)
      section.route: _page(
        section == StyleSection.icons
            ? const IconsBrowserPage()
            : StylePage(section),
        tab: 2,
      ),
    '/galaxy-controls': (_) =>
        const GalaxyDemoNavigation(isLaunch: true, child: GalaxyControlsPage()),
    // Existing links now land in the corresponding catalog location.
    '/navigation': _page(const CategoryPage(Category.navigation)),
    '/overlays': _page(const CategoryPage(Category.overlays)),
    for (final route in _appIndexes)
      route: _page(const GalaxyHubPage(), tab: 1),
    ...buildGalaxyDemoRoutes(onMode: _setMode),
  };

  void _setMode(OneUiThemeMode value) => setState(() => mode = value);
  void _setLanguage(GalleryLanguage value) => setState(() => language = value);

  List<Route<dynamic>> _initialRoutes(String route) {
    // A direct demo link returns to the Apps tab in one step. The legacy
    // /galaxy-clones index is also a valid link, so don't add it as a parent.
    final destination = _appIndexes.contains(route) ? null : _routes[route];
    return [
      OneUiPageRoute<void>(
        settings: const RouteSettings(name: '/'),
        builder: _home,
      ),
      if (route != '/' && destination != null)
        OneUiPageRoute<void>(
          settings: RouteSettings(name: route),
          builder: destination,
        ),
    ];
  }

  Widget _home(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: _index,
    builder: (context, index, _) => _GalleryFrame(
      index: index,
      onSelect: _select,
      child: IndexedStack(
        index: index,
        children: [
          for (final (i, page) in const <Widget>[
            ComponentsHome(),
            GalaxyHubPage(),
            StylesPage(),
          ].indexed)
            if (_visited.contains(i))
              TickerMode(
                enabled: index == i,
                child: ExcludeFocus(excluding: index != i, child: page),
              )
            else
              const SizedBox.shrink(),
        ],
      ),
    ),
  );

  Widget _buildShell(BuildContext context, Widget? navigator) {
    final content = KeyedSubtree(
      key: _navigatorSubtreeKey,
      child: navigator ?? const SizedBox.shrink(),
    );
    if (OneUiBreakpoints.isCompact(context)) return content;
    return ListenableBuilder(
      listenable: Listenable.merge([_shellState, _index, _railExpanded]),
      builder: (context, _) {
        final state = _shellState.value;
        if (!state.showRail) return content;
        final l10n = GalleryL10n.of(context);
        final destinations = _galleryDestinations(l10n);
        final selectedIndex = state.fixedTab ?? _index.value;
        return OneUiScaffold(
          body: OneUiNavigationRailLayout(
            rail: OneUiNavigationRail(
              items: destinations,
              selectedIndex: selectedIndex,
              onItemSelected: (newIndex) {
                _select(newIndex);
                _navigatorKey.currentState?.popUntil((route) => route.isFirst);
              },
              expanded: _railExpanded.value,
              onExpandedChanged: (value) => _railExpanded.value = value,
              menuSemanticsLabel: l10n.t('Toggle navigation menu', '탐색 메뉴 전환'),
              footer: OneUiIconButton(
                icon: OneUiTheme.of(context).isDark
                    ? OneUiIcons.lightMode
                    : OneUiIcons.darkMode,
                semanticsLabel: l10n.t('Toggle gallery theme', '갤러리 테마 전환'),
                onPressed: () => PreviewSettings.of(context).onMode(
                  OneUiTheme.of(context).isDark
                      ? OneUiThemeMode.light
                      : OneUiThemeMode.dark,
                ),
              ),
            ),
            body: ClipRect(child: content),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => GalleryLocaleScope(
    language: language,
    onLanguageChanged: _setLanguage,
    child: PreviewSettings(
      mode: mode,
      accent: accent,
      blur: blur,
      onMode: _setMode,
      onAccent: (value) => setState(() => accent = value),
      onBlur: (value) => setState(() => blur = value),
      child: OneUiApp(
        title: 'One UI Gallery',
        navigatorKey: _navigatorKey,
        navigatorObservers: [_heroController, _routeObserver],
        builder: _buildShell,
        onGenerateTitle: (context) => GalleryL10n.of(context).appTitle,
        locale: switch (language) {
          GalleryLanguage.system => null,
          GalleryLanguage.ko => const Locale('ko'),
          GalleryLanguage.en => const Locale('en', 'US'),
        },
        supportedLocales: const [Locale('en', 'US'), Locale('ko')],
        debugShowCheckedModeBanner: false,
        theme: OneUiThemeData.light(primaryColor: accent, blurEnabled: blur),
        darkTheme: OneUiThemeData.dark(primaryColor: accent, blurEnabled: blur),
        themeMode: mode,
        initialRoute: widget.initialRoute,
        onGenerateInitialRoutes: _initialRoutes,
        routes: _routes,
      ),
    ),
  );
}

List<OneUiNavigationRailItem> _galleryDestinations(GalleryL10n l10n) => [
  OneUiNavigationRailItem(
    icon: OneUiIcons.grid,
    label: l10n.tabComponents,
    semanticsLabel: l10n.tabSemantics('Components', '컴포넌트'),
  ),
  OneUiNavigationRailItem(
    icon: OneUiIcons.appsOutline,
    selectedIcon: OneUiIcons.apps,
    label: l10n.tabApps,
    semanticsLabel: l10n.tabSemantics('Apps', '앱 예제'),
  ),
  OneUiNavigationRailItem(
    icon: OneUiIcons.palette,
    label: l10n.tabStyles,
    semanticsLabel: l10n.tabSemantics('Styles', '스타일'),
  ),
];

class _ShellRouteState {
  const _ShellRouteState({required this.showRail, required this.fixedTab});

  final bool showRail;
  final int? fixedTab;

  @override
  bool operator ==(Object other) =>
      other is _ShellRouteState &&
      other.showRail == showRail &&
      other.fixedTab == fixedTab;

  @override
  int get hashCode => Object.hash(showRail, fixedTab);
}

class _GalleryRouteObserver extends NavigatorObserver {
  _GalleryRouteObserver({
    required this.fullscreenRoutes,
    required this.routeTab,
    required this.state,
  });

  final Set<String> fullscreenRoutes;
  final int? Function(String? route) routeTab;
  final ValueNotifier<_ShellRouteState> state;
  final List<PageRoute<dynamic>> _pages = [];
  bool _scheduled = false;

  _ShellRouteState _compute() => _ShellRouteState(
    showRail: !_pages.any((r) => fullscreenRoutes.contains(r.settings.name)),
    fixedTab: _pages.isEmpty ? null : routeTab(_pages.last.settings.name),
  );

  void _sync() {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      if (_scheduled) return;
      _scheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scheduled = false;
        final next = _compute();
        if (state.value != next) state.value = next;
      });
      return;
    }
    final next = _compute();
    if (state.value != next) state.value = next;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute<dynamic>) {
      _pages.add(route);
      _sync();
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute<dynamic> && _pages.remove(route)) {
      _sync();
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute<dynamic> && _pages.remove(route)) {
      _sync();
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    var changed = false;
    final index = oldRoute is PageRoute<dynamic>
        ? _pages.indexOf(oldRoute)
        : -1;
    if (index >= 0) {
      if (newRoute is PageRoute<dynamic>) {
        _pages[index] = newRoute;
      } else {
        _pages.removeAt(index);
      }
      changed = true;
    } else if (newRoute is PageRoute<dynamic>) {
      _pages.add(newRoute);
      changed = true;
    }
    if (changed) _sync();
  }
}

/// Keeps the tab bar available while browsing. Launched apps own their chrome.
class _GalleryFrame extends StatefulWidget {
  const _GalleryFrame({
    required this.index,
    required this.onSelect,
    required this.child,
  });
  final int index;
  final ValueChanged<int> onSelect;
  final Widget child;
  @override
  State<_GalleryFrame> createState() => _GalleryFrameState();
}

class _GalleryFrameState extends State<_GalleryFrame> {
  final contentKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final content = KeyedSubtree(key: contentKey, child: widget.child);
    if (!OneUiBreakpoints.isCompact(context)) {
      return ColoredBox(
        color: OneUiTheme.of(context).colorScheme.background,
        child: content,
      );
    }
    final l10n = GalleryL10n.of(context);
    final destinations = _galleryDestinations(l10n);
    final showLabels =
        MediaQuery.sizeOf(context).width >= 320 &&
        MediaQuery.textScalerOf(context).scale(10) <= 13;
    return OneUiScaffold(
      extendBody: true,
      body: content,
      // Keep the same glass bar in place while catalog pages slide below it.
      bottomNavigationBar: Hero(
        tag: _GalleryFrame,
        transitionOnUserGestures: true,
        child: OneUiNavigationBar(
          style: OneUiNavigationBarStyle.appTabs,
          showLabels: showLabels,
          destinations: [
            for (final item in destinations)
              OneUiNavigationDestination(
                icon: item.icon,
                selectedIcon: item.selectedIcon,
                label: item.label,
                tooltip: showLabels ? null : item.label,
                semanticsLabel: item.semanticsLabel,
              ),
          ],
          selectedIndex: widget.index,
          onDestinationSelected: widget.onSelect,
        ),
      ),
    );
  }
}
