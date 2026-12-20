import 'package:flutter/widgets.dart';

/// Two-layer shadows for floating One UI surfaces.
///
/// Ambient and spot colors use the SESL shadow variant and default tokens.
/// Blur and offset approximate the Android shadows in Flutter logical pixels.
enum OneUiElevation {
  /// Floating navigation, its action dock and popup menus.
  medium(
    4,
    light: [
      BoxShadow(color: Color(0x0A000000), blurRadius: 1),
      BoxShadow(color: Color(0x1A000000), blurRadius: 5, offset: Offset(0, 1)),
    ],
    dark: [
      BoxShadow(color: Color(0x1A000000), blurRadius: 1),
      BoxShadow(color: Color(0x59000000), blurRadius: 5, offset: Offset(0, 1)),
    ],
  ),

  /// Raised dialog windows.
  large(
    8,
    light: [
      BoxShadow(color: Color(0x0A000000), blurRadius: 2),
      BoxShadow(color: Color(0x1A000000), blurRadius: 14, offset: Offset(0, 2)),
    ],
    dark: [
      BoxShadow(color: Color(0x1A000000), blurRadius: 2),
      BoxShadow(color: Color(0x59000000), blurRadius: 14, offset: Offset(0, 2)),
    ],
  );

  const OneUiElevation(this.dp, {required this.light, required this.dark});

  /// Native elevation in density-independent pixels.
  final double dp;

  /// The immutable ambient and spot layers for light surfaces.
  final List<BoxShadow> light;

  /// The immutable ambient and spot layers for dark surfaces.
  final List<BoxShadow> dark;

  /// Resolves the shadow layers for the active theme.
  List<BoxShadow> shadowsFor(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;
}
