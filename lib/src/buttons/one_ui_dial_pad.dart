import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';

/// A three-column telephone keypad with an 80 dp circular touch ripple.
///
/// The pad reports the pressed character. The parent manages the displayed
/// number, deletion and any actions. Give it a bounded width and room for
/// four rows. Rows grow when the text scale increases.
class OneUiDialPad extends StatelessWidget {
  /// Creates a telephone keypad that reports each key as a string. Configure
  /// [longPressActions] for gestures such as holding zero to enter a plus
  /// sign.
  const OneUiDialPad({
    super.key,
    required this.onPressed,
    this.longPressActions = const {},
    this.semanticLabels = const {},
    this.showHangul = false,
  });

  /// Receives a digit, star or hash character. Null disables taps.
  final ValueChanged<String>? onPressed;

  /// Optional actions keyed by the displayed character. Holding one of
  /// these keys invokes its action without also calling [onPressed].
  final Map<String, VoidCallback> longPressActions;

  /// Optional accessible names, for example a localized name for the star.
  final Map<String, String> semanticLabels;

  /// Shows Korean consonants above the corresponding Latin labels.
  final bool showHangul;

  static const _keys = [
    ('1', '', ''),
    ('2', '', 'ABC'),
    ('3', '', 'DEF'),
    ('4', 'ㄱㅋ', 'GHI'),
    ('5', 'ㄴㄹ', 'JKL'),
    ('6', 'ㄷㅌ', 'MNO'),
    ('7', 'ㅂㅍ', 'PQRS'),
    ('8', 'ㅅㅎ', 'TUV'),
    ('9', 'ㅈㅊ', 'WXYZ'),
    ('*', '', ''),
    ('0', 'ㅇㅁ', '+'),
    ('#', '', ''),
  ];
  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final size = MediaQuery.sizeOf(context);
    final landscape = size.width > size.height;
    // Dialer values/dimens.xml, values-sw360dp and values-land: 33/35/30 dp.
    final numberSize = landscape
        ? 30.0
        : size.shortestSide >= 360
        ? 35.0
        : 33.0;
    final symbolSize = landscape ? 30.0 : 35.0;
    final useDigits =
        theme.textTheme.title.fontFamily == OneUiTypography.defaultFontFamily;
    final system = OneUiTypography.usesNarrowHangul(theme.textTheme.title);
    final dark = system && theme.isDark && !MediaQuery.highContrastOf(context);
    final digitInk = dark
        ? const Color(0xfffcfcff)
        : theme.colorScheme.onSurface;
    final letterInk = dark
        ? const Color(0xffa3a3a7)
        : theme.colorScheme.onSurfaceVariant;
    // Resolve contrast on the system styles before switching to SEC digits.
    TextStyle ink(TextStyle style, double opacity) => dark
        ? OneUiTheme.withDeviceContrast(context, style, opacity: opacity)
        : style;
    final digitStyle =
        ink(
          theme.textTheme.title.copyWith(
            fontSize: numberSize,
            fontWeight: FontWeight.w400,
            color: digitInk,
            height: 1,
          ),
          1,
        ).copyWith(
          fontFamily: useDigits ? OneUiTypography.numericFontFamily : null,
          fontFamilyFallback: useDigits
              ? const [
                  OneUiTypography.defaultFontFamily,
                  ...OneUiTypography.fontFamilyFallback,
                ]
              : null,
        );
    final lettersStyle = ink(
      theme.textTheme.caption.copyWith(
        fontSize: landscape && size.shortestSide >= 600 ? 13 : 12,
        height: 1,
        color: letterInk,
      ),
      .25,
    );
    final subLettersStyle = landscape
        ? lettersStyle.copyWith(fontSize: size.shortestSide >= 411 ? 10 : 8)
        : lettersStyle;
    final scaler = MediaQuery.textScalerOf(context);
    final nativeLayout = !landscape && system && scaler.scale(35) == 35;
    final density = MediaQuery.devicePixelRatioOf(context);
    // Distribute the fractional part of the four rows to the last keys,
    // as the Android weighted column does. Keep each baseline on a pixel.
    final padPixels = (902 / 3 * density).round();
    double rowHeight(int row) {
      final extra = row >= 4 - padPixels % 4 ? 1 : 0;
      return (padPixels ~/ 4 + extra) / density;
    }

