import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Standard One UI corner radii in logical pixels.
abstract final class OneUiRadius {
  /// 8 logical pixel xs radius.
  static const double xs = 8;

  /// Uniform xs border radius.
  static const BorderRadius xsBorder = BorderRadius.all(Radius.circular(xs));

  /// 14 logical pixel sm radius.
  static const double sm = 14;

  /// Uniform sm border radius.
  static const BorderRadius smBorder = BorderRadius.all(Radius.circular(sm));

  /// 20 logical pixel md radius.
  static const double md = 20;

  /// Uniform md border radius.
  static const BorderRadius mdBorder = BorderRadius.all(Radius.circular(md));

  /// 26 logical pixel card radius.
  static const double card = 26;

  /// Uniform card border radius.
  static const BorderRadius cardBorder = BorderRadius.all(
    Radius.circular(card),
  );

  /// SESL dialog background radius.
  static const double dialog = 26;

  /// Uniform dialog border radius.
  static const BorderRadius dialogBorder = BorderRadius.all(
    Radius.circular(dialog),
  );

  /// SESL menu popup corner radius.
  static const double popup = 26;

  /// Uniform menu popup border radius.
  static const BorderRadius popupBorder = BorderRadius.all(
    Radius.circular(popup),
  );

  /// 32 logical pixel sheet radius.
  static const double sheet = 32;

  /// Uniform sheet border radius.
  static const BorderRadius sheetBorder = BorderRadius.all(
    Radius.circular(sheet),
  );

  /// 999 logical pixel pill radius.
  static const double pill = 999;

  /// Uniform pill border radius.
  static const BorderRadius pillBorder = BorderRadius.all(
    Radius.circular(pill),
  );
}

/// A configurable continuous rounded rectangle with independent corners.
///
/// At zero smoothing the path is a standard rounded rectangle. Higher values
/// approximate a superellipse with tangent-continuous cubic corner segments.
class OneUiSquircleBorder extends OutlinedBorder {
  /// Creates a squircle with independently configurable corners.
  const OneUiSquircleBorder({
    this.borderRadius = OneUiRadius.cardBorder,
    this.smoothing = 0.7,
    super.side,
  }) : _card = false,
       assert(smoothing >= 0 && smoothing <= 1);

  /// Creates the three-segment continuous corner used by One UI cards.
  const OneUiSquircleBorder.card({
    this.borderRadius = OneUiRadius.cardBorder,
    super.side,
  }) : smoothing = 0.7,
       _card = true;

  const OneUiSquircleBorder._(
    this._card, {
    required this.borderRadius,
    required this.smoothing,
    required super.side,
  });

  /// Corner radii, including directional and asymmetric radii.
  final BorderRadiusGeometry borderRadius;

  /// Corner smoothing from zero (circular) to one (most continuous).
  ///
  /// The named card constructor uses a fixed corner profile.
  final double smoothing;
  final bool _card;

  @override
  EdgeInsetsGeometry get dimensions =>
      EdgeInsets.all(math.max(0, side.strokeInset));

