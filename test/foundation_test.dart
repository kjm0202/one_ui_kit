import 'dart:ui' as ui;

import 'package:flutter/rendering.dart'
    show RenderRepaintBoundary, RendererBinding;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _host(
  Widget child, {
  OneUiThemeData? theme,
  MediaQueryData media = const MediaQueryData(size: Size(400, 800)),
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: MediaQuery(
    data: media,
    child: theme == null
        ? Center(child: child)
        : OneUiTheme(
            data: theme,
            child: Center(child: child),
          ),
  ),
);

List<Color> _roles(OneUiColorScheme scheme) => [
  scheme.primary,
  scheme.onPrimary,
  scheme.secondary,
  scheme.secondaryMuted,
  scheme.background,
  scheme.containerBackground,
  scheme.foreground,
  scheme.component,
  scheme.onSurface,
  scheme.onSurfaceVariant,
  scheme.divider,
  scheme.border,
  scheme.nav,
  scheme.navSelected,
  scheme.blurTint,
  scheme.scrim,
  scheme.pressedOverlay,
  scheme.hoverOverlay,
  scheme.error,
  scheme.onError,
  scheme.cameraAccent,
];

List<TextStyle> _styles(OneUiTextTheme theme) => [
  theme.title,
  theme.heading,
  theme.subtitle,
  theme.subheading,
  theme.subheadingEmphasised,
  theme.body,
  theme.bodyEmphasised,
  theme.labelLarge,
  theme.labelMedium,
  theme.labelSmall,
  theme.caption,
];

Container _surface(WidgetTester tester) => tester.widget<Container>(
  find.descendant(
    of: find.byType(OneUiBlurSurface),
    matching: find.byType(Container),
  ),
);

AnimatedContainer _feedback(WidgetTester tester) =>
    tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(OneUiTappable),
        matching: find.byType(AnimatedContainer),
      ),
    );

