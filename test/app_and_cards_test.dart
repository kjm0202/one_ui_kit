// Used only to prove that the shell does not install Material localization.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' show MaterialLocalizations;
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _host(Widget child, {OneUiThemeMode mode = OneUiThemeMode.light}) =>
    OneUiApp(
      themeMode: mode,
      home: OneUiScaffold(body: child),
    );

Widget _center(Widget child) =>
    Center(child: SizedBox(width: 340, child: child));

const _body = ValueKey('body');
const _bar = ValueKey('bar');
const _rail = ValueKey('rail');
const _fab = ValueKey('fab');
const _toolbar = ValueKey('toolbar');
const _top = ValueKey('top');
const _sheet = ValueKey('sheet');

Widget _slot(Key key, {double? width, double? height}) => SizedBox(
  key: key,
  width: width,
  height: height,
  child: const ColoredBox(color: Color(0xFF334455)),
);

void _size(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class _TestRouter extends RouterDelegate<Object> with ChangeNotifier {
  @override
  Widget build(BuildContext context) =>
      const OneUiScaffold(body: Text('Router page'));

  @override
  Future<void> setNewRoutePath(Object configuration) async {}

  @override
  Future<bool> popRoute() async => false;
}

void main() {
  group('OneUiApp', () {
    testWidgets('both system bars follow the active One UI theme', (
      tester,
    ) async {
      for (final (mode, glyphs) in [
        (OneUiThemeMode.light, Brightness.dark),
        (OneUiThemeMode.dark, Brightness.light),
        (OneUiThemeMode.light, Brightness.dark),
      ]) {
        await tester.pumpWidget(_host(const Text('content'), mode: mode));
        await tester.pumpAndSettle();
        final bar = tester
            .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
              find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
            )
            .value;
        expect(bar.statusBarIconBrightness, glyphs);
        expect(bar.systemNavigationBarIconBrightness, glyphs);
        expect(bar.statusBarColor, const Color(0x00000000));
        expect(bar.systemNavigationBarColor, const Color(0x00000000));
      }
    });
    testWidgets('a page can override the fallback system bar style', (
      tester,
    ) async {
      const custom = SystemUiOverlayStyle(statusBarColor: Color(0xff112233));
      await tester.pumpWidget(
        const OneUiApp(
          home: AnnotatedRegion<SystemUiOverlayStyle>(
            value: custom,
            child: SizedBox.expand(),
          ),
        ),
      );
      final page = find.byWidgetPredicate(
        (widget) =>
            widget is AnnotatedRegion<SystemUiOverlayStyle> &&
            widget.value == custom,
      );
      expect(
        find.ancestor(
          of: page,
          matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        ),
        findsOneWidget,
      );
    });
    testWidgets('light, dark, custom themes and widget localization', (
      tester,
    ) async {
      late BuildContext pageContext;
      final light = OneUiThemeData.light(primaryColor: const Color(0xFF125566));
      final dark = OneUiThemeData.dark(primaryColor: const Color(0xFF996644));
      Widget app(OneUiThemeMode mode) => OneUiApp(
        theme: light,
        darkTheme: dark,
        themeMode: mode,
        home: Builder(
          builder: (context) {
            pageContext = context;
            return const Text('Page');
          },
        ),
      );
      await tester.pumpWidget(app(OneUiThemeMode.light));
      expect(OneUiTheme.of(pageContext), light);
      expect(OneUiIconTheme.of(pageContext).color, light.colorScheme.onSurface);
      expect(DefaultTextStyle.of(pageContext).style, light.textTheme.body);
      expect(ScrollConfiguration.of(pageContext), isA<OneUiScrollBehavior>());
      expect(
        Localizations.of<WidgetsLocalizations>(
          pageContext,
          WidgetsLocalizations,
        ),
        isA<DefaultWidgetsLocalizations>(),
      );
      expect(
        Localizations.of<MaterialLocalizations>(
          pageContext,
          MaterialLocalizations,
        ),
        isNull,
      );
      expect(
        tester.widget<WidgetsApp>(find.byType(WidgetsApp)).color,
        light.colorScheme.primary,
      );
      await tester.pumpWidget(app(OneUiThemeMode.dark));
      await tester.pumpAndSettle();
      expect(OneUiTheme.of(pageContext), dark);
      expect(OneUiIconTheme.of(pageContext).color, dark.colorScheme.onSurface);
      expect(DefaultTextStyle.of(pageContext).style, dark.textTheme.body);
    });

    testWidgets('system mode responds to live platform brightness', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      late BuildContext page;
      await tester.pumpWidget(
        OneUiApp(
          home: Builder(
            builder: (context) {
              page = context;
              return const Text('System');
            },
          ),
        ),
      );
      expect(OneUiTheme.of(page).isDark, isFalse);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(OneUiTheme.of(page).isDark, isTrue);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(OneUiTheme.of(page).isDark, isFalse);
    });

    testWidgets(
      'named route push/pop uses OneUiPageRoute and preserves result',
      (tester) async {
        final navigator = GlobalKey<NavigatorState>();
        late ModalRoute<dynamic> route;
        await tester.pumpWidget(
          OneUiApp(
            navigatorKey: navigator,
            home: const Text('Home'),
            routes: {
              '/next': (context) {
                route = ModalRoute.of(context)!;
                return const Text('Next');
              },
            },
          ),
        );
        final result = navigator.currentState!.pushNamed<String>('/next');
        await tester.pumpAndSettle();
        expect(route, isA<OneUiPageRoute<dynamic>>());
        expect(route.settings.name, '/next');
        expect(find.text('Next'), findsOneWidget);
        navigator.currentState!.pop('done');
        await tester.pumpAndSettle();
        expect(await result, 'done');
        expect(find.text('Home'), findsOneWidget);
      },
    );

    testWidgets('router and builder are inside the theme', (tester) async {
      final delegate = _TestRouter();
      addTearDown(delegate.dispose);
      late BuildContext builderContext;
      await tester.pumpWidget(
        OneUiApp.router(
          routerConfig: RouterConfig<Object>(routerDelegate: delegate),
          themeMode: OneUiThemeMode.dark,
          builder: (context, child) {
            builderContext = context;
            return child!;
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Router page'), findsOneWidget);
      expect(OneUiTheme.of(builderContext).isDark, isTrue);
      expect(
        ScrollConfiguration.of(builderContext),
        isA<OneUiScrollBehavior>(),
      );
    });

    testWidgets('mobile stretch and custom scroll behavior', (tester) async {
      Widget app(ScrollBehavior behavior) => OneUiApp(
        scrollBehavior: behavior,
        home: ListView(children: const [SizedBox(height: 1000)]),
      );
      await tester.pumpWidget(
        app(
          const OneUiScrollBehavior().copyWith(
            platform: TargetPlatform.android,
          ),
        ),
      );
      expect(find.byType(StretchEffect), findsOneWidget);
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
      ScrollPhysics? physics = scroll.position.physics;
      while (physics != null && physics is! ClampingScrollPhysics) {
        physics = physics.parent;
      }
      expect(physics, isA<ClampingScrollPhysics>());
      await tester.drag(find.byType(ListView), const Offset(0, 150));
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, 0);
      await tester.pumpWidget(
        app(
          const ScrollBehavior().copyWith(
            platform: TargetPlatform.iOS,
            overscroll: false,
          ),
        ),
      );
      expect(find.byType(StretchEffect), findsNothing);
    });
  });

  group('OneUiPageRoute', () {
    for (final fullscreen in [false, true]) {
      testWidgets(
        'slide direction and outgoing parallax fullscreen=$fullscreen',
        (tester) async {
          _size(tester, const Size(400, 600));
          final navigator = GlobalKey<NavigatorState>();
          const outgoing = ValueKey('outgoing');
          const incoming = ValueKey('incoming');
          await tester.pumpWidget(
            OneUiApp(navigatorKey: navigator, home: _slot(outgoing)),
          );
          final route = OneUiPageRoute<void>(
            builder: (_) => _slot(incoming),
            fullscreenDialog: fullscreen,
            maintainState: false,
            title: 'Destination',
            barrierDismissible: true,
            settings: const RouteSettings(name: '/destination'),
          );
          expect(route.maintainState, isFalse);
          expect(route.title, 'Destination');
          expect(route.barrierDismissible, isTrue);
          expect(route.settings.name, '/destination');
          expect(route.transitionDuration, const Duration(milliseconds: 450));
          navigator.currentState!.push(route);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 60));
          final next = tester.getTopLeft(find.byKey(incoming));
          final previous = tester.getTopLeft(find.byKey(outgoing));
          double opacity(Key key) => tester
              .widgetList<FadeTransition>(
                find.ancestor(
                  of: find.byKey(key),
                  matching: find.byType(FadeTransition),
                ),
              )
              .fold(1.0, (value, fade) => value * fade.opacity.value);
          expect(opacity(outgoing), 1);
          if (fullscreen) {
            expect(opacity(incoming), closeTo(10 / 83, .001));
            expect(next.dx, closeTo(0, 0.01));
            expect(next.dy, greaterThan(0));
            expect(previous.dx, closeTo(0, 0.01));
          } else {
            expect(next.dx, greaterThan(0));
            expect(next.dy, closeTo(0, 0.01));
            expect(previous.dx, lessThan(0));
            expect(opacity(incoming), 1);
            await tester.pump(const Duration(milliseconds: 40));
            expect(opacity(incoming), 1);
            expect(opacity(outgoing), 1);
          }
          await tester.pumpAndSettle();
          expect(tester.getTopLeft(find.byKey(incoming)), Offset.zero);
          navigator.currentState!.pop();
          await tester.pumpAndSettle();
          expect(tester.getTopLeft(find.byKey(outgoing)), Offset.zero);
        },
      );
    }

    testWidgets('reduced motion removes slide and parallax', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        OneUiApp(navigatorKey: navigator, home: const Text('Home')),
      );
      const key = ValueKey('instant');
      final route = OneUiPageRoute<void>(builder: (_) => _slot(key));
      navigator.currentState!.push(route);
      await tester.pump();
      expect(route.transitionDuration, Duration.zero);
      expect(tester.getTopLeft(find.byKey(key)), Offset.zero);
      expect(find.byType(SlideTransition), findsNothing);
      await tester.pumpAndSettle();
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
    });
  });

  group('OneUiScaffold', () {
    testWidgets('compact/medium/expanded navigation and RTL start side', (
      tester,
    ) async {
      _size(tester, const Size(400, 600));
      Widget app(TextDirection direction) => OneUiApp(
        home: Directionality(
          textDirection: direction,
          child: OneUiScaffold(
            body: _slot(_body),
            appBar: _slot(_top, height: 50),
            bottomNavigationBar: _slot(_bar, height: 64),
            navigationRail: _slot(_rail, width: 80),
          ),
        ),
      );
      await tester.pumpWidget(app(TextDirection.ltr));
      expect(find.byKey(_bar), findsOneWidget);
      expect(find.byKey(_rail), findsNothing);
      expect(
        tester.getRect(find.byKey(_body)),
        const Rect.fromLTWH(0, 50, 400, 486),
      );
      tester.view.physicalSize = const Size(600, 600);
      await tester.pumpAndSettle();
      expect(find.byKey(_bar), findsNothing);
      expect(
        tester.getRect(find.byKey(_rail)),
        const Rect.fromLTWH(0, 0, 80, 600),
      );
      expect(
        tester.getRect(find.byKey(_body)),
        const Rect.fromLTWH(80, 50, 520, 550),
      );
      tester.view.physicalSize = const Size(900, 600);
      await tester.pumpWidget(app(TextDirection.rtl));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byKey(_rail)),
        const Rect.fromLTWH(820, 0, 80, 600),
      );
      expect(
        tester.getRect(find.byKey(_body)),
        const Rect.fromLTWH(0, 50, 820, 550),
      );
    });

    testWidgets(
      'floating toolbar, FAB and actual geometry above bottom bar and sheet',
      (tester) async {
        _size(tester, const Size(400, 600));
        late OneUiScaffoldGeometry geometry;
        await tester.pumpWidget(
          OneUiApp(
            home: OneUiScaffold(
              body: Builder(
                builder: (context) {
                  geometry = OneUiScaffold.maybeOf(context)!;
                  return _slot(_body);
                },
              ),
              bottomNavigationBar: _slot(_bar, height: 60),
              bottomSheet: _slot(_sheet, height: 40),
              floatingToolbar: _slot(_toolbar, width: 180, height: 48),
              floatingActionButton: _slot(_fab, width: 56, height: 56),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byKey(_bar)),
          const Rect.fromLTWH(0, 540, 400, 60),
        );
        expect(
          tester.getRect(find.byKey(_sheet)),
          const Rect.fromLTWH(0, 500, 400, 40),
        );
        expect(
          tester.getRect(find.byKey(_toolbar)),
          const Rect.fromLTWH(110, 436, 180, 48),
        );
        expect(
          tester.getRect(find.byKey(_fab)),
          const Rect.fromLTWH(328, 364, 56, 56),
        );
        expect(geometry.bottomInset.value, 164);
      },
    );

    testWidgets('safe area, keyboard, extend flags and custom background', (
      tester,
    ) async {
      _size(tester, const Size(400, 600));
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
      addTearDown(tester.view.resetPadding);
      const color = Color(0xFF123456);
      Widget app({bool safe = true, bool extend = false, bool resize = true}) =>
          OneUiApp(
            home: OneUiScaffold(
              backgroundColor: color,
              appBar: _slot(_top, height: 40),
              bottomNavigationBar: _slot(_bar, height: 50),
              body: _slot(_body),
              useSafeArea: safe,
              extendBody: extend,
              extendBodyBehindAppBar: extend,
              resizeToAvoidBottomInset: resize,
            ),
          );
      await tester.pumpWidget(app());
      expect(
        tester.getRect(find.byKey(_body)),
        const Rect.fromLTWH(0, 64, 400, 466),
      );
      expect(tester.getRect(find.byKey(_bar)).bottom, 580);
      expect(
        MediaQuery.paddingOf(tester.element(find.byKey(_body))),
        EdgeInsets.zero,
      );
      expect(
        tester
            .widgetList<ColoredBox>(find.byType(ColoredBox))
            .any((box) => box.color == color),
        isTrue,
      );
      await tester.pumpWidget(app(safe: false, extend: true));
      expect(
        tester.getRect(find.byKey(_body)),
        const Rect.fromLTWH(0, 0, 400, 600),
      );
      tester.view.padding = const FakeViewPadding(top: 24);
      tester.view.viewInsets = const FakeViewPadding(bottom: 200);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(app());
      expect(tester.getRect(find.byKey(_bar)).bottom, 400);
      expect(
        MediaQuery.viewInsetsOf(tester.element(find.byKey(_body))).bottom,
        0,
      );
      await tester.pumpWidget(app(resize: false));
      expect(tester.getRect(find.byKey(_bar)).bottom, 600);
      expect(
        MediaQuery.viewInsetsOf(tester.element(find.byKey(_body))).bottom,
        200,
      );
    });
  });

  group('Layout and cards', () {
    testWidgets('container uses theme surface, squircle, sizing and blur', (
      tester,
    ) async {
      const content = ValueKey('content');
      await tester.pumpWidget(
        _host(
          const Center(
            child: OneUiContainer(
              width: 200,
              height: 100,
              padding: EdgeInsets.all(10),
              margin: EdgeInsets.all(5),
              alignment: Alignment.center,
              child: SizedBox(key: content, width: 40, height: 20),
            ),
          ),
        ),
      );
      final decoration = tester
          .widgetList<Container>(
            find.descendant(
              of: find.byType(OneUiContainer),
              matching: find.byType(Container),
            ),
          )
          .map((widget) => widget.decoration)
          .whereType<ShapeDecoration>()
          .single;
      expect(decoration.color, OneUiColors.lightContainerBackground);
      expect(
        (decoration.shape as OneUiSquircleBorder).borderRadius,
        OneUiRadius.cardBorder,
      );
      expect(tester.getSize(find.byType(OneUiContainer)), const Size(210, 110));
      expect(tester.getSize(find.byKey(content)), const Size(40, 20));
      await tester.pumpWidget(
        _host(
          const Center(
            child: OneUiContainer(
              useBlur: true,
              width: 200,
              height: 100,
              child: Text('Blur'),
            ),
          ),
        ),
      );
      expect(find.byType(OneUiBlurSurface), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
    });

    testWidgets(
      'panel shows handle, title, actions, bottom bar and optional blur',
      (tester) async {
        Widget panel(bool handle, bool blur) => _host(
          _center(
            OneUiPanel(
              showHandle: handle,
              useBlur: blur,
              title: 'Panel',
              actions: const [Text('Action')],
              bottomBar: const Text('Bottom'),
              child: const Text('Body'),
            ),
          ),
        );
        await tester.pumpWidget(panel(true, false));
        expect(find.text('Panel'), findsOneWidget);
        expect(find.text('Action'), findsOneWidget);
        expect(find.text('Bottom'), findsOneWidget);
        expect(find.text('Body'), findsOneWidget);
        final solidHeight = tester.getSize(find.byType(OneUiPanel)).height;
        expect(find.byType(BackdropFilter), findsNothing);
        await tester.pumpWidget(panel(false, true));
        expect(find.byType(BackdropFilter), findsOneWidget);
        expect(
          tester.getSize(find.byType(OneUiPanel)).height,
          lessThan(solidHeight),
        );
      },
    );

    testWidgets('enlarged header typography and pill action; section heading', (
      tester,
    ) async {
      int actions = 0;
      await tester.pumpWidget(
        _host(
          _center(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                OneUiEnlargedHeader(
                  icon: const SizedBox(
                    key: ValueKey('header icon'),
                    width: 56,
                    height: 56,
                  ),
                  title: 'Settings',
                  subtitle: 'Description',
                  actionLabel: 'Manage',
                  onActionPressed: () => actions++,
                ),
                const OneUiSectionHeader(
                  title: 'Connections',
                  trailing: Text('More'),
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('header icon')), findsOneWidget);
      expect(
        tester.getSize(find.byType(OneUiEnlargedHeader)).height,
        greaterThanOrEqualTo(220),
      );
      final title = DefaultTextStyle.of(tester.element(find.text('Settings')))
          .style;
      expect(title.fontSize, 30);
      expect(title.fontWeight, FontWeight.w700);
      final subtitle = DefaultTextStyle.of(
        tester.element(find.text('Description')),
      ).style;
      expect(subtitle.fontSize, 15);
      expect(subtitle.color, OneUiThemeData.light().colorScheme.onSurface);
      final section = tester.widget<Text>(find.text('Connections')).style!;
      expect(section.fontSize, 13);
      expect(section.fontWeight, FontWeight.w600);
      expect(
        section.color,
        OneUiThemeData.light().colorScheme.onSurfaceVariant,
      );
      expect(find.text('More'), findsOneWidget);
      await tester.tap(find.text('Manage'));
      await tester.pumpAndSettle();
      expect(actions, 1);
    });

    for (final mode in OneUiThemeMode.values.where(
      (mode) => mode != OneUiThemeMode.system,
    )) {
      testWidgets('header action pill and subtitle match $mode', (
        tester,
      ) async {
        final colors =
            (mode == OneUiThemeMode.light
                    ? OneUiThemeData.light()
                    : OneUiThemeData.dark())
                .colorScheme;
        Widget header({bool? pill}) => _host(
          Center(
            child: OneUiEnlargedHeader(
              title: 'Header',
              subtitle: 'Subtitle',
              icon: const SizedBox(key: ValueKey('sized icon')),
              iconSize: 70,
              actionLabel: 'Action',
              actionPill: pill,
              onActionPressed: () {},
            ),
          ),
          mode: mode,
        );

        Container actionContainer() => tester.widget<Container>(
          find
              .ancestor(
                of: find.text('Action'),
                matching: find.byType(Container),
              )
              .first,
        );
        await tester.pumpWidget(header());
        expect(
          tester.getSize(find.byKey(const ValueKey('sized icon'))),
          const Size(70, 70),
        );
        expect(
          DefaultTextStyle.of(tester.element(find.text('Subtitle')))
              .style
              .color,
          colors.onSurface,
        );
        expect(
          actionContainer().padding,
          const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        );
        final decoration = actionContainer().decoration! as BoxDecoration;
        expect(decoration.color, colors.containerBackground);
        expect(decoration.borderRadius, OneUiRadius.pillBorder);
        await tester.pumpWidget(header(pill: false));
        expect((actionContainer().decoration! as BoxDecoration).color, isNull);
      });
    }

    for (final size in OneUiAppIconSize.values) {
      testWidgets('app icon $size clips the cover to a squircle', (
        tester,
      ) async {
        final extent = switch (size) {
          OneUiAppIconSize.small => 64.0,
          OneUiAppIconSize.medium => 68.0,
          OneUiAppIconSize.large => 74.0,
        };
        const cover = ValueKey('app icon cover');
        await tester.pumpWidget(
          _host(
            Center(
              child: OneUiAppIcon(
                size: size,
                child: const ColoredBox(key: cover, color: Color(0xFFAA0000)),
              ),
            ),
          ),
        );
        expect(tester.getSize(find.byType(OneUiAppIcon)), Size.square(extent));
        expect(tester.getSize(find.byKey(cover)), Size.square(extent));
        final clip = tester.widget<ClipPath>(
          find.descendant(
            of: find.byType(OneUiAppIcon),
            matching: find.byType(ClipPath),
          ),
        );
        final shape =
            (clip.clipper! as ShapeBorderClipper).shape as OneUiSquircleBorder;
        expect(shape.smoothing, 0.8);
        expect(shape.borderRadius, BorderRadius.circular(extent * 0.35));
        final path = shape.getOuterPath(Offset.zero & Size.square(extent));
        expect(path.contains(const Offset(0.5, 0.5)), isFalse);
        expect(path.contains(Offset(extent / 2, extent / 2)), isTrue);
      });
    }

    testWidgets('app icon supports gradient, badge, tap and semantics', (
      tester,
    ) async {
      int taps = 0;
      final semantics = tester.ensureSemantics();
      const background = Color(0xFF123456);
      const gradient = LinearGradient(
        colors: [Color(0xFF223344), Color(0xFF556677)],
      );
      const badge = ValueKey('badge');
      await tester.pumpWidget(
        _host(
          Center(
            child: OneUiAppIcon(
              icon: const SizedBox(
                key: ValueKey('glyph'),
                width: 20,
                height: 20,
              ),
              backgroundColor: background,
              gradient: gradient,
              badge: const SizedBox(key: badge, width: 18, height: 18),
              semanticsLabel: 'Open Gallery',
              onTap: () => taps++,
            ),
          ),
        ),
      );
      final icon = find.byType(OneUiAppIcon);
      final bounds = tester.getRect(icon);
      final badgeBounds = tester.getRect(find.byKey(badge));
      expect(badgeBounds.topRight, bounds.topRight);
      expect(
        tester.getSize(find.byKey(const ValueKey('glyph'))),
        const Size(20, 20),
      );
      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(ClipPath),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, background);
      expect(decoration.gradient, gradient);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Open Gallery')),
        isSemantics(isButton: true, isEnabled: true, hasTapAction: true),
      );
      await tester.tap(icon);
      await tester.pumpAndSettle();
      expect(taps, 1);
      semantics.dispose();
    });

    for (final style in OneUiAlbumCardStyle.values) {
      for (final size in OneUiAlbumCardSize.values) {
        testWidgets('album $style $size geometry and caption', (tester) async {
          final collection = style == OneUiAlbumCardStyle.galleryCollection;
          final gallery = style == OneUiAlbumCardStyle.gallery || collection;
          final overlay = style != OneUiAlbumCardStyle.legacy;
          final big = size == OneUiAlbumCardSize.big;
          final width = gallery ? 165.0 : (big ? 186.0 : 124.0);
          const cover = ValueKey('album cover');
          var taps = 0;
          await tester.pumpWidget(
            _host(
              Center(
                child: OneUiAlbumCard(
                  title: 'Album',
                  subtitle: '2008',
                  cover: const ColoredBox(key: cover, color: Color(0xFF112233)),
                  style: style,
                  size: size,
                  onTap: () => taps++,
                ),
              ),
            ),
          );
          final album = find.byType(OneUiAlbumCard);
          final bounds = tester.getRect(album);
          final coverBounds = tester.getRect(find.byKey(cover));
          expect(bounds.width, width);
          expect(coverBounds.width, width);
          final feedback = tester.widget<OneUiTappable>(
            find.descendant(of: album, matching: find.byType(OneUiTappable)),
          );
          final squircles = find.descendant(
            of: album,
            matching: find.byType(OneUiClipSquircle),
          );
          if (gallery) {
            final titleArea = tester.getRect(
              find
                  .ancestor(
                    of: find.text('Album'),
                    matching: find.byType(Column),
                  )
                  .first,
            );
            expect(titleArea.left - bounds.left, 6);
            expect(bounds.right - titleArea.right, 6);
            expect(bounds.bottom - titleArea.bottom, 6);
            expect(titleArea.height, closeTo(100 / 3, .01));
            // AlbumsViewHolderFactory.getGridRoundRadiusId selects
            // album_view_corner_radius_grid_blur for the 1.2 portrait grid.
            const radius = BorderRadius.all(Radius.circular(12));
            final clip = tester.widget<ClipRRect>(
              find.descendant(of: album, matching: find.byType(ClipRRect)),
            );
            expect(clip.borderRadius, radius);
            expect(clip.clipBehavior, Clip.antiAlias);
            expect(squircles, findsNothing);
            expect(
              feedback.shape,
              const RoundedRectangleBorder(borderRadius: radius),
            );
          } else {
            final radius = BorderRadius.circular(big ? 24 : 16);
            final clip = tester.widget<OneUiClipSquircle>(squircles);
            expect(clip.borderRadius, radius);
            expect(clip.smoothing, .8);
            expect(
              feedback.shape,
              OneUiSquircleBorder(borderRadius: radius, smoothing: .8),
            );
          }
          expect(find.text('2008'), findsOneWidget);
          if (overlay) {
            expect(bounds.height, gallery ? 198 : (big ? 220 : 146));
            expect(coverBounds, bounds);
            if (collection) {
              expect(find.byType(BackdropFilter), findsNothing);
              expect(
                tester.widget<Text>(find.text('2008')).style!.color,
                OneUiThemeData.light().colorScheme.onSurfaceVariant,
              );
            } else {
              expect(find.byType(BackdropFilter), findsOneWidget);
              final blur = tester.getRect(find.byType(BackdropFilter));
              expect(blur.height, big ? 71 : 47);
              expect(blur.bottom, bounds.bottom);
            }
            expect(
              coverBounds.contains(tester.getCenter(find.text('Album'))),
              isTrue,
            );
            expect(
              tester.widget<Text>(find.text('Album')).style!.color,
              collection
                  ? OneUiThemeData.light().colorScheme.onSurface
                  : OneUiColors.white,
            );
          } else {
            expect(bounds.height, closeTo(big ? 238 : 238 * 2 / 3, 2));
            expect(coverBounds.height, width);
            expect(
              tester.getTopLeft(find.text('Album')).dy - coverBounds.bottom,
              closeTo(big ? 9 : 6, 0.1),
            );
            expect(find.byType(BackdropFilter), findsNothing);
            expect(
              tester.widget<Text>(find.text('Album')).style!.color,
              OneUiThemeData.light().colorScheme.onSurface,
            );
          }
          await tester.tap(album);
          await tester.pumpAndSettle();
          expect(taps, 1);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets(
      'album without blur or subtitle keeps gradient and supports tap',
      (tester) async {
        int taps = 0;
        await tester.pumpWidget(
          OneUiApp(
            theme: OneUiThemeData.light(blurEnabled: false),
            themeMode: OneUiThemeMode.light,
            home: OneUiScaffold(
              body: Center(
                child: OneUiAlbumCard(
                  title: 'Only title',
                  style: OneUiAlbumCardStyle.modern,
                  size: OneUiAlbumCardSize.small,
                  onTap: () => taps++,
                ),
              ),
            ),
          ),
        );
        expect(find.byType(BackdropFilter), findsNothing);
        final album = find.byType(OneUiAlbumCard);
        final decorated = tester.widgetList<DecoratedBox>(
          find.descendant(of: album, matching: find.byType(DecoratedBox)),
        );
        expect(
          decorated.any(
            (box) =>
                box.decoration is BoxDecoration &&
                (box.decoration as BoxDecoration).gradient is LinearGradient,
          ),
          isTrue,
        );
        expect(tester.getSize(album), const Size(124, 146));
        await tester.tap(find.text('Only title'));
        await tester.pumpAndSettle();
        expect(taps, 1);
      },
    );

    for (final mode in [OneUiThemeMode.light, OneUiThemeMode.dark]) {
      testWidgets('note card $mode geometry and default colors', (
        tester,
      ) async {
        await tester.pumpWidget(
          _host(
            const Center(
              child: OneUiNoteCard(title: 'Note', date: 'Aug 28'),
            ),
            mode: mode,
          ),
        );
        final colors =
            (mode == OneUiThemeMode.light
                    ? OneUiThemeData.light()
                    : OneUiThemeData.dark())
                .colorScheme;
        final note = find.byType(OneUiNoteCard);
        final clip = find.descendant(
          of: note,
          matching: find.byType(OneUiClipSquircle),
        );
        expect(tester.getSize(note).width, 117);
        expect(tester.getSize(note).height, closeTo(223, 2));
        expect(tester.getSize(clip), const Size(117, 165));
        expect(
          tester.widget<OneUiClipSquircle>(clip).borderRadius,
          const BorderRadius.all(Radius.circular(12)),
        );
        expect(
          tester
              .widget<ColoredBox>(
                find.descendant(of: clip, matching: find.byType(ColoredBox)),
              )
              .color,
          colors.containerBackground,
        );
        final title = tester.widget<Text>(find.text('Note')).style!;
        final date = tester.widget<Text>(find.text('Aug 28')).style!;
        expect(title.fontSize, 17);
        expect(title.fontWeight, FontWeight.w600);
        expect(title.color, colors.onSurface);
        expect(date.fontSize, 14);
        expect(date.fontWeight, FontWeight.w400);
        expect(
          date.color,
          mode == OneUiThemeMode.dark
              ? const Color(0xFF99999E)
              : const Color(0xFF848487),
        );
        expect(
          tester.getTopLeft(find.text('Note')).dy - tester.getRect(clip).bottom,
          10,
        );
      });
    }

    testWidgets('note custom preview, subtitle, width and tap', (tester) async {
      int taps = 0;
      const cover = ValueKey('note cover');
      const background = Color(0xFF556677);
      await tester.pumpWidget(
        _host(
          Center(
            child: OneUiNoteCard(
              title: 'Shopping list',
              subtitle: 'Three items',
              width: 234,
              backgroundColor: background,
              cover: const SizedBox(key: cover),
              onTap: () => taps++,
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byKey(cover)), const Size(234, 330));
      expect(find.text('Three items'), findsOneWidget);
      await tester.tap(find.text('Shopping list'));
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('card tap and long press; divider geometry and theme', (
      tester,
    ) async {
      int taps = 0, longs = 0;
      await tester.pumpWidget(
        _host(
          _center(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                OneUiCard(
                  onTap: () => taps++,
                  onLongPress: () => longs++,
                  child: const Text('Card'),
                ),
                const OneUiDivider(height: 10, indent: 20, endIndent: 30),
                const SizedBox(
                  height: 24,
                  child: OneUiVerticalDivider(
                    width: 8,
                    indent: 2,
                    endIndent: 3,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      final recoil = tester.widget<OneUiTappable>(find.byType(OneUiTappable));
      expect(recoil.pressScale, .98);
      expect(recoil.pressDuration, const Duration(milliseconds: 100));
      expect(recoil.releaseDuration, const Duration(milliseconds: 350));
      expect(recoil.pressCurve, Curves.linear);
      expect(recoil.releaseCurve, OneUiMotion.standard);
      await tester.tap(find.text('Card'));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Card'));
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(longs, 1);
      expect(tester.getSize(find.byType(OneUiDivider)).height, 10);
      expect(
        tester.getSize(find.byType(OneUiVerticalDivider)),
        const Size(8, 24),
      );
    });

    testWidgets('group inserts only N-1 dividers and uses one surface', (
      tester,
    ) async {
      Widget group(int count, {bool dividers = true}) => _host(
        _center(
          OneUiCardGroup(
            header: 'Header',
            footer: 'Footer',
            showDividers: dividers,
            dividerIndent: 12,
            dividerEndIndent: 16,
            children: List.generate(
              count,
              (i) => OneUiListTile(title: 'Item $i'),
            ),
          ),
        ),
      );
      await tester.pumpWidget(group(3));
      expect(find.byType(OneUiDivider), findsNWidgets(2));
      expect(find.byType(OneUiCard), findsOneWidget);
      expect(find.text('Header'), findsOneWidget);
      expect(find.text('Footer'), findsOneWidget);
      expect(
        tester.widget<OneUiDivider>(find.byType(OneUiDivider).first).indent,
        12,
      );
      expect(tester.widget<Text>(find.text('Footer')).style!.fontSize, 12);
      await tester.pumpWidget(group(1));
      expect(find.byType(OneUiDivider), findsNothing);
      await tester.pumpWidget(group(3, dividers: false));
      expect(find.byType(OneUiDivider), findsNothing);
    });

    testWidgets('group skips explicitly hidden rows when placing dividers', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          _center(
            const OneUiCardGroup(
              children: [
                Visibility(
                  visible: false,
                  child: OneUiListTile(title: 'Hidden first'),
                ),
                OneUiListTile(title: 'Visible first'),
                Offstage(child: OneUiListTile(title: 'Hidden middle')),
                OneUiListTile(title: 'Visible last'),
                Visibility(
                  visible: false,
                  child: OneUiListTile(title: 'Hidden last'),
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.byType(OneUiDivider), findsOneWidget);
      expect(find.text('Visible first'), findsOneWidget);
      expect(find.text('Visible last'), findsOneWidget);
      expect(find.text('Hidden middle'), findsNothing);
    });

    testWidgets('a compact subtitle gap keeps the minimum row height', (
      tester,
    ) async {
      for (final gap in [0.0, 1.0, 2.0]) {
        await tester.pumpWidget(
          _host(
            _center(
              OneUiListTile(
                title: 'Display',
                subtitle: 'Adaptive',
                subtitleGap: gap,
                minHeight: 96,
              ),
            ),
          ),
        );
        expect(tester.getSize(find.byType(OneUiListTile)).height, 96);
        final label = tester.getRect(find.text('Display'));
        expect(tester.getTopLeft(find.text('Adaptive')).dy - label.bottom, gap);
      }
    });

    for (final mode in [OneUiThemeMode.light, OneUiThemeMode.dark]) {
      testWidgets('standalone tile and independent trailing action in $mode', (
        tester,
      ) async {
        int bodyTaps = 0, trailingTaps = 0;
        final semantics = tester.ensureSemantics();
        Widget tile(bool enabled) => _host(
          _center(
            OneUiListTile(
              title: 'Wi-Fi',
              subtitle: 'Connected',
              highlightSubtitle: true,
              leading: const SizedBox(width: 24, height: 24),
              showVerticalDivider: true,
              enabled: enabled,
              selected: true,
              onTap: () => bodyTaps++,
              semanticsLabel: 'Open Wi-Fi',
              trailing: OneUiTappable(
                onTap: () => trailingTaps++,
                semanticsLabel: 'Toggle Wi-Fi',
                child: const SizedBox(
                  width: 48,
                  height: 30,
                  child: Text('Toggle'),
                ),
              ),
            ),
          ),
          mode: mode,
        );
        await tester.pumpWidget(tile(true));
        expect(find.byType(OneUiCard), findsOneWidget);
        expect(find.byType(OneUiVerticalDivider), findsOneWidget);
        final theme = mode == OneUiThemeMode.light
            ? OneUiThemeData.light()
            : OneUiThemeData.dark();
        expect(
          DefaultTextStyle.of(tester.element(find.text('Connected')))
              .style
              .color,
          theme.colorScheme.primary,
        );
        expect(
          tester.getSemantics(find.bySemanticsLabel(RegExp('Open Wi-Fi'))),
          isSemantics(
            isSelected: true,
            isButton: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        await tester.tap(find.text('Wi-Fi'));
        await tester.pumpAndSettle();
        expect(bodyTaps, 1);
        await tester.tap(find.text('Toggle'));
        await tester.pumpAndSettle();
        expect(trailingTaps, 1);
        expect(bodyTaps, 1);
        await tester.pumpWidget(tile(false));
        await tester.tap(find.text('Wi-Fi'), warnIfMissed: false);
        await tester.tap(find.text('Toggle'), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(bodyTaps, 1);
        expect(trailingTaps, 1);
        expect(
          tester.getSemantics(find.bySemanticsLabel(RegExp('Open Wi-Fi'))),
          isSemantics(isEnabled: false, hasTapAction: false),
        );
        semantics.dispose();
      });
    }
  });
}
