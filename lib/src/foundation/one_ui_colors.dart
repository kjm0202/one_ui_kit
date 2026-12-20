import 'package:flutter/widgets.dart';

/// One UI 9 SESL system colors and app-specific design colors.
abstract final class OneUiColors {
  /// Opaque white for high-contrast content on accent fills.
  static const Color white = Color(0xFFFFFFFF);

  /// Opaque black, including the optional pure-black page background.
  static const Color black = Color(0xFF000000);

  /// Default accent for interactive controls and selected destinations.
  static const Color primary = Color(0xFF387AFF);

  /// Error accent on light surfaces.
  static const Color error = Color(0xFFD93E36);

  /// Error accent on dark surfaces (basic_token_sys_red_bright_dark).
  static const Color darkError = Color(0xFFF56962);

  /// Yellow accent for camera controls.
  static const Color cameraAccent = Color(0xFFFFCB0C);

  /// Blue end of the Galaxy AI gradient.
  static const Color galaxyAiStart = Color(0xFF66A1F3);

  /// Green end of the Galaxy AI gradient.
  static const Color galaxyAiEnd = Color(0xFF22C9A6);

  /// Default page background in the dark theme.
  static const Color darkBackground = Color(0xFF010102);

  /// Optional pure-black page background in the dark theme.
  static const Color darkPureBlack = Color(0xFF000000);

  /// Grouped cards and list containers in the dark theme.
  static const Color darkContainerBackground = Color(0xFF17171A);

  /// Raised surfaces, including popup menus in the dark theme.
  static const Color darkForeground = Color(0xFF252528);

  /// Neutral control fill in the dark theme.
  static const Color darkComponent = Color(0xFF3A3A3D);

  /// Supporting text and icons in the dark theme.
  static const Color darkSecondary = Color(0xFFA3A3A7);

  /// Secondary line in expanded and compact dark app bars.
  static const Color darkAppBarSubtitle = Color(0xFFB7B7BB);

  /// Dark Settings text over a preference card.
  static const Color darkSettingsTitle = Color(0xFFFCFCFF);

  /// Selected value in a dark Settings preference (basic_token_sys_primary_high_dark).
  static const Color darkSettingsValue = Color(0xFF598FFF);

  /// Unselected navigation icons and labels in the dark theme.
  static const Color darkNav = Color(0xFFCCCCCE);

  /// Tint layered above a backdrop blur in the dark theme.
  static const Color darkBlurTint = Color(0x9917171A);

  /// Separator between adjacent rows in the dark theme.
  static const Color darkDivider = Color(0xFF3A3A3D);

  /// Overlay for a pressed control in the dark theme.
  static const Color darkPressedOverlay = Color(0x33FFFFFF);

  /// Pointer hover highlight in the dark theme.
  /// SESL truncates 60% of the pressed alpha to a byte.
  static const Color darkHoverOverlay = Color(0x1EFFFFFF);

  /// Dimming layer behind a modal surface in the dark theme.
  static const Color darkScrim = Color(0x8A000000);

  /// Default page background in the light theme.
  static const Color lightBackground = Color(0xFFF3F3F5);

  /// Grouped cards and list containers in the light theme.
  static const Color lightContainerBackground = Color(0xFFFCFCFF);

  /// Optional pure-white surface for cards and containers in the light theme.
  static const Color lightPureWhite = Color(0xFFFFFFFF);

  /// Raised surfaces, including popup menus in the light theme.
  static const Color lightForeground = Color(0xFFFCFCFF);

  /// Neutral control fill in the light theme.
  static const Color lightComponent = Color(0xFFE4E4E7);

  /// Subdued fill for lower-emphasis controls in the light theme.
  static const Color lightComponentMuted = Color(0xFFE9E9EC);

  /// Supporting text and icons in the light theme.
  static const Color lightSecondary = Color(0xFF848487);

  /// Secondary line in expanded and compact light app bars.
  static const Color lightAppBarSubtitle = Color(0xFF636368);

  /// Light Settings text over a preference card.
  static const Color lightSettingsTitle = Color(0xFF010102);

  /// Selected value in a light Settings preference.
  static const Color lightSettingsValue = Color(0xFF2E65D4);

  /// Lower-emphasis secondary content in the light theme.
  static const Color lightSecondaryMuted = Color(0xFF99999D);

  /// Unselected navigation icons and labels in the light theme.
  static const Color lightNav = Color(0xFF4D4D52);

