import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/one_ui_icon_theme.dart';
import 'one_ui_page_route.dart';
import 'one_ui_scroll_behavior.dart';

/// Controls how the application's theme is selected.
enum OneUiThemeMode {
  /// Follow the platform brightness.
  system,

  /// Always use the light theme.
  light,

  /// Always use the dark theme.
  dark,
}

/// A WidgetsApp-based application shell for the One UI design system.
///
/// Use the default constructor for [home], [routes], and imperative
/// navigation. Use [OneUiApp.router] for a Flutter router configuration.
/// [themeMode] defaults to the platform brightness and chooses between
/// [theme] and [darkTheme].
///
/// System bar icons contrast with the active theme background. A screen can
/// customize them using a nested `AnnotatedRegion<SystemUiOverlayStyle>`,
/// including in [builder].
class OneUiApp extends StatefulWidget {
  /// Creates an application with a conventional named-route navigator.
  const OneUiApp({
    super.key,
    this.theme,
    this.darkTheme,
    this.themeMode = OneUiThemeMode.system,
    this.builder,
    this.title = '',
    this.onGenerateTitle,
    this.color,
    this.locale,
    this.localizationsDelegates,
    this.localeListResolutionCallback,
    this.localeResolutionCallback,
    this.supportedLocales = const [Locale('en', 'US')],
    this.scrollBehavior,
    this.showPerformanceOverlay = false,
    this.showSemanticsDebugger = false,
    this.debugShowCheckedModeBanner = true,
    this.shortcuts,
    this.actions,
    this.restorationScopeId,
    this.home,
    this.routes = const {},
    this.initialRoute,
    this.onGenerateRoute,
    this.onGenerateInitialRoutes,
    this.onUnknownRoute,
    this.navigatorKey,
    this.navigatorObservers = const [],
  }) : routeInformationProvider = null,
       routeInformationParser = null,
       routerDelegate = null,
       backButtonDispatcher = null,
       routerConfig = null,
       _router = false;

  /// Creates an application that uses Flutter's declarative Router.
  const OneUiApp.router({
    super.key,
    this.theme,
    this.darkTheme,
    this.themeMode = OneUiThemeMode.system,
    this.builder,
    this.title = '',
    this.onGenerateTitle,
    this.color,
    this.locale,
    this.localizationsDelegates,
    this.localeListResolutionCallback,
    this.localeResolutionCallback,
    this.supportedLocales = const [Locale('en', 'US')],
    this.scrollBehavior,
    this.showPerformanceOverlay = false,
    this.showSemanticsDebugger = false,
    this.debugShowCheckedModeBanner = true,
    this.shortcuts,
    this.actions,
    this.restorationScopeId,
    this.routeInformationProvider,
    this.routeInformationParser,
    this.routerDelegate,
    this.backButtonDispatcher,
    this.routerConfig,
  }) : home = null,
       routes = const {},
       initialRoute = null,
       onGenerateRoute = null,
       onGenerateInitialRoutes = null,
       onUnknownRoute = null,
       navigatorKey = null,
       navigatorObservers = const [],
       _router = true,
       assert(routerConfig != null || routerDelegate != null),
       assert(
         routerConfig == null ||
             (routeInformationProvider == null &&
                 routeInformationParser == null &&
                 routerDelegate == null &&
                 backButtonDispatcher == null),
       );

  /// Light theme; defaults to the standard light palette.
  final OneUiThemeData? theme;

  /// Dark theme; defaults to the standard dark palette.
  final OneUiThemeData? darkTheme;

  /// Theme selection policy.
  final OneUiThemeMode themeMode;

  /// Builds content around the navigator or router, inside the One UI theme.
  ///
  /// Include the supplied child in the returned widget tree to keep the
  /// application's navigator or router mounted.
  final TransitionBuilder? builder;

  /// Application title.
  final String title;

  /// Generates a localized application title.
  final GenerateAppTitle? onGenerateTitle;

  /// Application color used by the operating system.
  final Color? color;

  /// Explicit locale, or the platform locale when omitted.
  final Locale? locale;

  /// Additional localization delegates.
  final Iterable<LocalizationsDelegate<dynamic>>? localizationsDelegates;

  /// Resolves the platform locale list.
  final LocaleListResolutionCallback? localeListResolutionCallback;

  /// Resolves a single platform locale.
  final LocaleResolutionCallback? localeResolutionCallback;

  /// Locales supported by the application.
  final Iterable<Locale> supportedLocales;

  /// Overrides the default One UI scroll behavior.
  final ScrollBehavior? scrollBehavior;

  /// Shows the Flutter performance overlay.
  final bool showPerformanceOverlay;

  /// Shows the Flutter semantics debugger.
  final bool showSemanticsDebugger;

  /// Shows the debug banner in debug builds.
  final bool debugShowCheckedModeBanner;

  /// Application keyboard shortcuts.
  final Map<ShortcutActivator, Intent>? shortcuts;

  /// Application keyboard actions.
  final Map<Type, Action<Intent>>? actions;

  /// Identifier for application state restoration.
  final String? restorationScopeId;

  /// Widget for the default route.
  final Widget? home;

  /// Named route builders.
  final Map<String, WidgetBuilder> routes;

  /// Initial named route.
  final String? initialRoute;

  /// Generates routes not present in the route table.
  final RouteFactory? onGenerateRoute;