void main() {
  group('Color tokens and scheme', () {
    test('default colors and gradient', () {
      expect(OneUiColors.white, const Color(0xFFFFFFFF));
      expect(OneUiColors.black, const Color(0xFF000000));
      expect(OneUiColors.primary, const Color(0xFF387AFF));
      expect(OneUiColors.error, const Color(0xFFD93E36));
      expect(OneUiColors.darkError, const Color(0xFFF56962));
      expect(OneUiColors.cameraAccent, const Color(0xFFFFCB0C));
      expect(OneUiColors.galaxyAiStart, const Color(0xFF66A1F3));
      expect(OneUiColors.galaxyAiEnd, const Color(0xFF22C9A6));
      expect(OneUiColors.darkBackground, const Color(0xFF010102));
      expect(OneUiColors.darkPureBlack, const Color(0xFF000000));
      expect(OneUiColors.darkContainerBackground, const Color(0xFF17171A));
      expect(OneUiColors.darkForeground, const Color(0xFF252528));
      expect(OneUiColors.darkComponent, const Color(0xFF3A3A3D));
      expect(OneUiColors.darkSecondary, const Color(0xFFA3A3A7));
      expect(OneUiColors.darkSettingsValue, const Color(0xFF598FFF));
      expect(OneUiColors.darkNav, const Color(0xFFCCCCCE));
      expect(OneUiColors.darkBlurTint, const Color(0x9917171A));
      expect(OneUiColors.darkDivider, const Color(0xFF3A3A3D));
      expect(OneUiColors.darkPressedOverlay, const Color(0x33FFFFFF));
      expect(OneUiColors.darkHoverOverlay, const Color(0x1EFFFFFF));
      expect(OneUiColors.darkScrim, const Color(0x8A000000));
      expect(OneUiColors.lightBackground, const Color(0xFFF3F3F5));
      expect(OneUiColors.lightContainerBackground, const Color(0xFFFCFCFF));
      expect(OneUiColors.lightPureWhite, const Color(0xFFFFFFFF));
      expect(OneUiColors.lightForeground, const Color(0xFFFCFCFF));
      expect(OneUiColors.lightComponent, const Color(0xFFE4E4E7));
      expect(OneUiColors.lightComponentMuted, const Color(0xFFE9E9EC));
      expect(OneUiColors.lightSecondary, const Color(0xFF848487));
      expect(OneUiColors.lightSecondaryMuted, const Color(0xFF99999D));
      expect(OneUiColors.lightNav, const Color(0xFF4D4D52));
      expect(OneUiColors.lightBlurTint, const Color(0x80FCFCFF));
      expect(OneUiColors.lightDivider, const Color(0xFFE4E4E7));
      expect(OneUiColors.lightPressedOverlay, const Color(0x1A000000));
      expect(OneUiColors.lightHoverOverlay, const Color(0x0F000000));
      expect(OneUiColors.lightScrim, const Color(0x66000000));
      expect(OneUiColors.galaxyAiGradient.begin, Alignment.centerLeft);
      expect(OneUiColors.galaxyAiGradient.end, Alignment.centerRight);
      expect(OneUiColors.galaxyAiGradient.colors, [
        OneUiColors.galaxyAiStart,
        OneUiColors.galaxyAiEnd,
      ]);
    });

    test('semantic light and dark palettes and overrides', () {
      final light = OneUiColorScheme.light();
      final dark = OneUiColorScheme.dark();
      expect(light.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);
      expect(_roles(light), [
        OneUiColors.primary,
        OneUiColors.white,
        OneUiColors.lightSecondary,
        OneUiColors.lightSecondaryMuted,
        OneUiColors.lightBackground,
        OneUiColors.lightContainerBackground,
        OneUiColors.lightForeground,
        OneUiColors.lightComponent,
        OneUiColors.lightSettingsTitle,
        OneUiColors.lightSecondary,
        OneUiColors.lightDivider,
        OneUiColors.lightDivider,
        OneUiColors.lightNav,
        OneUiColors.lightSettingsTitle,
        OneUiColors.lightBlurTint,
        OneUiColors.lightScrim,
        OneUiColors.lightPressedOverlay,
        OneUiColors.lightHoverOverlay,
        OneUiColors.error,
        OneUiColors.white,
        OneUiColors.cameraAccent,
      ]);
      expect(_roles(dark), [
        OneUiColors.primary,
        OneUiColors.white,
        OneUiColors.darkSecondary,
        OneUiColors.darkSecondary,
        OneUiColors.darkBackground,
        OneUiColors.darkContainerBackground,
        OneUiColors.darkForeground,
        OneUiColors.darkComponent,
        OneUiColors.darkSettingsTitle,
        OneUiColors.darkSecondary,
        OneUiColors.darkDivider,
        OneUiColors.darkDivider,
        OneUiColors.darkNav,
        OneUiColors.darkSettingsTitle,
        OneUiColors.darkBlurTint,
        OneUiColors.darkScrim,
        OneUiColors.darkPressedOverlay,
        OneUiColors.darkHoverOverlay,
        OneUiColors.darkError,
        OneUiColors.white,
        OneUiColors.cameraAccent,
      ]);
      expect(light.galaxyAiGradient, OneUiColors.galaxyAiGradient);
      expect(dark.galaxyAiGradient, OneUiColors.galaxyAiGradient);
      const accent = Color(0xFF006633);
      final white = OneUiColorScheme.light(
        primary: accent,
        pureWhiteSurface: true,
      );
      expect(white.primary, accent);
      expect(white.containerBackground, OneUiColors.white);
      expect(white.foreground, OneUiColors.white);
      expect(white.background, OneUiColors.lightBackground);
      final black = OneUiColorScheme.dark(
        primary: accent,
        pureBlackBackground: true,
      );
      expect(black.primary, accent);
      expect(black.background, OneUiColors.black);
      expect(black.containerBackground, dark.containerBackground);
    });

    test('full copyWith, equality, hashCode and interpolation', () {
      final a = OneUiColorScheme.light();
      final b = a.copyWith(
        brightness: Brightness.dark,
        primary: const Color(0xFF000001),
        onPrimary: const Color(0xFF000002),
        secondary: const Color(0xFF000003),
        secondaryMuted: const Color(0xFF000004),
        background: const Color(0xFF000005),
        containerBackground: const Color(0xFF000006),
        foreground: const Color(0xFF000007),
        component: const Color(0xFF000008),
        onSurface: const Color(0xFF000009),
        onSurfaceVariant: const Color(0xFF00000a),
        divider: const Color(0xFF00000b),
        border: const Color(0xFF00000c),
        nav: const Color(0xFF00000d),
        navSelected: const Color(0xFF00000e),
        blurTint: const Color(0xFF00000f),
        scrim: const Color(0xFF000010),
        pressedOverlay: const Color(0xFF000011),
        hoverOverlay: const Color(0xFF000012),
        error: const Color(0xFF000013),
        onError: const Color(0xFF000014),
        cameraAccent: const Color(0xFF000015),
        galaxyAiGradient: const LinearGradient(
          colors: [Color(0xFF000000), Color(0xFFFFFFFF)],
        ),
      );
      expect(_roles(b), [
        const Color(0xFF000001),
        const Color(0xFF000002),
        const Color(0xFF000003),
        const Color(0xFF000004),
        const Color(0xFF000005),
        const Color(0xFF000006),
        const Color(0xFF000007),
        const Color(0xFF000008),
        const Color(0xFF000009),
        const Color(0xFF00000a),
        const Color(0xFF00000b),
        const Color(0xFF00000c),
        const Color(0xFF00000d),
        const Color(0xFF00000e),
        const Color(0xFF00000f),
        const Color(0xFF000010),
        const Color(0xFF000011),
        const Color(0xFF000012),
        const Color(0xFF000013),
        const Color(0xFF000014),
        const Color(0xFF000015),
      ]);
      expect(b.brightness, Brightness.dark);
      expect(b, b.copyWith());
      expect(b.hashCode, b.copyWith().hashCode);
      expect(a, isNot(b));
      expect(OneUiColorScheme.lerp(a, b, 0), same(a));
      expect(OneUiColorScheme.lerp(a, b, 1), same(b));
      final mid = OneUiColorScheme.lerp(a, b, 0.5);
      for (var i = 0; i < _roles(a).length; i++) {
        expect(_roles(mid)[i], Color.lerp(_roles(a)[i], _roles(b)[i], 0.5));
      }
      expect(mid.brightness, Brightness.dark);
      expect(
        mid.galaxyAiGradient,
        LinearGradient.lerp(a.galaxyAiGradient, b.galaxyAiGradient, 0.5),
      );
      expect(OneUiColorScheme.lerp(a, b, 0.49).brightness, Brightness.light);
    });
  });

  group('Typography and theme data', () {
    test('all typography scales and fallback font families', () {
      final base = [
        OneUiTypography.title,
        OneUiTypography.heading,
        OneUiTypography.subtitle,
        OneUiTypography.subheading,
        OneUiTypography.subheadingEmphasised,
        OneUiTypography.body,
        OneUiTypography.bodyEmphasised,
        OneUiTypography.labelLarge,
        OneUiTypography.labelMedium,
        OneUiTypography.labelSmall,
        OneUiTypography.caption,
      ];
      const sizes = [
        34.0,
        24.0,
        20.0,
        17.0,
        17.0,
        14.0,
        14.0,
        15.0,
        13.0,
        11.0,
        12.0,
      ];
      const weights = [
        FontWeight.w700,
        FontWeight.w600,
        FontWeight.w700,
        FontWeight.w400,
        FontWeight.w600,
        FontWeight.w400,
        FontWeight.w600,
        FontWeight.w600,
        FontWeight.w600,
        FontWeight.w500,
        FontWeight.w400,
      ];
      const heights = [1.15, 1.2, 1.25, 1.3, 1.3, 1.4, 1.4, 1.2, 1.2, 1.2, 1.3];
      for (var i = 0; i < base.length; i++) {
        expect(base[i].fontSize, sizes[i]);
        expect(base[i].fontWeight, weights[i]);
        expect(base[i].height, heights[i]);
        expect(base[i].letterSpacing, 0);
        expect(base[i].fontFamily, 'One UI Sans APP VF');
        expect(base[i].fontFamilyFallback, [
          'One UI Sans KR VF',
          'OneUISans',
          'sec',
          'Roboto',
          'sans-serif',
        ]);
      }
      final colors = OneUiColorScheme.dark();
      final resolved = OneUiTextTheme.fromColorScheme(
        colors,
        fontFamily: 'Custom',
      );
      for (var i = 0; i < base.length; i++) {
        final style = _styles(resolved)[i];
        expect(style.fontSize, base[i].fontSize);
        expect(style.fontWeight, base[i].fontWeight);
        expect(style.fontFamily, 'Custom');
        expect(
          style.color,
          i == base.length - 1 ? colors.onSurfaceVariant : colors.onSurface,
        );
      }
    });

    test('text theme copyWith, interpolation and value equality', () {
      final a = OneUiTextTheme.fromColorScheme(OneUiColorScheme.light());
      final b = OneUiTextTheme.fromColorScheme(OneUiColorScheme.dark())
          .copyWith(
            title: const TextStyle(fontSize: 40, color: Color(0xFFFFFFFF)),
            heading: const TextStyle(fontSize: 41, color: Color(0xFFFFFFFF)),
            subtitle: const TextStyle(fontSize: 42, color: Color(0xFFFFFFFF)),
            subheading: const TextStyle(fontSize: 43, color: Color(0xFFFFFFFF)),
            subheadingEmphasised: const TextStyle(
              fontSize: 44,
              color: Color(0xFFFFFFFF),
            ),
            body: const TextStyle(fontSize: 45, color: Color(0xFFFFFFFF)),
            bodyEmphasised: const TextStyle(
              fontSize: 46,
              color: Color(0xFFFFFFFF),
            ),
            labelLarge: const TextStyle(fontSize: 47, color: Color(0xFFFFFFFF)),
            labelMedium: const TextStyle(
              fontSize: 48,
              color: Color(0xFFFFFFFF),
            ),
            labelSmall: const TextStyle(fontSize: 49, color: Color(0xFFFFFFFF)),
            caption: const TextStyle(fontSize: 50, color: Color(0xFFFFFFFF)),
          );
      final mid = OneUiTextTheme.lerp(a, b, 0.5);
      for (var i = 0; i < _styles(a).length; i++) {
        expect(_styles(b)[i].fontSize, 40 + i);
        expect(
          _styles(mid)[i],
          TextStyle.lerp(_styles(a)[i], _styles(b)[i], 0.5),
        );
      }
      expect(a, a.copyWith());
      expect(a.hashCode, a.copyWith().hashCode);
      expect(a, isNot(b));
      expect(OneUiTextTheme.lerp(a, b, 0), same(a));
      expect(OneUiTextTheme.lerp(a, b, 1), same(b));
    });

    test('theme factories, custom text preservation and interpolation', () {
      final a = OneUiThemeData.light(
        fontFamily: 'Custom',
        primaryColor: const Color(0xFF003366),
        pureWhiteSurface: true,
      );
      final b = OneUiThemeData.dark(
        blurEnabled: false,
        pureBlackBackground: true,
      );
      expect(a.isDark, false);
      expect(b.isDark, true);
      expect(a.brightness, Brightness.light);
      expect(a.colorScheme.primary, const Color(0xFF003366));
      expect(a.textTheme.title.fontFamily, 'Custom');
      expect(a.fontFamily, 'Custom');
      expect(a.colorScheme.containerBackground, OneUiColors.white);
      expect(b.colorScheme.background, OneUiColors.black);
      expect(b.blurEnabled, false);
      final changed = a.copyWith(
        colorScheme: b.colorScheme,
        blurEnabled: false,
      );
      expect(changed.textTheme, same(a.textTheme));
      expect(changed.colorScheme, b.colorScheme);
      expect(changed.blurEnabled, false);
      expect(a, a.copyWith());
      expect(a.hashCode, a.copyWith().hashCode);
      final mid = OneUiThemeData.lerp(a, b, 0.5);
      expect(
        mid.colorScheme,
        OneUiColorScheme.lerp(a.colorScheme, b.colorScheme, 0.5),
      );
      expect(mid.textTheme, OneUiTextTheme.lerp(a.textTheme, b.textTheme, 0.5));
      expect(mid.isDark, true);
      expect(mid.blurEnabled, false);
      expect(mid.fontFamily, b.fontFamily);
    });
  });

  group('Theme inheritance and animation', () {
    testWidgets('explicit theme overrides platform and notifies dependents', (
      tester,
    ) async {
      late OneUiThemeData observed;
      late OneUiThemeData? inherited;
      final child = Builder(
        builder: (context) {
          observed = OneUiTheme.of(context);
          inherited = OneUiTheme.maybeOf(context);
          return const SizedBox();
        },
      );
      final light = OneUiThemeData.light();
      final dark = OneUiThemeData.dark();
      await tester.pumpWidget(
        _host(
          child,
          theme: light,
          media: const MediaQueryData(platformBrightness: Brightness.dark),
        ),
      );
      expect(observed, same(light));
      expect(inherited, same(light));
      await tester.pumpWidget(_host(child, theme: dark));
      expect(observed, same(dark));
      expect(inherited, same(dark));
    });

    testWidgets('fallback follows MediaQuery or defaults to light', (
      tester,
    ) async {
      late OneUiThemeData observed;
      final child = Builder(
        builder: (context) {
          expect(OneUiTheme.maybeOf(context), isNull);
          observed = OneUiTheme.of(context);
          return const SizedBox();
        },
      );
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          _host(child, media: MediaQueryData(platformBrightness: brightness)),
        );
        expect(observed.brightness, brightness);
      }
      // The default test View supplies the host's brightness on the web.
      // Resolve the no-MediaQuery fallback above that View instead.
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            expect(MediaQuery.maybeOf(context), isNull);
            observed = OneUiTheme.of(context);
            return View(view: tester.view, child: const SizedBox());
          },
        ),
        wrapWithView: false,
      );
      expect(observed.brightness, Brightness.light);
    });

    testWidgets('animated theme interpolates and completes', (tester) async {
      final a = OneUiThemeData.light();
      final b = OneUiThemeData.dark();
      late OneUiThemeData observed;
      var ends = 0;
      final child = Builder(
        builder: (context) {
          observed = OneUiTheme.of(context);
          return const SizedBox();
        },
      );
      Widget host(OneUiThemeData data) => _host(
        AnimatedOneUiTheme(
          data: data,
          duration: const Duration(milliseconds: 200),
          curve: Curves.linear,
          onEnd: () => ends++,
          child: child,
        ),
      );
      await tester.pumpWidget(host(a));
      expect(observed, a);
      await tester.pumpWidget(host(b));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        observed.colorScheme.background,
        Color.lerp(a.colorScheme.background, b.colorScheme.background, 0.5),
      );
      expect(ends, 0);
      await tester.pumpAndSettle();
      expect(observed, b);
      expect(ends, 1);
    });

    testWidgets(
      'reduced motion completes theme change immediately and interrupts in-flight transition',
      (tester) async {
        final a = OneUiThemeData.light();
        final b = OneUiThemeData.dark();
        late OneUiThemeData observed;
        final child = Builder(
          builder: (context) {
            observed = OneUiTheme.of(context);
            return const SizedBox();
          },
        );
        Widget host(OneUiThemeData data, bool reduce) => _host(
          AnimatedOneUiTheme(
            data: data,
            duration: const Duration(milliseconds: 500),
            child: child,
          ),
          media: MediaQueryData(disableAnimations: reduce),
        );
        await tester.pumpWidget(host(a, true));
        await tester.pumpWidget(host(b, true));
        expect(observed, b);
        expect(tester.hasRunningAnimations, false);
        await tester.pumpWidget(host(a, false));
        await tester.pump(const Duration(milliseconds: 100));
        expect(observed, isNot(a));
        await tester.pumpWidget(host(a, true));
        expect(observed, a);
        expect(tester.hasRunningAnimations, false);
      },
    );
  });

  group('Squircle', () {
    const rect = Rect.fromLTWH(0, 0, 100, 60);
    test('dialog and popup radii follow SESL window backgrounds', () {
      expect(OneUiRadius.dialog, 26);
      expect(OneUiRadius.dialogBorder, BorderRadius.circular(26));
      expect(OneUiRadius.popup, 26);
      expect(OneUiRadius.popupBorder, BorderRadius.circular(26));
      expect(OneUiRadius.card, 26);
    });

    test('full-radius pills use stadium paths in both orientations', () {
      const pill = OneUiSquircleBorder(
        borderRadius: OneUiRadius.pillBorder,
        side: BorderSide(width: 2),
      );
      for (final bounds in [
        rect,
        const Rect.fromLTWH(0, 0, 60, 100),
        const Rect.fromLTWH(0, 0, 60, 60),
      ]) {
        final rrect = OneUiRadius.pillBorder.toRRect(bounds).scaleRadii();
        final expected = Path()..addRRect(rrect);
        final expectedInner = Path()..addRRect(rrect.deflate(2));
        final actual = pill.getOuterPath(bounds);
        expect(actual.getBounds(), bounds);
        expect(actual.contains(const Offset(4, 4)), false);
        expect(actual.contains(bounds.center), true);
        expect(
          actual.computeMetrics().single.length,
          closeTo(expected.computeMetrics().single.length, 1e-6),
        );
        expect(
          pill.getInnerPath(bounds).computeMetrics().single.length,
          closeTo(expectedInner.computeMetrics().single.length, 1e-6),
        );
      }

      // The half-pixel tolerance absorbs fractional layout sizes, while
      // a smaller corner still uses the continuous squircle geometry.
      final nearPill = OneUiSquircleBorder(
        borderRadius: BorderRadius.circular(29.6),
      );
      expect(nearPill.getOuterPath(rect).contains(const Offset(6, 6)), false);
      final normal = OneUiSquircleBorder(
        borderRadius: BorderRadius.circular(29.4),
      );
      expect(normal.getOuterPath(rect).contains(const Offset(6, 6)), true);
      const asymmetric = OneUiSquircleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      );
      expect(asymmetric.getOuterPath(rect).contains(const Offset(6, 6)), true);
    });

    test(
      'smoothing, symmetric and asymmetric corners, inner and outer bounds',
      () {
        const rounded = OneUiSquircleBorder(
          borderRadius: OneUiRadius.cardBorder,
          smoothing: 0,
        );
        const smooth = OneUiSquircleBorder(
          borderRadius: OneUiRadius.cardBorder,
          smoothing: 1,
        );
        expect(rounded.getOuterPath(rect).contains(const Offset(4, 4)), false);
        expect(smooth.getOuterPath(rect).contains(const Offset(4, 4)), true);
        const top = OneUiSquircleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(26),
            topRight: Radius.circular(14),
          ),
          side: BorderSide(width: 2),
        );
        final outer = top.getOuterPath(rect);
        expect(outer.getBounds(), rect);
        expect(outer.contains(const Offset(1, 1)), false);
        expect(outer.contains(const Offset(1, 59)), true);
        expect(outer.contains(const Offset(99, 59)), true);
        expect(outer.contains(const Offset(99, 1)), false);
        expect(top.getInnerPath(rect).getBounds(), rect.deflate(2));
        expect(top.getInnerPath(rect).contains(const Offset(1, 30)), false);
        expect(top.dimensions, const EdgeInsets.all(2));
        expect(smooth.getOuterPath(Rect.zero).getBounds(), Rect.zero);
      },
    );

    test('directional, oversized and zero radius paths stay bounded', () {
      const directional = OneUiSquircleBorder(
        borderRadius: BorderRadiusDirectional.only(
          topStart: Radius.circular(20),
        ),
      );
      final rtl = directional.getOuterPath(
        rect,
        textDirection: TextDirection.rtl,
      );
      expect(rtl.contains(const Offset(1, 1)), true);
      expect(rtl.contains(const Offset(99, 1)), false);
      const oversized = OneUiSquircleBorder(
        borderRadius: BorderRadius.all(Radius.circular(999)),
      );
      expect(oversized.getOuterPath(rect).getBounds(), rect);
      expect(oversized.getOuterPath(rect).contains(rect.center), true);
      const square = OneUiSquircleBorder(borderRadius: BorderRadius.zero);
      expect(square.getOuterPath(rect).contains(const Offset(1, 1)), true);
    });

    test('scale, copyWith and shape interpolation', () {
      const a = OneUiSquircleBorder(
        borderRadius: OneUiRadius.smBorder,
        smoothing: 0.2,
        side: BorderSide(width: 2),
      );
      const b = OneUiSquircleBorder(
        borderRadius: OneUiRadius.sheetBorder,
        smoothing: 0.8,
        side: BorderSide(width: 6),
      );
      final mid = ShapeBorder.lerp(a, b, 0.5)! as OneUiSquircleBorder;
      expect(mid.borderRadius, const BorderRadius.all(Radius.circular(23)));
      expect(mid.smoothing, closeTo(0.5, 1e-9));
      expect(mid.side.width, 4);
      final scaled = a.scale(2);
      expect(scaled.borderRadius, const BorderRadius.all(Radius.circular(28)));
      expect(scaled.side.width, 4);
      expect(scaled.smoothing, a.smoothing);
      expect(a.copyWith(), a);
      expect(a.copyWith().hashCode, a.hashCode);
      expect(a.copyWith(smoothing: 0.3), isNot(a));
    });

    test('paints only the outline and handles square corners', () async {
      const shape = OneUiSquircleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        side: BorderSide(color: Color(0xFFFF0000), width: 4),
      );
      final recorder = ui.PictureRecorder();
      shape.paint(Canvas(recorder), rect);
      final picture = recorder.endRecording();
      addTearDown(picture.dispose);
      final image = picture.toImageSync(100, 60);
      addTearDown(image.dispose);
      final pixels = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      int alpha(int x, int y) => pixels.getUint8((y * 100 + x) * 4 + 3);
      expect(alpha(50, 1), 255);
      expect(alpha(50, 30), 0);
      expect(alpha(1, 1), 0);
      expect(alpha(1, 58), greaterThan(0));
    });

    testWidgets('clip widget installs its shape and direction', (tester) async {
      const radius = BorderRadiusDirectional.only(
        topStart: Radius.circular(20),
      );
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: const Center(
            child: OneUiClipSquircle(
              borderRadius: radius,
              child: SizedBox(width: 100, height: 60),
            ),
          ),
        ),
      );
      final clip = tester.widget<ClipPath>(find.byType(ClipPath));
      final clipper = clip.clipper! as ShapeBorderClipper;
      expect(clipper.shape, const OneUiSquircleBorder(borderRadius: radius));
      expect(clipper.getClip(rect.size).contains(const Offset(99, 1)), false);
      expect(clipper.getClip(rect.size).contains(const Offset(1, 1)), true);
    });
  });

  group('Blur surface', () {
    testWidgets('outer shadows never darken the blurred glass interior', (
      tester,
    ) async {
      const captureKey = ValueKey('shadow-capture');
      const shadows = [
        BoxShadow(
          color: Color(0xFF000000),
          offset: Offset(0, 6),
          spreadRadius: 4,
          blurRadius: 10,
        ),
        BoxShadow(color: Color(0xFF000000), offset: Offset(-10, 0)),
      ];
      Widget host(List<BoxShadow>? shadows) => _host(
        RepaintBoundary(
          key: captureKey,
          child: SizedBox(
            width: 160,
            height: 120,
            child: ColoredBox(
              color: const Color(0xFFFFFFFF),
              child: Center(
                child: OneUiBlurSurface(
                  width: 80,
                  height: 40,
                  borderRadius: OneUiRadius.pillBorder,
                  color: const Color(0x80FFFFFF),
                  sigma: 12,
                  enableBlur: true,
                  shadows: shadows,
                  child: const SizedBox(),
                ),
              ),
            ),
          ),
        ),
      );

      Future<List<int>> sample(List<BoxShadow>? shadows) async {
        await tester.pumpWidget(host(shadows));
        expect(
          tester.getSize(find.byType(OneUiBlurSurface)),
          const Size(80, 40),
        );
        expect(find.byType(BackdropFilter), findsOneWidget);
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(captureKey),
        );
        return (await tester.runAsync(() async {
          final image = boundary.toImageSync();
          try {
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            int red(int x, int y) => bytes.getUint8((y * image.width + x) * 4);
            return [
              red(80, 60), // Center.
              red(80, 42), // Just inside the top edge.
              red(80, 77), // Just inside the bottom edge.
              red(42, 60), // Just inside the left capsule end.
              red(48, 48), // Inside a curved corner.
              red(80, 86), // Outside the bottom, blurred spread and offset.
              red(33, 60), // Outside the left, second shadow.
              red(43, 47), // Inside the bounds, but outside the capsule.
            ];
          } finally {
            image.dispose();
          }
        }))!;
      }

      final baseline = await sample(null);
      expect(baseline, everyElement(255));
      final shadowed = await sample(shadows);
      expect(shadowed.take(5), orderedEquals(baseline.take(5)));
      expect(shadowed.skip(5), everyElement(lessThan(255)));
      expect(await sample(const []), baseline);
      expect(await sample(null), baseline);
    });

    for (final dark in [false, true]) {
      testWidgets('blur and opaque fallback for dark=$dark', (tester) async {
        final theme = dark ? OneUiThemeData.dark() : OneUiThemeData.light();
        const surface = OneUiBlurSurface(
          width: 120,
          height: 60,
          child: SizedBox(),
        );
        await tester.pumpWidget(_host(surface, theme: theme));
        expect(find.byType(BackdropFilter), findsOneWidget);
        expect(
          tester.widget<BackdropFilter>(find.byType(BackdropFilter)).filter,
          ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        );
        final enabled = _surface(tester).decoration! as ShapeDecoration;
        expect(enabled.color, theme.colorScheme.blurTint);
        expect(
          tester.getSize(find.byType(OneUiBlurSurface)),
          const Size(120, 60),
        );
        await tester.pumpWidget(
          _host(surface, theme: theme.copyWith(blurEnabled: false)),
        );
        expect(find.byType(BackdropFilter), findsNothing);
        final disabled = _surface(tester).decoration! as ShapeDecoration;
        expect(disabled.color, theme.colorScheme.containerBackground);
        expect(disabled.color!.a, 1);
        final border =
            (_surface(tester).foregroundDecoration! as ShapeDecoration).shape
                as OutlinedBorder;
        expect(border.side.color, theme.colorScheme.border);
        expect(border.side.width, 0.5);
      });
    }

    testWidgets(
      'changing blur and shadows preserves the content scroll position',
      (tester) async {
        Widget panel({required bool blur, Color? color}) => _host(
          OneUiBlurSurface(
            enableBlur: blur,
            color: color,
            shadows: blur ? const [BoxShadow(blurRadius: 8)] : null,
            width: 180,
            height: 120,
            child: ListView(
              primary: false,
              children: const [SizedBox(height: 1000)],
            ),
          ),
        );
        await tester.pumpWidget(panel(blur: true));
        final list = find.byType(Scrollable);
        final scroll = tester.state<ScrollableState>(list);
        scroll.position.jumpTo(63);
        await tester.pumpWidget(panel(blur: false));
        expect(tester.state<ScrollableState>(list), same(scroll));
        expect(scroll.position.pixels, 63);
        await tester.pumpWidget(panel(blur: true, color: OneUiColors.white));
        expect(tester.state<ScrollableState>(list), same(scroll));
        expect(find.byType(BackdropFilter), findsNothing);
        await tester.pumpWidget(panel(blur: true));
        expect(scroll.position.pixels, 63);
        expect(find.byType(BackdropFilter), findsOneWidget);
      },
    );

    testWidgets('explicit blur override, tint, outline, shape and padding', (
      tester,
    ) async {
      final theme = OneUiThemeData.dark(blurEnabled: false);
      const shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.only(topLeft: Radius.circular(12)),
      );
      const outline = BorderSide(color: Color(0xFF112233), width: 1);
      const tint = Color(0x80224466);
      await tester.pumpWidget(
        _host(
          const OneUiBlurSurface(
            shape: shape,
            borderSide: outline,
            color: tint,
            enableBlur: true,
            sigma: 12,
            padding: EdgeInsets.all(10),
            child: SizedBox(width: 40, height: 20),
          ),
          theme: theme,
        ),
      );
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect((_surface(tester).decoration! as ShapeDecoration).color, tint);
      expect(
        (_surface(tester).foregroundDecoration! as ShapeDecoration).shape,
        shape.copyWith(side: outline),
      );
      expect(tester.getSize(find.byType(OneUiBlurSurface)), const Size(60, 40));
      await tester.pumpWidget(
        _host(
          const OneUiBlurSurface(
            color: tint,
            enableBlur: false,
            child: SizedBox(width: 40, height: 20),
          ),
          theme: theme.copyWith(blurEnabled: true),
        ),
      );
      expect(find.byType(BackdropFilter), findsNothing);
      expect(
        (_surface(tester).decoration! as ShapeDecoration).color,
        Color.alphaBlend(tint, theme.colorScheme.containerBackground),
      );
    });
  });

  testWidgets('breakpoint boundaries and reduced motion', (tester) async {
    for (final (width, sizeClass) in [
      (0.0, OneUiWindowSizeClass.compact),
      (599.9, OneUiWindowSizeClass.compact),
      (600.0, OneUiWindowSizeClass.medium),
      (839.9, OneUiWindowSizeClass.medium),
      (840.0, OneUiWindowSizeClass.expanded),
      (1400.0, OneUiWindowSizeClass.expanded),
    ]) {
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (context) {
              expect(OneUiBreakpoints.of(context), sizeClass);
              expect(
                OneUiBreakpoints.isCompact(context),
                sizeClass == OneUiWindowSizeClass.compact,
              );
              expect(
                OneUiBreakpoints.isMedium(context),
                sizeClass == OneUiWindowSizeClass.medium,
              );
              expect(
                OneUiBreakpoints.isExpanded(context),
                sizeClass == OneUiWindowSizeClass.expanded,
              );
              expect(
                OneUiMotion.resolveDuration(context, OneUiMotion.slow),
                Duration.zero,
              );
              return const SizedBox();
            },
          ),
          media: MediaQueryData(
            size: Size(width, 600),
            disableAnimations: true,
          ),
        ),
      );
    }
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          expect(OneUiMotion.reduceMotionOf(context), false);
          expect(
            OneUiMotion.resolveDuration(context, OneUiMotion.normal),
            const Duration(milliseconds: 250),
          );
          expect(OneUiMotion.sineOut33, const Cubic(0.17, 0.17, 0.67, 1.0));
          expect(OneUiMotion.sineInOut70, const Cubic(0.33, 0, 0.3, 1));
          expect(OneUiMotion.sineOut80, const Cubic(0.17, 0.17, 0.2, 1.0));
          expect(OneUiMotion.sineInOut33, const Cubic(0.33, 0.0, 0.67, 1.0));
          return const SizedBox();
        },
      ),
    );
  });

  group('Tappable', () {
    testWidgets('tap, press scale, overlay, cancel and long press', (
      tester,
    ) async {
      var taps = 0, longs = 0;
      final theme = OneUiThemeData.light();
      await tester.pumpWidget(
        _host(
          OneUiTappable(
            onTap: () => taps++,
            onLongPress: () => longs++,
            child: const SizedBox(width: 100, height: 50),
          ),
          theme: theme,
        ),
      );
      final target = find.byType(OneUiTappable);
      final gesture = await tester.startGesture(tester.getCenter(target));
      await tester.pump(const Duration(milliseconds: 110));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ScaleTransition>(find.byType(ScaleTransition))
            .scale
            .value,
        0.96,
      );
      expect(
        (_feedback(tester).decoration! as ShapeDecoration).color,
        theme.colorScheme.pressedOverlay,
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(longs, 0);
      expect(
        tester
            .widget<ScaleTransition>(find.byType(ScaleTransition))
            .scale
            .value,
        1,
      );
      final cancelled = await tester.startGesture(tester.getCenter(target));
      await tester.pump(const Duration(milliseconds: 110));
      await cancelled.cancel();
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(
        tester
            .widget<ScaleTransition>(find.byType(ScaleTransition))
            .scale
            .value,
        1,
      );
      await tester.longPress(target);
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(longs, 1);
      expect(
        tester
            .widget<ScaleTransition>(find.byType(ScaleTransition))
            .scale
            .value,
        1,
      );
    });

    testWidgets('disabled and reduced motion behavior, including semantics', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      var taps = 0, longs = 0;
      Widget host(bool enabled) => _host(
        OneUiTappable(
          enabled: enabled,
          semanticsLabel: 'Control',
          semanticsSelected: true,
          semanticsChecked: false,
          onTap: () => taps++,
          onLongPress: () => longs++,
          child: const SizedBox(width: 100, height: 50),
        ),
        media: const MediaQueryData(disableAnimations: true),
      );
      await tester.pumpWidget(host(true));
      expect(
        tester.getSemantics(find.bySemanticsLabel('Control')),
        isSemantics(
          label: 'Control',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isSelected: true,
          hasCheckedState: true,
          isChecked: false,
          hasTapAction: true,
          hasLongPressAction: true,
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(OneUiTappable)),
      );
      await tester.pump(const Duration(milliseconds: 110));
      expect(
        tester
            .widget<ScaleTransition>(find.byType(ScaleTransition))
            .scale
            .value,
        1,
      );
      expect(
        tester
            .widget<ScaleTransition>(find.byType(ScaleTransition))
            .scale
            .isAnimating,
        isFalse,
      );
      expect(
        (_feedback(tester).decoration! as ShapeDecoration).color,
        OneUiColors.lightPressedOverlay,
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(taps, 1);
      await tester.pumpWidget(host(false));
      expect(
        tester.getSemantics(find.bySemanticsLabel('Control')),
        isSemantics(
          isEnabled: false,
          hasTapAction: false,
          hasLongPressAction: false,
        ),
      );
      await tester.tap(find.byType(OneUiTappable));
      await tester.longPress(find.byType(OneUiTappable));
      expect(taps, 1);
      expect(longs, 0);
      semantics.dispose();
    });

    testWidgets(
      'mouse hover, click cursor, focus ring and Enter/Space activation',
      (tester) async {
        final old = FocusManager.instance.highlightStrategy;
        FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.alwaysTraditional;
        addTearDown(() => FocusManager.instance.highlightStrategy = old);
        var taps = 0;
        final theme = OneUiThemeData.dark();
        await tester.pumpWidget(
          _host(
            OneUiTappable(
              onTap: () => taps++,
              borderRadius: OneUiRadius.mdBorder,
              child: const SizedBox(width: 100, height: 50),
            ),
            theme: theme,
          ),
        );
        final mouse = await tester.createGesture(
          kind: ui.PointerDeviceKind.mouse,
          pointer: 1,
        );
        await mouse.addPointer(location: Offset.zero);
        await mouse.moveTo(tester.getCenter(find.byType(OneUiTappable)));
        await tester.pumpAndSettle();
        expect(
          (_feedback(tester).decoration! as ShapeDecoration).color,
          theme.colorScheme.hoverOverlay,
        );
        expect(
          RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
          SystemMouseCursors.click,
        );
        final focus = Focus.of(tester.element(find.byType(GestureDetector)));
        focus.requestFocus();
        await tester.pumpAndSettle();
        final ring =
            (_feedback(tester).foregroundDecoration! as ShapeDecoration).shape
                as OneUiSquircleBorder;
        expect(ring.borderRadius, OneUiRadius.mdBorder);
        expect(ring.side.color, theme.colorScheme.primary);
        expect(ring.side.width, 2);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        expect(taps, 2);
        await mouse.moveTo(Offset.zero);
        await tester.pumpAndSettle();
        // Hover ends while keyboard focus remains: floor(0x33 * .8).
        expect(
          (_feedback(tester).decoration! as ShapeDecoration).color,
          const Color(0x28FFFFFF),
        );
        focus.unfocus();
        await tester.pumpAndSettle();
        expect(
          (_feedback(tester).decoration! as ShapeDecoration).color,
          isNull,
        );
        await mouse.removePointer();
      },
    );

    testWidgets('long-press-only and callback-free controls', (tester) async {
      var longs = 0;
      await tester.pumpWidget(
        _host(
          OneUiTappable(
            onLongPress: () => longs++,
            child: const SizedBox(width: 100, height: 50),
          ),
        ),
      );
      await tester.longPress(find.byType(OneUiTappable));
      await tester.pumpAndSettle();
      expect(longs, 1);
      await tester.pumpWidget(
        _host(const OneUiTappable(child: SizedBox(width: 100, height: 50))),
      );
      expect(
        tester
            .widget<FocusableActionDetector>(
              find.byType(FocusableActionDetector),
            )
            .enabled,
        false,
      );
    });
  });
}
