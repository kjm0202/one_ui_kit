import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

// Coordinates are in the 72 × 72 S25 slot. Integrate 4 × 4 samples within
// each physical pixel of the decoded APK vector, regardless of test engine.
const iconSamples = 4;

final samsungInkArea = <OneUiIconData, double>{
  OneUiIcons.check: 343.920,
  OneUiIcons.chevronDown: 337.802,
  OneUiIcons.chevronUp: 331.719,
  OneUiIcons.chevronRight: 336.392,
  OneUiIcons.menu: 614.206,
  OneUiIcons.person: 1158.469,
  OneUiIcons.refresh: 739.954,
  OneUiIcons.locationOutline: 940.105,
  OneUiIcons.lightMode: 814.920,
  OneUiIcons.darkMode: 735.472,
  OneUiIcons.privacy: 1036.498,
  OneUiIcons.power: 496.802,
  OneUiIcons.cloud: 1880.578,
};

// Axis, row or column, first pixel, exclusive end, coverage and centroid.
// Both APK comparators validate these values against original drawables.
final samsungSections =
    <OneUiIconData, List<(Axis, int, int, int, double, double)>>{
      OneUiAppTabIcons.alarm: [
        (Axis.horizontal, 14, 0, 18, 5.904, 15.040),
        (Axis.horizontal, 30, 28, 45, 4.500, 35.376),
        (Axis.horizontal, 37, 8, 22, 4.498, 13.497),
        (Axis.vertical, 40, 22, 42, 4.500, 36.250),
      ],
      OneUiAppTabIcons.alarmSelected: [
        (Axis.horizontal, 37, 8, 22, 10.752, 16.624),
        (Axis.horizontal, 59, 15, 31, 12.263, 23.629),
      ],
      OneUiAppTabIcons.worldClock: [
        (Axis.horizontal, 29, 20, 33, 4.533, 27.389),
        (Axis.horizontal, 46, 35, 45, 4.498, 38.257),
        (Axis.horizontal, 61, 10, 38, 8.126, 33.837),
      ],
      OneUiAppTabIcons.worldClockSelected: [
        (Axis.horizontal, 31, 27, 46, 14.293, 35.969),
        (Axis.horizontal, 47, 39, 65, 15.265, 50.252),
        (Axis.vertical, 20, 23, 41, 13.500, 30.667),
      ],
      OneUiAppTabIcons.stopwatch: [
        (Axis.horizontal, 11, 20, 48, 22.149, 35.996),
        (Axis.horizontal, 24, 45, 62, 13.228, 51.844),
        (Axis.vertical, 35, 24, 41, 12.630, 32.782),
      ],
      OneUiIcons.timeZoneConverter: [
        (Axis.horizontal, 22, 0, 20, 4.500, 12.000),
        (Axis.horizontal, 22, 32, 61, 4.500, 48.000),
        (Axis.vertical, 29, 0, 20, 4.501, 12.625),
        (Axis.vertical, 29, 20, 35, 4.501, 31.812),
        (Axis.vertical, 34, 35, 50, 4.501, 40.188),
        (Axis.vertical, 34, 50, 72, 4.501, 59.375),
      ],
      OneUiIcons.conversationFilter: [
        (Axis.horizontal, 17, 0, 52, 46.417, 26.248),
        (Axis.horizontal, 37, 0, 30, 22.909, 14.611),
        (Axis.horizontal, 56, 0, 30, 23.146, 14.612),
      ],
      OneUiIcons.toolbarSearch: [
        (Axis.horizontal, 31, 0, 23, 4.508, 12.122),
        (Axis.horizontal, 31, 37, 66, 4.500, 50.346),
        (Axis.horizontal, 56, 45, 66, 6.366, 56.481),
      ],
      OneUiIcons.toolbarMore: [
        (Axis.horizontal, 17, 17, 54, 8.941, 36.000),
        (Axis.horizontal, 36, 17, 54, 8.902, 36.001),
        (Axis.horizontal, 54, 17, 54, 8.945, 35.995),
      ],
      OneUiIcons.searchCompact: [
        (Axis.horizontal, 31, 0, 22, 4.522, 12.750),
        (Axis.horizontal, 61, 49, 68, 4.193, 60.397),
        (Axis.vertical, 31, 4, 21, 4.514, 12.757),
      ],
      OneUiIcons.searchVoice: [
        (Axis.horizontal, 18, 10, 62, 19.799, 36.000),
        (Axis.horizontal, 33, 8, 24, 4.497, 17.926),
        (Axis.horizontal, 61, 15, 57, 29.526, 35.989),
        (Axis.vertical, 36, 43, 56, 4.507, 51.170),
      ],
      OneUiAppTabIcons.timer: [
        (Axis.horizontal, 23, 16, 35, 4.665, 21.328),
        (Axis.horizontal, 26, 16, 35, 5.455, 22.749),
        (Axis.horizontal, 29, 16, 35, 7.139, 25.663),
        (Axis.horizontal, 32, 16, 35, 7.581, 29.348),
        (Axis.horizontal, 35, 16, 35, 4.619, 31.996),
        (Axis.horizontal, 38, 16, 35, 6.525, 30.490),
        (Axis.horizontal, 41, 16, 35, 7.567, 27.078),
        (Axis.horizontal, 31, 16, 35, 7.905, 28.180),
        (Axis.horizontal, 48, 27, 45, 14.672, 35.994),
        (Axis.horizontal, 50, 27, 45, 16.543, 35.986),
      ],
    };