  /// Generates the initial route stack.
  final InitialRouteListFactory? onGenerateInitialRoutes;

  /// Handles unresolved route names.
  final RouteFactory? onUnknownRoute;

  /// Key for accessing the navigator.
  final GlobalKey<NavigatorState>? navigatorKey;

  /// Observers attached to the navigator.
  final List<NavigatorObserver> navigatorObservers;

  /// Provides route information to the router.
  final RouteInformationProvider? routeInformationProvider;

  /// Parses route information.
  final RouteInformationParser<Object>? routeInformationParser;

  /// Builds the navigation stack from router state.
  final RouterDelegate<Object>? routerDelegate;

  /// Dispatches system back-button events.
  final BackButtonDispatcher? backButtonDispatcher;

  /// Combined router configuration.
  final RouterConfig<Object>? routerConfig;

  final bool _router;

  @override
  State<OneUiApp> createState() => _OneUiAppState();
}

class _OneUiAppState extends State<OneUiApp> {
  OneUiThemeData _resolveTheme(BuildContext context) {
    final dark = switch (widget.themeMode) {
      OneUiThemeMode.light => false,
      OneUiThemeMode.dark => true,
      OneUiThemeMode.system =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark,
    };
    return dark
        ? widget.darkTheme ?? OneUiThemeData.dark()
        : widget.theme ?? OneUiThemeData.light();
  }

  Widget _buildThemed(BuildContext context, Widget? child) =>
      AnimatedOneUiTheme(
        data: _resolveTheme(context),
        child: Builder(
          builder: (context) {
            final theme = OneUiTheme.of(context);
            // The bars overlay the viewport. Put this fallback outside the
            // navigator so an individual page can still supply its own style.
            final background = theme.colorScheme.background;
            // Black and white glyphs have equal contrast near this luminance.
            final darkBackground = background.a == 1
                ? background.computeLuminance() < .179
                : theme.isDark;
            final style = darkBackground
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: style.copyWith(
                statusBarColor: const Color(0x00000000),
                systemNavigationBarColor: const Color(0x00000000),
                systemNavigationBarDividerColor: const Color(0x00000000),
                systemStatusBarContrastEnforced: false,
                systemNavigationBarContrastEnforced: false,
                systemNavigationBarIconBrightness: darkBackground
                    ? Brightness.light
                    : Brightness.dark,
              ),
              child: OneUiIconTheme(
                data: OneUiIconThemeData(color: theme.colorScheme.onSurface),
                child: DefaultTextStyle(
                  style: theme.textTheme.body,
                  child: ScrollConfiguration(
                    behavior:
                        widget.scrollBehavior ?? const OneUiScrollBehavior(),
                    child: Builder(
                      builder: (context) =>
                          widget.builder?.call(context, child) ??
                          child ??
                          const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = _resolveTheme(context);
    if (widget._router) {
      return WidgetsApp.router(
        routeInformationProvider: widget.routeInformationProvider,
        routeInformationParser: widget.routeInformationParser,
        routerDelegate: widget.routerDelegate,
        backButtonDispatcher: widget.backButtonDispatcher,
        routerConfig: widget.routerConfig,
        title: widget.title,
        onGenerateTitle: widget.onGenerateTitle,
        locale: widget.locale,
        localizationsDelegates: widget.localizationsDelegates,
        localeListResolutionCallback: widget.localeListResolutionCallback,
        localeResolutionCallback: widget.localeResolutionCallback,
        supportedLocales: widget.supportedLocales,
        showPerformanceOverlay: widget.showPerformanceOverlay,
        showSemanticsDebugger: widget.showSemanticsDebugger,
        debugShowCheckedModeBanner: widget.debugShowCheckedModeBanner,
        shortcuts: widget.shortcuts,
        actions: widget.actions,
        restorationScopeId: widget.restorationScopeId,
        color: widget.color ?? theme.colorScheme.primary,
        textStyle: theme.textTheme.body,
        builder: _buildThemed,
      );
    }
    return WidgetsApp(
      home: widget.home,
      routes: widget.routes,
      initialRoute: widget.initialRoute,
      onGenerateRoute: widget.onGenerateRoute,
      onGenerateInitialRoutes: widget.onGenerateInitialRoutes,
      onUnknownRoute: widget.onUnknownRoute,
      navigatorKey: widget.navigatorKey,
      navigatorObservers: widget.navigatorObservers,
      title: widget.title,
      onGenerateTitle: widget.onGenerateTitle,
      locale: widget.locale,
      localizationsDelegates: widget.localizationsDelegates,
      localeListResolutionCallback: widget.localeListResolutionCallback,
      localeResolutionCallback: widget.localeResolutionCallback,
      supportedLocales: widget.supportedLocales,
      showPerformanceOverlay: widget.showPerformanceOverlay,
      showSemanticsDebugger: widget.showSemanticsDebugger,
      debugShowCheckedModeBanner: widget.debugShowCheckedModeBanner,
      shortcuts: widget.shortcuts,
      actions: widget.actions,
      restorationScopeId: widget.restorationScopeId,
      color: widget.color ?? theme.colorScheme.primary,
      textStyle: theme.textTheme.body,
      builder: _buildThemed,
      pageRouteBuilder: <T>(settings, builder) =>
          OneUiPageRoute<T>(settings: settings, builder: builder),
    );
  }
}
