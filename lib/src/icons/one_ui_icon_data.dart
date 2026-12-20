import 'dart:ui';

import 'package:flutter/foundation.dart';

/// Vector geometry for a monochrome One UI icon.
///
/// Supply immutable path and stroke-index lists (typically const lists).
@immutable
class OneUiIconData {
  /// Describes a custom monochrome glyph in its original coordinate space.
  /// Supply SVG path command strings supported by [parseOneUiSvgPath].
  const OneUiIconData({
    required this.name,
    required this.paths,
    this.viewBoxWidth = 24,
    this.viewBoxHeight = 24,
    this.matchTextDirection = false,
    this.fillEvenOdd = false,
    this.strokePathIndices = const [],
    this.strokeWidth = 1.5,
  }) : assert(viewBoxWidth > 0 && viewBoxWidth < double.infinity),
       assert(viewBoxHeight > 0 && viewBoxHeight < double.infinity),
       assert(strokeWidth > 0 && strokeWidth < double.infinity);

  /// Stable descriptive name for tooling and for controls that use the glyph
  /// as a fallback accessible label.
  final String name;

  /// Immutable list of SVG path strings, painted in the supplied order.
  final List<String> paths;

  /// Width of the source coordinate space, used to scale the glyph into its
  /// icon box.
  final double viewBoxWidth;

  /// Height of the source coordinate space, used to scale the glyph into its
  /// icon box.
  final double viewBoxHeight;

  /// Whether [OneUiIconData] describes a glyph that mirrors by default in
  /// right-to-left layouts.
  final bool matchTextDirection;

  /// Uses the even-odd fill rule. False uses nonzero winding.
  final bool fillEvenOdd;

  /// Paths that represent strokes rather than filled shapes.
  final List<int> strokePathIndices;

  /// Stroke width in source units for paths identified by
  /// [strokePathIndices].
  final double strokeWidth;

  static final _cache = Expando<List<Path>>('One UI vector paths');

  /// Lazily parsed geometry. The list and its paths must not be modified.
  List<Path> get parsedPaths => _cache[this] ??= List<Path>.unmodifiable(
    paths.map(
      (d) => parseOneUiSvgPath(d)
        ..fillType = fillEvenOdd ? PathFillType.evenOdd : PathFillType.nonZero,
    ),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OneUiIconData &&
          name == other.name &&
          viewBoxWidth == other.viewBoxWidth &&
          viewBoxHeight == other.viewBoxHeight &&
          matchTextDirection == other.matchTextDirection &&
          fillEvenOdd == other.fillEvenOdd &&
          strokeWidth == other.strokeWidth &&
          listEquals(paths, other.paths) &&
          listEquals(strokePathIndices, other.strokePathIndices);

  @override
  int get hashCode => Object.hash(
    name,
    viewBoxWidth,
    viewBoxHeight,
    matchTextDirection,
    fillEvenOdd,
    strokeWidth,
    Object.hashAll(paths),
    Object.hashAll(strokePathIndices),
  );

  @override
  String toString() => 'OneUiIconData($name, ${viewBoxWidth}x$viewBoxHeight)';
}

final _token = RegExp(r'[a-zA-Z]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?');
final _separator = RegExp(r'^[\s,]*$');
final _letter = RegExp(r'^[a-zA-Z]$');

/// Parses SVG move, line, horizontal, vertical, cubic, smooth cubic,
/// quadratic and close commands, including relative and repeated arguments.
///
/// Throws [FormatException] for unsupported commands or malformed arguments.
Path parseOneUiSvgPath(String d) {
  final tokens = <String>[];
  var end = 0;
  for (final match in _token.allMatches(d)) {
    if (!_separator.hasMatch(d.substring(end, match.start))) {
      throw FormatException('Invalid SVG path token', d, end);
    }
    tokens.add(match.group(0)!);
    end = match.end;
  }
  if (!_separator.hasMatch(d.substring(end))) {
    throw FormatException('Invalid SVG path token', d, end);
  }

  final path = Path();
  var i = 0;
  var command = '';
  var previous = '';
  var current = Offset.zero;
  var start = Offset.zero;
  var cubicControl = Offset.zero;
  var hasMove = false;

  double number() {
    if (i >= tokens.length) {
      throw FormatException('Missing SVG path argument', d);
    }
    final value = double.tryParse(tokens[i++]);
    if (value == null || !value.isFinite) {
      throw FormatException('Invalid SVG path number', d);
    }
    return value;
  }

  while (i < tokens.length) {
    if (_letter.hasMatch(tokens[i])) {
      command = tokens[i++];
    } else if (command.isEmpty) {
      throw FormatException('Expected SVG path command', d);
    }
    final upper = command.toUpperCase();
    final relative = command != upper;
    if (!hasMove && upper != 'M') {
      throw FormatException('SVG path must begin with a move', d);
    }
    Offset point() {
      final offset = Offset(number(), number());
      return relative ? current + offset : offset;
    }

    switch (upper) {
      case 'M':
        current = point();
        path.moveTo(current.dx, current.dy);
        start = current;
        hasMove = true;
        command = relative ? 'l' : 'L';
      case 'L':
        current = point();
        path.lineTo(current.dx, current.dy);
      case 'H':
        final x = number();
        current = Offset(relative ? current.dx + x : x, current.dy);
        path.lineTo(current.dx, current.dy);
      case 'V':
        final y = number();
        current = Offset(current.dx, relative ? current.dy + y : y);
        path.lineTo(current.dx, current.dy);
      case 'C':
        final a = point();
        final b = point();
        final to = point();
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, to.dx, to.dy);
        cubicControl = b;
        current = to;
      case 'S':
        final a = previous == 'C' || previous == 'S'
            ? current * 2 - cubicControl
            : current;
        final b = point();
        final to = point();
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, to.dx, to.dy);
        cubicControl = b;
        current = to;
      case 'Q':
        final control = point();
        final to = point();
        path.quadraticBezierTo(control.dx, control.dy, to.dx, to.dy);
        current = to;
      case 'Z':
        path.close();
        current = start;
        command = '';
      default:
        throw FormatException('Unsupported SVG path command: $command', d);
    }
    previous = upper;
  }
  return path;
}
