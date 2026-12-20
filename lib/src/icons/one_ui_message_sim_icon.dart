import 'package:flutter/widgets.dart';

import 'one_ui_icon_data.dart';

/// The colored SIM marker shown beside a conversation title.
class OneUiMessageSimIcon extends StatelessWidget {
  /// Creates the SIM marker used beside a conversation title or in the
  /// message composer.
  const OneUiMessageSimIcon({super.key, this.sim = 1, this.color});

  /// The default personal (1) or work (other values) pSIM profile.
  final int sim;

  /// Overrides the tint chosen from [sim].
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(16),
    painter: _SimPainter(
      sim == 1,
      color ?? (sim == 1 ? const Color(0xFF387AFF) : const Color(0xFF815AD7)),
    ),
  );
}

class _SimPainter extends CustomPainter {
  const _SimPainter(this.personal, this.color);
  final bool personal;
  final Color color;

  static final _back = parseOneUiSvgPath(
    'M10.388,0C10.899,0 11.604,0.301 11.956,0.671L11.956,0.671'
    'L14.551,3.389C14.843,3.696 15.063,4.245 15.063,4.668'
    'L15.063,4.668L15.063,13.417C15.063,14.13 14.773,14.776'
    ' 14.306,15.243C13.838,15.711 13.192,16 12.479,16L12.479,16'
    'L3.521,16C2.807,16 2.161,15.711 1.694,15.243C1.227,14.776'
    ' 0.938,14.13 0.938,13.417L0.938,13.417L0.938,2.583'
    'C0.938,1.87 1.227,1.224 1.694,0.757C2.161,0.289 2.807,0'
    ' 3.521,0L3.521,0L10.388,0Z',
  );
  static final _ink = parseOneUiSvgPath(
    'M3.521,15.5L12.479,15.5C13.629,15.5 14.563,14.568'
    ' 14.563,13.417L14.563,4.668C14.563,4.359 14.402,3.958'
    ' 14.188,3.734L11.594,1.016C11.323,0.732 10.781,0.5'
    ' 10.388,0.5L3.521,0.5C2.37,0.5 1.438,1.433 1.438,2.583'
    'L1.438,13.417C1.438,14.568 2.37,15.5 3.521,15.5L3.521,15.5Z',
  )..fillType = PathFillType.evenOdd;
  static final _personalPlate = parseOneUiSvgPath(
    'M10.383,0.5C10.777,0.5 11.319,0.731 11.589,1.014'
    'L14.183,3.733C14.398,3.958 14.558,4.358 14.558,4.667'
    'L14.558,13.417C14.558,14.567 13.625,15.5 12.475,15.5'
    'L3.517,15.5C2.365,15.5 1.433,14.567 1.433,13.417L1.433,2.583'
    'C1.433,1.431 2.365,0.5 3.517,0.5ZM7.999,8.441C6.154,8.441'
    ' 4.658,9.688 4.658,11.032L4.658,11.408C4.658,11.674'
    ' 4.898,11.889 5.194,11.889L10.806,11.889C11.102,11.889'
    ' 11.342,11.674 11.342,11.408L11.342,11.032C11.342,9.688'
    ' 9.845,8.441 7.999,8.441ZM7.999,4.111C7.015,4.111'
    ' 6.216,4.909 6.216,5.895C6.216,6.879 7.015,7.678 7.999,7.678'
    'C8.984,7.678 9.783,6.879 9.783,5.895C9.783,4.909 8.984,4.111'
    ' 7.999,4.111Z',
  )..fillType = PathFillType.evenOdd;
  static final _workPlate = parseOneUiSvgPath(
    'M10.383,0.5C10.777,0.5 11.319,0.731 11.589,1.014'
    'L14.183,3.733C14.398,3.958 14.558,4.358 14.558,4.667'
    'L14.558,13.417C14.558,14.567 13.625,15.5 12.475,15.5'
    'L3.517,15.5C2.365,15.5 1.433,14.567 1.433,13.417L1.433,2.583'
    'C1.433,1.431 2.365,0.5 3.517,0.5ZM8.833,4.25L7.167,4.25'
    'C6.534,4.25 6.021,4.778 6.021,5.429L6.021,5.75L5.604,5.75'
    'C4.857,5.75 4.25,6.375 4.25,7.143L4.25,10.357C4.25,11.125'
    ' 4.857,11.75 5.604,11.75L10.396,11.75C11.142,11.75'
    ' 11.75,11.125 11.75,10.357L11.75,7.143C11.75,6.375'
    ' 11.142,5.75 10.396,5.75L9.979,5.75L9.979,5.429C9.979,4.778'
    ' 9.465,4.25 8.833,4.25ZM8.733,4.928C8.932,4.928 9.093,5.094'
    ' 9.093,5.298L9.093,5.701L6.942,5.701L6.942,5.298C6.942,5.094'
    ' 7.104,4.928 7.303,4.928L8.733,4.928Z',
  )..fillType = PathFillType.evenOdd;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 16, size.height / 16);
    canvas.drawPath(
      _back,
      Paint()
        ..color = const Color.from(
          alpha: .5,
          red: 250 / 255,
          green: 250 / 255,
          blue: 250 / 255,
        ),
    );
    canvas.drawPath(_ink, Paint()..color = const Color(0xFFFAFAFA));
    canvas.drawPath(
      personal ? _personalPlate : _workPlate,
      Paint()..color = color,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SimPainter oldDelegate) =>
      oldDelegate.personal != personal || oldDelegate.color != color;
}