  Path _path(RRect rrect) {
    if (rrect.isEmpty) return Path();
    final r = rrect.scaleRadii();
    if (_card && borderRadius != OneUiRadius.pillBorder) return _cardPath(r);
    if (smoothing == 0) return Path()..addRRect(r);

    // Full-radius capsules need circular ends, not superellipse corners.
    // Test the scaled radii so both horizontal and vertical pills work.
    bool fillsSide(double rx, double ry) =>
        rx >= r.width / 2 - 0.5 || ry >= r.height / 2 - 0.5;
    if (fillsSide(r.tlRadiusX, r.tlRadiusY) &&
        fillsSide(r.trRadiusX, r.trRadiusY) &&
        fillsSide(r.brRadiusX, r.brRadiusY) &&
        fillsSide(r.blRadiusX, r.blRadiusY)) {
      return Path()..addRRect(r);
    }

    final path = Path()..moveTo(r.left + r.tlRadiusX, r.top);
    final q = math.pow(0.5, 1 / (2 + 3 * smoothing)).toDouble();
    final h = (1 - q) * (0.64 + 0.36 * smoothing);
    final k = 0.265216 + 0.22 * smoothing;

    // The local basis follows the incoming and outgoing straight edges.
    void corner(Offset start, Offset incoming, Offset outgoing) {
      Offset p(double x, double y) => start + incoming * x + outgoing * y;
      path.lineTo(start.dx, start.dy);
      final end = p(1, 1);
      if (incoming == Offset.zero || outgoing == Offset.zero) {
        path.lineTo(end.dx, end.dy);
        return;
      }
      void cubic(Offset a, Offset b, Offset c) =>
          path.cubicTo(a.dx, a.dy, b.dx, b.dy, c.dx, c.dy);
      cubic(p(k, 0), p(q - h, 1 - q - h), p(q, 1 - q));
      cubic(p(q + h, 1 - q + h), p(1, 1 - k), end);
    }

    corner(
      Offset(r.right - r.trRadiusX, r.top),
      Offset(r.trRadiusX, 0),
      Offset(0, r.trRadiusY),
    );
    corner(
      Offset(r.right, r.bottom - r.brRadiusY),
      Offset(0, r.brRadiusY),
      Offset(-r.brRadiusX, 0),
    );
    corner(
      Offset(r.left + r.blRadiusX, r.bottom),
      Offset(-r.blRadiusX, 0),
      Offset(0, -r.blRadiusY),
    );
    corner(
      Offset(r.left, r.top + r.tlRadiusY),
      Offset(0, -r.tlRadiusY),
      Offset(r.tlRadiusX, 0),
    );
    return path..close();
  }

  static const _cardCornerExtent = 1.28;

  Path _cardPath(RRect r) {
    final corners = [
      (
        Offset(r.right, r.top),
        Offset(-r.trRadiusX, 0.0),
        Offset(0.0, r.trRadiusY),
      ),
      (
        Offset(r.right, r.bottom),
        Offset(0.0, -r.brRadiusY),
        Offset(-r.brRadiusX, 0.0),
      ),
      (
        Offset(r.left, r.bottom),
        Offset(r.blRadiusX, 0.0),
        Offset(0.0, -r.blRadiusY),
      ),
      (
        Offset(r.left, r.top),
        Offset(0.0, r.tlRadiusY),
        Offset(r.tlRadiusX, 0.0),
      ),
    ];
    final overlaps =
        (r.tlRadiusX + r.trRadiusX) * _cardCornerExtent > r.width ||
        (r.blRadiusX + r.brRadiusX) * _cardCornerExtent > r.width ||
        (r.tlRadiusY + r.blRadiusY) * _cardCornerExtent > r.height ||
        (r.trRadiusY + r.brRadiusY) * _cardCornerExtent > r.height;
    if (overlaps) {
      // Adjacent corners can meet in a single-row or narrow card. Intersect
      // their coverage so the transition along each outside edge is preserved.
      var path = Path()..addRect(r.outerRect);
      for (final (corner, incoming, outgoing) in corners) {
        if (incoming == Offset.zero || outgoing == Offset.zero) continue;
        final cutout = Path()..moveTo(corner.dx, corner.dy);
        _appendCardCorner(cutout, corner, incoming, outgoing);
        path = Path.combine(PathOperation.difference, path, cutout..close());
      }
      return path;
    }

    final (corner, _, outgoing) = corners.last;
    final start = corner + outgoing * _cardCornerExtent;
    final path = Path()..moveTo(start.dx, start.dy);
    for (final (corner, incoming, outgoing) in corners) {
      _appendCardCorner(path, corner, incoming, outgoing);
    }
    return path..close();
  }

  static void _appendCardCorner(
    Path path,
    Offset corner,
    Offset incoming,
    Offset outgoing,
  ) {
    if (incoming == Offset.zero || outgoing == Offset.zero) {
      path.lineTo(corner.dx, corner.dy);
      return;
    }
    Offset point(double x, double y) => corner + incoming * x + outgoing * y;
    void cubic(Offset a, Offset b, Offset c) =>
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, c.dx, c.dy);

