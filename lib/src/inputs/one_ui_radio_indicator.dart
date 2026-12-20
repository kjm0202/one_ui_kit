import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import 'choice_motion.dart';

/// The painted radio glyph, shared by standalone controls and choice rows.
/// Focus, hit testing and semantics belong to the enclosing control.
class OneUiRadioIndicator extends StatelessWidget {
  const OneUiRadioIndicator({
    super.key,
    required this.selected,
    required this.activeColor,
    required this.inactiveBorder,
  });

  final bool selected;
  final Color activeColor;
  final BorderSide inactiveBorder;

  @override
  Widget build(BuildContext context) => ChoiceTransition(
    selected: selected,
    builder: (context, t, selecting) {
      // Both directions change colour at the narrowest point. Only the
      // outline contracts. The inner dot moves on an independent timeline.
      final phase = selecting ? t : 1 - t;
      final dotMotion = const Interval(
        50 / 283,
        1,
        curve: OneUiMotion.radioDotOvershoot,
      ).transform(phase);
      final dot = selecting ? dotMotion : 1 - dotMotion;
      final change = const Interval(.39, .412).transform(phase);
      final accent = selecting ? change : 1 - change;
      final shrink =
          const Interval(
            0,
            133 / 283,
            curve: OneUiMotion.checkPress,
          ).transform(t) -
          const Interval(
            133 / 283,
            1,
            curve: OneUiMotion.checkRelease,
          ).transform(t);
      final scale = 1 - .2 * shrink;
      final stroke = .9 * accent + .1 * t;
      // A negative vector scale reflects the circular dot at the end.
      final diameter = 10 * dot.abs() / scale;
      final ringWidth =
          inactiveBorder.width + (2 - inactiveBorder.width) * stroke;
      return Transform.scale(
        scale: scale,
        child: Container(
          width: 18 + ringWidth,
          height: 18 + ringWidth,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.fromBorderSide(
              BorderSide(
                color: Color.lerp(inactiveBorder.color, activeColor, accent)!,
                width: ringWidth,
                style: t == 0 ? inactiveBorder.style : BorderStyle.solid,
                strokeAlign:
                    inactiveBorder.strokeAlign * (1 - t) +
                    BorderSide.strokeAlignInside * t,
              ),
            ),
          ),
          alignment: Alignment.center,
          child: Container(
            width: diameter,
            height: diameter,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: activeColor,
            ),
          ),
        ),
      );
    },
  );
}