  /// Tint layered above a backdrop blur in the light theme.
  static const Color lightBlurTint = Color(0x80FCFCFF);

  /// Separator between adjacent rows in the light theme.
  static const Color lightDivider = Color(0xFFE4E4E7);

  /// Overlay for a pressed control in the light theme.
  static const Color lightPressedOverlay = Color(0x1A000000);

  /// Pointer hover highlight in the light theme.
  /// SESL truncates 60% of the pressed alpha to a byte.
  static const Color lightHoverOverlay = Color(0x0F000000);

  /// Dimming layer behind a modal surface in the light theme.
  static const Color lightScrim = Color(0x66000000);

  /// SESL list ripple (distinct from the general surface ripple).
  static const Color lightListRipple = Color(0x1A000000);

  /// Pressed overlay for rows on dark list surfaces.
  static const Color darkListRipple = Color(0x29FFFFFF);

  /// Vertical separator between the primary row action and a switch.
  static const Color lightSwitchDivider = Color(0xFFCCCCCE);

  /// Dark-theme separator between a settings row action and its trailing
  /// switch.
  static const Color darkSwitchDivider = Color(0xFF636368);

  /// SESL badge background for dots and counts.
  static const Color badgeBackground = Color(0xFFE65B17);

  /// SESL badge foreground at standard contrast.
  static const Color badgeText = Color(0xFFFAFAFF);

  /// SESL snackbar action ripple.
  static const Color snackbarActionRipple = Color(0x29FFFFFF);

  /// Recoil on the bright suggestion button inside a snackbar.
  static const Color snackbarSuggestActionRipple = Color(0x1A000000);

  /// SESL navigation background blur overlay.
  static const Color lightNavigationBlur = Color(0x00000000);

  /// Tint applied over the blurred navigation surface in the dark theme.
  static const Color darkNavigationBlur = Color(0x1AFFFFFF);

  /// Common SESL disabled text, icon and control selector alpha.
  static const double disabledAlpha = .4;

  /// Horizontal Galaxy AI accent gradient.
  static const LinearGradient galaxyAiGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [galaxyAiStart, galaxyAiEnd],
  );
}

/// Semantic colors used by One UI components.
@immutable
class OneUiColorScheme {
  /// Creates a complete semantic palette.
  const OneUiColorScheme({
    required this.brightness,
    required this.primary,
    required this.onPrimary,
    required this.secondary,
    required this.secondaryMuted,
    required this.background,
    required this.containerBackground,
    required this.foreground,
    required this.component,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.divider,
    required this.border,
    required this.nav,
    required this.navSelected,
    required this.blurTint,
    required this.scrim,
    required this.pressedOverlay,
    Color? listRipple,
    required this.hoverOverlay,
    required this.error,
    required this.onError,
    required this.cameraAccent,
    required this.galaxyAiGradient,
  }) : listRipple = listRipple ?? pressedOverlay;

  /// Creates the light palette with an optional accent and surface override.
  factory OneUiColorScheme.light({
    Color? primary,
    bool pureWhiteSurface = false,
  }) => OneUiColorScheme(
    brightness: Brightness.light,
    primary: primary ?? OneUiColors.primary,
    onPrimary: OneUiColors.white,
    secondary: OneUiColors.lightSecondary,
    secondaryMuted: OneUiColors.lightSecondaryMuted,
    background: OneUiColors.lightBackground,
    containerBackground: pureWhiteSurface
        ? OneUiColors.lightPureWhite
        : OneUiColors.lightContainerBackground,
    foreground: pureWhiteSurface
        ? OneUiColors.lightPureWhite
        : OneUiColors.lightForeground,
    component: OneUiColors.lightComponent,
    onSurface: OneUiColors.lightSettingsTitle,
    onSurfaceVariant: OneUiColors.lightSecondary,
    divider: OneUiColors.lightDivider,
    border: OneUiColors.lightDivider,
    nav: OneUiColors.lightNav,
    navSelected: OneUiColors.lightSettingsTitle,
    blurTint: OneUiColors.lightBlurTint,
    scrim: OneUiColors.lightScrim,
    pressedOverlay: OneUiColors.lightPressedOverlay,
    listRipple: OneUiColors.lightListRipple,
    hoverOverlay: OneUiColors.lightHoverOverlay,
    error: OneUiColors.error,
    onError: OneUiColors.white,
    cameraAccent: OneUiColors.cameraAccent,
    galaxyAiGradient: OneUiColors.galaxyAiGradient,
  );