    // These fractions define the tangential shoulder, center, and reflected
    // shoulder of the corner in units of its nominal radius.
    final start = point(_cardCornerExtent, 0);
    path.lineTo(start.dx, start.dy);
    cubic(point(.836, 0), point(.675, .046), point(.512, .134));
    cubic(point(.349, .221), point(.221, .349), point(.134, .512));
    cubic(point(.046, .675), point(0, .836), point(0, _cardCornerExtent));
  }

  RRect _rrect(Rect rect, TextDirection? direction) =>
      borderRadius.resolve(direction).toRRect(rect).scaleRadii();

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _path(_rrect(rect, textDirection));

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(_rrect(rect, textDirection).deflate(side.strokeInset));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || rect.isEmpty) return;
    final base = _rrect(rect, textDirection);
    if (side.width == 0) {
      canvas.drawPath(_path(base), side.toPaint());
      return;
    }
    final outline = Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(_path(base.inflate(side.strokeOutset)), Offset.zero)
      ..addPath(_path(base.deflate(side.strokeInset)), Offset.zero);
    canvas.drawPath(outline, Paint()..color = side.color);
  }

  @override
  OneUiSquircleBorder scale(double t) => OneUiSquircleBorder._(
    _card,
    borderRadius: borderRadius * t,
    smoothing: smoothing,
    side: side.scale(t),
  );

  /// Copies the border with optional radius, smoothing and outline overrides.
  @override
  OneUiSquircleBorder copyWith({
    BorderRadiusGeometry? borderRadius,
    double? smoothing,
    BorderSide? side,
  }) => OneUiSquircleBorder._(
    _card,
    borderRadius: borderRadius ?? this.borderRadius,
    smoothing: smoothing ?? this.smoothing,
    side: side ?? this.side,
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (a is OneUiSquircleBorder) return _lerp(a, this, t);
    return super.lerpFrom(a, t);
  }

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) {
    if (b is OneUiSquircleBorder) return _lerp(this, b, t);
    return super.lerpTo(b, t);
  }

  static OneUiSquircleBorder _lerp(
    OneUiSquircleBorder a,
    OneUiSquircleBorder b,
    double t,
  ) => OneUiSquircleBorder._(
    t < 0.5 ? a._card : b._card,
    borderRadius: BorderRadiusGeometry.lerp(a.borderRadius, b.borderRadius, t)!,
    smoothing: (a.smoothing + (b.smoothing - a.smoothing) * t).clamp(0.0, 1.0),
    side: BorderSide.lerp(a.side, b.side, t),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OneUiSquircleBorder &&
          borderRadius == other.borderRadius &&
          smoothing == other.smoothing &&
          _card == other._card &&
          side == other.side;

  @override
  int get hashCode => Object.hash(borderRadius, smoothing, _card, side);
}

/// Clips a child to a One UI squircle.
class OneUiClipSquircle extends StatelessWidget {
  /// Creates a squircle clip with the specified radius and smoothing.
  const OneUiClipSquircle({
    super.key,
    required this.child,
    this.borderRadius = OneUiRadius.cardBorder,
    this.smoothing = 0.7,
    this.clipBehavior = Clip.antiAlias,
  }) : assert(smoothing >= 0 && smoothing <= 1);

  /// Child to clip.
  final Widget child;

  /// Corner radii of the clipping path.
  final BorderRadiusGeometry borderRadius;

  /// Corner smoothing from zero to one.
  final double smoothing;

  /// How to antialias the clip edge.
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: ShapeBorderClipper(
      shape: OneUiSquircleBorder(
        borderRadius: borderRadius,
        smoothing: smoothing,
      ),
      textDirection: Directionality.maybeOf(context),
    ),
    clipBehavior: clipBehavior,
    child: child,
  );
}