    Widget keycap(
      int row,
      String digit,
      String hangul,
      String letters,
      Animation<double> scale,
    ) {
      final symbol = digit == '*' || digit == '#';
      Widget label(String text, TextStyle style) => ScaleTransition(
        scale: scale,
        child: Text(text, style: style),
      );
      final number = label(
        digit,
        symbol ? digitStyle.copyWith(fontSize: symbolSize) : digitStyle,
      );
      final korean = showHangul && hangul.isNotEmpty
          ? label(hangul, lettersStyle)
          : null;
      final latin = letters.isEmpty
          ? null
          : label(letters, showHangul ? subLettersStyle : lettersStyle);
      if (nativeLayout) {
        return SizedBox(
          height: rowHeight(row),
          child: CustomMultiChildLayout(
            delegate: _KeycapLayout(density, symbol),
            children: [
              LayoutId(id: _KeyLine.number, child: number),
              if (korean != null) LayoutId(id: _KeyLine.hangul, child: korean),
              if (latin != null) LayoutId(id: _KeyLine.latin, child: latin),
            ],
          ),
        );
      }
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 75),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              number,
              ?korean,
              if (latin != null) latin else SizedBox(height: scaler.scale(12)),
            ],
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var row = 0; row < 4; row++)
            Row(
              children: [
                for (final (digit, hangul, letters)
                    in _keys.skip(row * 3).take(3))
                  Expanded(
                    child: OneUiTappable(
                      key: ValueKey('galaxy-dial-$digit'),
                      shape: const CircleBorder(),
                      pressScale: 1,
                      pressRipple: true,
                      pressRippleRadius: 40,
                      pressedOverlay: theme.isDark
                          ? const Color(0x29FFFFFF)
                          : const Color(0x1A000000),
                      pressDuration: const Duration(milliseconds: 30),
                      releaseDuration: OneUiMotion.fast,
                      pressCurve: Curves.linear,
                      releaseCurve: Curves.linear,
                      onTap: onPressed == null ? null : () => onPressed!(digit),
                      onLongPress: longPressActions[digit],
                      semanticsLabel: semanticLabels[digit] ?? digit,
                      child: ExcludeSemantics(
                        child: _KeycapMotion(
                          enabled:
                              onPressed != null ||
                              longPressActions.containsKey(digit),
                          builder: (scale) =>
                              keycap(row, digit, hangul, letters, scale),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

enum _KeyLine { number, hangul, latin }

// Each dialer label rebounds around its own center, independently of the
// background ripple. The animation finishes even if the key is still held.
class _KeycapMotion extends StatefulWidget {
  const _KeycapMotion({required this.enabled, required this.builder});

  final bool enabled;

  final Widget Function(Animation<double>) builder;

  @override
  State<_KeycapMotion> createState() => _KeycapMotionState();
}

class _KeycapMotionState extends State<_KeycapMotion>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: 1,
  );
  // S25 captures show a 76 px digit reaching 68 px at 90 ms.
  late final _scale = _controller
      .drive(CurveTween(curve: const Cubic(.33, .6, .4, 1)))
      .drive(Tween(begin: .75, end: 1.0));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || OneUiMotion.reduceMotionOf(context)) {
      return widget.builder(const AlwaysStoppedAnimation(1));
    }
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) {
        if (event.buttons == kPrimaryButton) _controller.forward(from: 0);
      },
      child: widget.builder(_scale),
    );
  }
}

/// The dialer centers each text view on a whole physical pixel. The digit
/// baseline moves up when both Korean and Latin letters are present.
class _KeycapLayout extends MultiChildLayoutDelegate {
  _KeycapLayout(this.density, this.symbol);

  final double density;
  final bool symbol;

  @override
  void performLayout(Size size) {
    void place(_KeyLine id, double bottom) {
      final child = layoutChild(id, BoxConstraints.loose(size));
      final advance = child.width * density;
      final viewWidth = advance.ceil();
      final x = ((size.width * density).round() - viewWidth) ~/ 2;
      // Only the Korean keypad's second label has center gravity. Android
      // centers an integer line extent inside the wrap-content TextView.
      final inset = hasChild(_KeyLine.hangul) && id == _KeyLine.latin
          ? (viewWidth ~/ 2) - (advance / 2).floor()
          : 0;
      positionChild(
        id,
        Offset((x + inset) / density, size.height - child.height - bottom),
      );
    }

    final twoLines = hasChild(_KeyLine.hangul);
    final hasLetters = hasChild(_KeyLine.latin);
    // Insets to the bottom of the text boxes, in dp. The S25 has 225 and
    // 226 px rows. A shared bottom inset keeps the two letter lines aligned.
    final numberInset = symbol
        ? 80 / 3
        : twoLines
        ? 29.0
        : hasLetters
        ? 73 / 3
        : 23.0;
    place(_KeyLine.number, numberInset);
    if (twoLines) place(_KeyLine.hangul, 64 / 3);
    if (hasLetters) place(_KeyLine.latin, twoLines ? 25 / 3 : 38 / 3);
  }

  @override
  bool shouldRelayout(_KeycapLayout oldDelegate) =>
      oldDelegate.density != density || oldDelegate.symbol != symbol;
}