  /// Creates the dark palette with an optional accent and surface override.
  factory OneUiColorScheme.dark({
    Color? primary,
    bool pureBlackBackground = false,
  }) => OneUiColorScheme(
    brightness: Brightness.dark,
    primary: primary ?? OneUiColors.primary,
    onPrimary: OneUiColors.white,
    secondary: OneUiColors.darkSecondary,
    secondaryMuted: OneUiColors.darkSecondary,
    background: pureBlackBackground
        ? OneUiColors.darkPureBlack
        : OneUiColors.darkBackground,
    containerBackground: OneUiColors.darkContainerBackground,
    foreground: OneUiColors.darkForeground,
    component: OneUiColors.darkComponent,
    onSurface: OneUiColors.darkSettingsTitle,
    onSurfaceVariant: OneUiColors.darkSecondary,
    divider: OneUiColors.darkDivider,
    border: OneUiColors.darkDivider,
    nav: OneUiColors.darkNav,
    navSelected: OneUiColors.darkSettingsTitle,
    blurTint: OneUiColors.darkBlurTint,
    scrim: OneUiColors.darkScrim,
    pressedOverlay: OneUiColors.darkPressedOverlay,
    listRipple: OneUiColors.darkListRipple,
    hoverOverlay: OneUiColors.darkHoverOverlay,
    error: OneUiColors.darkError,
    onError: OneUiColors.white,
    cameraAccent: OneUiColors.cameraAccent,
    galaxyAiGradient: OneUiColors.galaxyAiGradient,
  );

  /// Brightness of the palette.
  final Brightness brightness;

  /// Primary accent for interactive elements.
  final Color primary;

  /// Content color on the primary accent.
  final Color onPrimary;

  /// Secondary content color.
  final Color secondary;

  /// Muted secondary content color.
  final Color secondaryMuted;

  /// Page background.
  final Color background;

  /// Card and container surface.
  final Color containerBackground;

  /// Raised foreground surface.
  final Color foreground;

  /// Neutral component fill.
  final Color component;

  /// Default text and icon color on surfaces.
  final Color onSurface;

  /// Secondary text and icon color on surfaces.
  final Color onSurfaceVariant;

  /// Separator color.
  final Color divider;

  /// Subtle outline color.
  final Color border;

  /// Unselected navigation content.
  final Color nav;

  /// Selected navigation content.
  final Color navSelected;

  /// Translucent backdrop surface tint.
  final Color blurTint;

  /// Modal backdrop dimming color.
  final Color scrim;

  /// Overlay for pressed interactions.
  final Color pressedOverlay;

  /// Separate SESL list-row ripple (16% white in dark mode).
  final Color listRipple;

  /// Resolves a disabled selector by multiplying the source color alpha.
  Color disabledColor(Color color) =>
      color.withValues(alpha: color.a * OneUiColors.disabledAlpha);

  /// Overlay for hovered interactions.
  final Color hoverOverlay;

  /// Error accent.
  final Color error;

  /// Content color on error surfaces.
  final Color onError;

  /// Camera-specific accent.
  final Color cameraAccent;

  /// Galaxy AI accent gradient.
  final LinearGradient galaxyAiGradient;

  /// Returns a palette with the specified values replaced.
  OneUiColorScheme copyWith({
    Brightness? brightness,
    Color? primary,
    Color? onPrimary,
    Color? secondary,
    Color? secondaryMuted,
    Color? background,
    Color? containerBackground,
    Color? foreground,
    Color? component,
    Color? onSurface,
    Color? onSurfaceVariant,
    Color? divider,
    Color? border,
    Color? nav,
    Color? navSelected,
    Color? blurTint,
    Color? scrim,
    Color? pressedOverlay,
    Color? listRipple,
    Color? hoverOverlay,
    Color? error,
    Color? onError,
    Color? cameraAccent,
    LinearGradient? galaxyAiGradient,
  }) => OneUiColorScheme(
    brightness: brightness ?? this.brightness,
    primary: primary ?? this.primary,
    onPrimary: onPrimary ?? this.onPrimary,
    secondary: secondary ?? this.secondary,
    secondaryMuted: secondaryMuted ?? this.secondaryMuted,
    background: background ?? this.background,
    containerBackground: containerBackground ?? this.containerBackground,
    foreground: foreground ?? this.foreground,
    component: component ?? this.component,
    onSurface: onSurface ?? this.onSurface,
    onSurfaceVariant: onSurfaceVariant ?? this.onSurfaceVariant,
    divider: divider ?? this.divider,
    border: border ?? this.border,
    nav: nav ?? this.nav,
    navSelected: navSelected ?? this.navSelected,
    blurTint: blurTint ?? this.blurTint,
    scrim: scrim ?? this.scrim,
    pressedOverlay: pressedOverlay ?? this.pressedOverlay,
    listRipple: listRipple ?? this.listRipple,
    hoverOverlay: hoverOverlay ?? this.hoverOverlay,
    error: error ?? this.error,
    onError: onError ?? this.onError,
    cameraAccent: cameraAccent ?? this.cameraAccent,
    galaxyAiGradient: galaxyAiGradient ?? this.galaxyAiGradient,
  );

