import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Align a single line at layout time so that animations and scrolling still
/// move it continuously. The paragraph keeps its fractional advance.
class PixelAlignedLabel extends SingleChildRenderObjectWidget {
  /// Center within the available width.
  const PixelAlignedLabel.center({super.key, required super.child})
    : _center = true;

  /// Preserve the size of a label already placed at the right edge of a row.
  const PixelAlignedLabel.end({super.key, required super.child})
    : _center = false;

  final bool _center;

  @override
  RenderPositionedBox createRenderObject(BuildContext context) =>
      _LabelBox(MediaQuery.devicePixelRatioOf(context), _center);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderPositionedBox renderObject,
  ) {
    (renderObject as _LabelBox)
      ..density = MediaQuery.devicePixelRatioOf(context)
      ..widthFactor = _center ? null : 1;
  }
}

class _LabelBox extends RenderPositionedBox {
  _LabelBox(this._density, bool center)
    : super(widthFactor: center ? null : 1, heightFactor: 1);

  double _density;
  set density(double value) {
    if (_density == value) return;
    _density = value;
    markNeedsLayout();
  }

  @override
  void alignChild() {
    super.alignChild();
    final label = child!;
    final data = label.parentData! as BoxParentData;
    if (widthFactor == null) {
      final left = (data.offset.dx * _density).round() / _density;
      data.offset = Offset(left, data.offset.dy);
    } else {
      // Android right-aligns a line using the integer part of its advance.
      final advance = label.size.width * _density;
      data.offset += Offset((advance - advance.floor()) / _density, 0);
    }
  }
}
