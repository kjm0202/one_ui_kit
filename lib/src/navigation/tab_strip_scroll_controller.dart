import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/one_ui_motion.dart';

/// Scrolls a horizontal tab strip just enough to reveal the selected tab.
class TabStripScrollController extends ScrollController {
  TabStripScrollController({super.keepScrollOffset});

  int _request = 0;
  bool _firstReveal = true;
  bool _revealing = false;
  (double, double, double)? _bounds;

  void reveal(double start, double end, double viewport, Duration duration) {
    final bounds = (start, end, viewport);
    if (_bounds == bounds && !(duration == Duration.zero && _revealing)) {
      return;
    }
    _bounds = bounds;
    final request = ++_request;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (request != _request) return;
      if (!hasClients || !position.hasContentDimensions) {
        _bounds = null;
        _revealing = false;
        return;
      }
      final current = offset;
      var target = current;
      if (start < current) {
        target = start;
      } else if (end > current + position.viewportDimension) {
        target = math.max(start, end - position.viewportDimension);
      }
      target = target.clamp(position.minScrollExtent, position.maxScrollExtent);
      final jump = _firstReveal || duration == Duration.zero;
      _firstReveal = false;
      if (current == target) {
        // A previous reveal may still be scrolling away from this visible tab.
        if (_revealing) jumpTo(current);
      } else if (jump) {
        jumpTo(target);
      } else {
        _revealing = true;
        await animateTo(
          target,
          duration: duration,
          curve: OneUiMotion.standard,
        );
      }
      if (request == _request) _revealing = false;
    });
  }

  void clearReveal() {
    if (_bounds == null) return;
    _request++;
    _firstReveal = true;
    _revealing = false;
    _bounds = null;
  }

  @override
  void dispose() {
    _request++;
    super.dispose();
  }
}