  /// Interpolates colors and the gradient; brightness switches at halfway.
  static OneUiColorScheme lerp(
    OneUiColorScheme a,
    OneUiColorScheme b,
    double t,
  ) {
    if (t == 0) return a;
    if (t == 1) return b;
    return OneUiColorScheme(
      brightness: t < 0.5 ? a.brightness : b.brightness,
      primary: Color.lerp(a.primary, b.primary, t)!,
      onPrimary: Color.lerp(a.onPrimary, b.onPrimary, t)!,
      secondary: Color.lerp(a.secondary, b.secondary, t)!,
      secondaryMuted: Color.lerp(a.secondaryMuted, b.secondaryMuted, t)!,
      background: Color.lerp(a.background, b.background, t)!,
      containerBackground: Color.lerp(
        a.containerBackground,
        b.containerBackground,
        t,
      )!,
      foreground: Color.lerp(a.foreground, b.foreground, t)!,
      component: Color.lerp(a.component, b.component, t)!,
      onSurface: Color.lerp(a.onSurface, b.onSurface, t)!,
      onSurfaceVariant: Color.lerp(a.onSurfaceVariant, b.onSurfaceVariant, t)!,
      divider: Color.lerp(a.divider, b.divider, t)!,
      border: Color.lerp(a.border, b.border, t)!,
      nav: Color.lerp(a.nav, b.nav, t)!,
      navSelected: Color.lerp(a.navSelected, b.navSelected, t)!,
      blurTint: Color.lerp(a.blurTint, b.blurTint, t)!,
      scrim: Color.lerp(a.scrim, b.scrim, t)!,
      pressedOverlay: Color.lerp(a.pressedOverlay, b.pressedOverlay, t)!,
      listRipple: Color.lerp(a.listRipple, b.listRipple, t)!,
      hoverOverlay: Color.lerp(a.hoverOverlay, b.hoverOverlay, t)!,
      error: Color.lerp(a.error, b.error, t)!,
      onError: Color.lerp(a.onError, b.onError, t)!,
      cameraAccent: Color.lerp(a.cameraAccent, b.cameraAccent, t)!,
      galaxyAiGradient: LinearGradient.lerp(
        a.galaxyAiGradient,
        b.galaxyAiGradient,
        t,
      )!,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OneUiColorScheme &&
          brightness == other.brightness &&
          primary == other.primary &&
          onPrimary == other.onPrimary &&
          secondary == other.secondary &&
          secondaryMuted == other.secondaryMuted &&
          background == other.background &&
          containerBackground == other.containerBackground &&
          foreground == other.foreground &&
          component == other.component &&
          onSurface == other.onSurface &&
          onSurfaceVariant == other.onSurfaceVariant &&
          divider == other.divider &&
          border == other.border &&
          nav == other.nav &&
          navSelected == other.navSelected &&
          blurTint == other.blurTint &&
          scrim == other.scrim &&
          pressedOverlay == other.pressedOverlay &&
          listRipple == other.listRipple &&
          hoverOverlay == other.hoverOverlay &&
          error == other.error &&
          onError == other.onError &&
          cameraAccent == other.cameraAccent &&
          galaxyAiGradient == other.galaxyAiGradient;

  @override
  int get hashCode => Object.hashAll([
    brightness,
    primary,
    onPrimary,
    secondary,
    secondaryMuted,
    background,
    containerBackground,
    foreground,
    component,
    onSurface,
    onSurfaceVariant,
    divider,
    border,
    nav,
    navSelected,
    blurTint,
    scrim,
    pressedOverlay,
    listRipple,
    hoverOverlay,
    error,
    onError,
    cameraAccent,
    galaxyAiGradient,
  ]);
}
