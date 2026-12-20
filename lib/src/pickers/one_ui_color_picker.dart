import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/icons.dart';
import '../overlays/dialog_actions.dart';
import 'picker_dialog.dart';

/// The two color selection surfaces in the One UI color picker.
enum OneUiColorPickerMode {
  /// Grid of preset colors for quick selection.
  swatches,

  /// Continuous hue and HSV controls for choosing a custom color.
  spectrum,
}

enum _ColorControl { spectrum, brightness }

const _landscapeWidth = 600.0;

/// Selects an RGB color using a swatch grid or an HSV spectrum.
class OneUiColorPicker extends StatefulWidget {
  /// Creates an embedded color picker. Use [onColorChanged] for live preview,
  /// [onApply] to commit the draft, or [showOneUiColorPicker] to present it
  /// on a route.
  const OneUiColorPicker({
    super.key,
    required this.initialColor,
    this.onColorChanged,
    this.onApply,
    this.onCancel,
    this.initialMode = OneUiColorPickerMode.swatches,
    this.recentColors = const [],
    this.onEyedropperPressed,
    this.showEyedropper = true,
    this.showActions = true,
    this.cancelLabel = 'Cancel',
    this.applyLabel = 'Apply',
  });

  /// Color used to seed the picker and display the original-color preview. A
  /// new value can reset the draft.
  final Color initialColor;

  /// Reports swatch and spectrum changes before the user applies the draft.
  final ValueChanged<Color>? onColorChanged;

  /// Reports the current color when the user activates the apply button.
  final ValueChanged<Color>? onApply;

  /// Handles the cancel action. The containing page or dialog decides what to
  /// close.
  final VoidCallback? onCancel;

  /// Mode shown on first build. Subsequent changes switch the visible mode.
  final OneUiColorPickerMode initialMode;

  /// Caller-provided recent choices, with six slots or seven on landscape phones.
  /// When shown, the eyedropper takes the final slot.
  final List<Color> recentColors;

  /// Runs the host's color sampling flow. To apply the sampled color to the
  /// picker, supply it through [initialColor].
  final VoidCallback? onEyedropperPressed;

  /// Whether the eyedropper is visible. Without a callback it is disabled.
  final bool showEyedropper;

  /// Shows the apply and cancel buttons below the color editor.
  final bool showActions;

  /// Text for the cancel action.
  final String cancelLabel;

  /// Text for the action that commits the current color.
  final String applyLabel;

  @override
  State<OneUiColorPicker> createState() => _OneUiColorPickerState();
}

class _OneUiColorPickerState extends State<OneUiColorPicker> {
  late HSVColor _hsv = HSVColor.fromColor(widget.initialColor);
  late OneUiColorPickerMode _mode = widget.initialMode;
  late Color _color = widget.initialColor;
  ({_ColorControl control, HSVColor hsv, Color color, Offset offset})? _drag;

  // Official SeslColorSwatchView.H, transposed to row-major order.
  static const _columns = 11;
  static const _rows = 10;
  // dart format off
  static const _rgb = <int>[
    0xFFFFFF, 0xFFA8A8, 0xFFD4A8, 0xFFFFA8, 0xA8FFA8, 0xA8FFCB, 0xA8FFFF, 0xA8D4FF, 0xA8A8FF, 0xCBA8FF, 0xFFA8FF,
    0xCCCCCC, 0xFF6B6B, 0xFFB56B, 0xFFFF66, 0x66FF66, 0x66FFA3, 0x66FFFF, 0x6BB5FF, 0x6B6BFF, 0xA66BFF, 0xFF66FF,
    0xB3B3B3, 0xFF3D3D, 0xFF9C38, 0xFFFF38, 0x38FF38, 0x38FF88, 0x3DFFFF, 0x389CFF, 0x3838FF, 0x8838FF, 0xFF38FF,
    0x999999, 0xFF1414, 0xFF880F, 0xFFFF00, 0x0AFF0A, 0x0FFF6F, 0x0AFFFF, 0x148AFF, 0x0A0AFF, 0x6F0FFF, 0xFF0FFF,
    0x828282, 0xFF0000, 0xFF8000, 0xFAFC00, 0x00FF00, 0x00FF66, 0x00FFFF, 0x0080FF, 0x0000FF, 0x6600FF, 0xFF00FF,
    0x666666, 0xFA0000, 0xFA7D00, 0xFAFA00, 0x00FA00, 0x00F562, 0x00F5F5, 0x007DFA, 0x0000FA, 0x6400FA, 0xFA00FA,
    0x4D4D4D, 0xDB0000, 0xDB6E00, 0xDBDB00, 0x00DB00, 0x00DB58, 0x00DBDB, 0x006EDB, 0x0000DB, 0x5800DB, 0xDB00DB,
    0x333333, 0xA80000, 0xA85400, 0xA3A300, 0x00A300, 0x00A341, 0x00A3A3, 0x0054A8, 0x0000A8, 0x4300A8, 0xA800A8,
    0x1A1A1A, 0x5C0000, 0x5C2E00, 0x5C5C00, 0x005C00, 0x005C25, 0x005C5C, 0x003161, 0x000061, 0x25005C, 0x610061,
    0x000000, 0x330000, 0x331A00, 0x333300, 0x003300, 0x003314, 0x003333, 0x001A33, 0x000033, 0x140033, 0x330033,
  ];
  // dart format on
  static final _swatches = [for (final rgb in _rgb) Color(0xFF000000 | rgb)];

  void _select(Color color) {
    _drag = null;
    _setColor(HSVColor.fromColor(color), color);
  }

  void _setColor(HSVColor hsv, [Color? exact]) {
    final color = exact ?? hsv.toColor();
    if (hsv == _hsv && color == _color) return;
    final changed = color != _color;
    setState(() {
      _hsv = hsv;
      _color = color;
    });
    if (changed) widget.onColorChanged?.call(color);
  }

  void _startDrag(_ColorControl control, Offset offset) {
    _drag ??= (control: control, hsv: _hsv, color: _color, offset: offset);
  }

  void _updateDrag(
    _ColorControl control,
    Offset position,
    ValueChanged<Offset> update,
  ) {
    final drag = _drag;
    if (drag != null && drag.control == control) update(position + drag.offset);
  }

  void _endDrag(_ColorControl control, {bool cancelled = false}) {
    final drag = _drag;
    if (drag == null || drag.control != control) return;
    _drag = null;
    if (cancelled) _setColor(drag.hsv, drag.color);
  }

  @override
  void didUpdateWidget(covariant OneUiColorPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Echoing onColorChanged must preserve an active drag and hue at black.
    if (widget.initialColor != oldWidget.initialColor &&
        widget.initialColor != _color) {
      _drag = null;
      _color = widget.initialColor;
      _hsv = HSVColor.fromColor(_color);
    }
    if (widget.initialMode != oldWidget.initialMode) {
      _drag = null;
      _mode = widget.initialMode;
    }
  }

  static String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  // SeslColorSwatchView.a checks exact RGB regardless of opacity.
  int get _selectedSwatch => _rgb.indexOf(_color.toARGB32() & 0xffffff);

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    // sesl_color_picker_oneui_3_used_color_group has a smaller land variant.
    final screen = MediaQuery.sizeOf(context);
    final phoneLandscape =
        screen.width > screen.height && screen.shortestSide < 600;
    final recentSize = phoneLandscape ? 36.0 : 40.0;
    final recentCount =
        (phoneLandscape ? 7 : 6) - (widget.showEyedropper ? 1 : 0);
    final stroke = theme.isDark
        ? const Color(0x26FCFCFF)
        : const Color(0x1A17171A);
    final pixel = 1 / MediaQuery.devicePixelRatioOf(context);
    final duration = OneUiMotion.resolveDuration(context, OneUiMotion.normal);
    final base = theme.textTheme.body.copyWith(color: colors.onSurface);
    final fill = pickerSurface(colors);
    final actions =
        widget.showActions &&
        (widget.onApply != null || widget.onCancel != null);
    final spacing = AlertSpacing.forWindow(screen);
    final selection = _mode == OneUiColorPickerMode.swatches
        ? _buildSwatches(context)
        : _buildSpectrum(context);
    final tabs = _modeTabs(theme, base, duration);
    final preview = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 42),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: Center(
              child: SizedBox(
                key: const ValueKey('one-ui-color-preview'),
                width: 56 - pixel,
                height: 36,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    for (final original in [true, false])
                      PositionedDirectional(
                        start: original ? 0 : null,
                        end: original ? null : 0,
                        top: 0,
                        bottom: 0,
                        width: 28,
                        child: _previewHalf(original, stroke),
                      ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(
            width: phoneLandscape
                ? 18
                : screen.shortestSide >= 360
                ? 8
                : 1,
          ),
          Expanded(flex: 88, child: _readout('Hex', _hex(_color), colors)),
          Expanded(
            flex: 60,
            child: _readout('Red', (_color.r * 255).round().toString(), colors),
          ),
          Expanded(
            flex: 52,
            child: _readout(
              'Green',
              (_color.g * 255).round().toString(),
              colors,
            ),
          ),
          Expanded(
            flex: 60,
            child: _readout(
              'Blue',
              (_color.b * 255).round().toString(),
              colors,
            ),
          ),
        ],
      ),
    );
    final recent = Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < recentCount; i++)
            Flexible(
              child: Semantics(
                button: i < widget.recentColors.length,
                label: i < widget.recentColors.length
                    ? 'Recent color ${_hex(widget.recentColors[i])}'
                    : 'Empty recent color',
                child: GestureDetector(
                  key: ValueKey('one-ui-recent-$i'),
                  onTap: i < widget.recentColors.length
                      ? () => _select(widget.recentColors[i])
                      : null,
                  child: Container(
                    width: recentSize,
                    height: recentSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i < widget.recentColors.length
                          ? widget.recentColors[i]
                          : stroke,
                      border: Border.all(color: stroke),
                    ),
                  ),
                ),
              ),
            ),
          if (widget.showEyedropper)
            Flexible(
              child: Semantics(
                button: true,
                enabled: widget.onEyedropperPressed != null,
                label: 'Eyedropper',
                child: GestureDetector(
                  onTap: widget.onEyedropperPressed,
                  child: Container(
                    width: recentSize,
                    height: recentSize,
                    color: const Color(0x00000000),
                    alignment: Alignment.center,
                    child: OneUiIcon(
                      OneUiIcons.eyeDropper,
                      size: 24,
                      color: widget.onEyedropperPressed == null
                          ? colors.onSurfaceVariant
                          : null,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    final Widget editor;
    if (phoneLandscape) {
      // layout-land uses a HorizontalScrollView around the 600dp editor.
      // The AlertDialog buttons belong to a separate, non-scrolling panel.
      editor = _landscapeEditor(
        context,
        tabs: tabs,
        selection: selection,
        preview: preview,
        recent: recent,
      );
    } else {
      final tablet = screen.shortestSide >= 600;
      final planes = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          selection,
          if (_mode == OneUiColorPickerMode.spectrum)
            _brightnessControl(landscape: false),
        ],
      );
      final divider = SizedBox(
        height: 36,
        child: Center(
          child: CustomPaint(
            size: const Size(double.infinity, 1.5),
            painter: _PickerDividerPainter(
              theme.isDark ? const Color(0xFF636368) : const Color(0xFFCCCCCE),
            ),
          ),
        ),
      );
      // layout-sw600dp outranks layout-land. The 320dp inner view can
      // still display a centered 292dp plane through its negative margins.
      editor = Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: tablet ? 320 : double.infinity),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: tabs,
                ),
                if (duration == Duration.zero)
                  planes
                else
                  AnimatedSize(
                    duration: duration,
                    curve: OneUiMotion.standard,
                    alignment: Alignment.topCenter,
                    child: planes,
                  ),
                const SizedBox(height: 20),
                if (tablet)
                  Center(child: SizedBox(width: 292, child: preview))
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: preview,
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [divider, recent],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: phoneLandscape ? _landscapeWidth : 412,
      ),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: fill,
          shape: const OneUiSquircleBorder(
            borderRadius: OneUiRadius.dialogBorder,
            smoothing: .4,
          ),
        ),
        child: DefaultTextStyle(
          style: base,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              editor,
              if (actions)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    0,
                    24,
                    spacing.actionsBottom,
                  ),
                  child: DialogActions(
                    actions: [
                      OneUiDialogAction(
                        label: widget.cancelLabel,
                        onPressed: widget.onCancel,
                      ),
                      OneUiDialogAction(
                        label: widget.applyLabel,
                        onPressed: widget.onApply == null
                            ? null
                            : () => widget.onApply!(_color),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _landscapeEditor(
    BuildContext context, {
    required Widget tabs,
    required Widget selection,
    required Widget preview,
    required Widget recent,
  }) {
    final padding = MediaQuery.sizeOf(context).shortestSide >= 360
        ? 24.0
        : 30.0;
    final body = SizedBox(
      width: _landscapeWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(padding, 6, padding, 0),
            child: tabs,
          ),
          Padding(
            padding: EdgeInsetsDirectional.only(start: padding - 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 238, child: selection),
                SizedBox(
                  width: 338,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 216),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        // SeslColorPicker's tab listener sets the brightness
                        // container to INVISIBLE in swatch mode, not GONE.
                        Visibility(
                          visible: _mode == OneUiColorPickerMode.spectrum,
                          maintainSize: true,
                          maintainAnimation: true,
                          maintainState: true,
                          child: _brightnessControl(landscape: true),
                        ),
                        const SizedBox(height: 15),
                        preview,
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 19),
                          child: recent,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth >= _landscapeWidth
          ? Center(child: body)
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: body,
            ),
    );
  }

  Widget _previewHalf(bool original, Color stroke) {
    const corner = Radius.circular(8);
    final radius = original
        ? const BorderRadiusDirectional.horizontal(start: corner)
        : const BorderRadiusDirectional.horizontal(end: corner);
    return ClipRRect(
      borderRadius: radius,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: stroke),
        ),
        child: ColoredBox(color: original ? widget.initialColor : _color),
      ),
    );
  }

  Widget _modeTabs(OneUiThemeData theme, TextStyle base, Duration duration) {
    final colors = theme.colorScheme;
    // The two labels occupy the same width as the moving highlight.
    // Keep the full half of the row tappable even inside the visual gap.
    const fraction = .44;
    AlignmentDirectional alignment(OneUiColorPickerMode mode) =>
        mode == OneUiColorPickerMode.swatches
        ? AlignmentDirectional.centerStart
        : AlignmentDirectional.centerEnd;
    Widget tab(OneUiColorPickerMode mode) => Expanded(
      child: Semantics(
        button: true,
        selected: _mode == mode,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() {
            _drag = null;
            _mode = mode;
          }),
          child: Align(
            alignment: alignment(mode),
            child: FractionallySizedBox(
              widthFactor: 2 * fraction,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    mode == OneUiColorPickerMode.swatches
                        ? 'Swatches'
                        : 'Spectrum',
                    style: base.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _mode == mode
                          ? colors.onSurface
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: SizedBox(
        // The SESL tab row extends beyond the visible 44dp highlight.
        height: 56,
        child: Stack(
          children: [
            AnimatedAlign(
              duration: duration,
              curve: OneUiMotion.standard,
              alignment: alignment(_mode),
              child: FractionallySizedBox(
                widthFactor: fraction,
                heightFactor: 44 / 56,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0x3B848487),
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (final mode in OneUiColorPickerMode.values) tab(mode),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _readout(String label, String value, OneUiColorScheme colors) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 16 / 12,
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, height: 20 / 14),
            ),
          ),
        ],
      );

  // Android selects the base, sw360dp, sw384dp-port, sw411dp-port,
  // sw475dp-port, sw600dp or landscape resources by smallest width.
  Size _surfaceSize(BuildContext context, {required bool spectrum}) {
    final screen = MediaQuery.sizeOf(context);
    final sw = screen.shortestSide;
    if (screen.width > screen.height && sw < 600) {
      return spectrum
          ? Size(218 - 24, (sw >= 360 ? 200.0 : 190.0) - 12)
          : Size(194, sw >= 360 ? 188 : 190);
    }
    if (!spectrum) return Size(sw >= 360 ? 292 : 265, 277);
    // Despite the dimension names, SeslColorSpectrumView constructs
    // Rect(left, top, widthResource, heightResource). Its shader and hit
    // mapping both use Rect.width() and Rect.height().
    final (left, right) = switch (sw) {
      >= 475 => (54, 345),
      >= 411 => (49, 340),
      >= 384 => (36, 328),
      >= 360 => (24, 316),
      _ => (24, 289),
    };
    return Size((right - left).toDouble(), 264 - 16);
  }

  Widget _buildSwatches(BuildContext context) {
    final surface = _surfaceSize(context, spectrum: false);
    final selected = _selectedSwatch;
    final screen = MediaQuery.sizeOf(context);
    final sw = screen.shortestSide;
    final landscape = screen.width > screen.height && sw < 600;
    final density = MediaQuery.devicePixelRatioOf(context);
    // sesl_swatch_rect_starting/top + 4.5 physical pixels in onDraw.
    final top = (landscape ? 11 : 15) + 4.5 / density;
    final dx =
        (landscape
            ? 1.0
            : sw >= 475
            ? -2.0
            : sw >= 411
            ? -1.5
            : -1.0) +
        4.5 / density;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        sw >= 600 ? 0 : 12,
        top,
        sw >= 600 ? 0 : 12,
        math.max(0, (landscape ? 212 : 307) - surface.height - top),
      ),
      child: Transform.translate(
        offset: Offset(dx, 0),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: surface.width),
            child: AspectRatio(
              aspectRatio: surface.aspectRatio,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth / _columns;
                  final h = constraints.maxHeight / _rows;
                  // SeslColorSwatchView.b stores each expanded edge in an
                  // integer Rect. The origin already includes a 4.5px offset.
                  double edge(double value) =>
                      ((value * density + 4.5).floor() - 4.5) / density;
                  final x = selected % _columns, y = selected ~/ _columns;
                  final marker = Rect.fromLTRB(
                    edge((x - .05) * w),
                    edge((y - .05) * h),
                    edge((x + 1.05) * w),
                    edge((y + 1.05) * h),
                  );
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Column(
                          children: [
                            for (var row = 0; row < _rows; row++)
                              Expanded(
                                child: Row(
                                  // Canvas coordinates in SeslColorSwatchView
                                  // are physical even in an RTL dialog.
                                  textDirection: TextDirection.ltr,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    for (var col = 0; col < _columns; col++)
                                      Expanded(
                                        child: Semantics(
                                          button: true,
                                          selected:
                                              selected == row * _columns + col,
                                          label: _hex(
                                            _swatches[row * _columns + col],
                                          ),
                                          child: GestureDetector(
                                            key: ValueKey(
                                              'one-ui-swatch-${row * _columns + col}',
                                            ),
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () => _select(
                                              _swatches[row * _columns + col],
                                            ),
                                            child: ColoredBox(
                                              color:
                                                  _swatches[row * _columns +
                                                      col],
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: const Color(0xFFD1D0D0),
                                width:
                                    .25 /
                                    MediaQuery.devicePixelRatioOf(context),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (selected >= 0)
                        Positioned.fromRect(
                          key: const ValueKey('one-ui-swatch-selection'),
                          rect: marker,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: _swatches[selected],
                                border: y < 8
                                    ? null
                                    : Border.all(
                                        color: const Color(0x4DFFFFFF),
                                        width: .5,
                                      ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0x66000000),
                                    blurRadius: 10 / density,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSpectrum(BuildContext context) {
    final plane = _surfaceSize(context, spectrum: true);
    final screen = MediaQuery.sizeOf(context);
    final landscape = screen.width > screen.height && screen.shortestSide < 600;
    final radius = landscape ? 9.5 : 12.0;
    final density = MediaQuery.devicePixelRatioOf(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(height: landscape ? 12 : 16),
        Transform.translate(
          offset: Offset(
            landscape
                ? 2
                : screen.shortestSide >= 411
                ? -.5
                : 0,
            0,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: plane.width),
            child: AspectRatio(
              aspectRatio: plane.aspectRatio,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const control = _ColorControl.spectrum;
                  final size = constraints.biggest;
                  bool hitsMarker(Offset position) =>
                      (position - _spectrumPoint(size, _hsv)).distance <=
                      math.min(radius + 2, size.shortestSide / 2);
                  void update(Offset p) {
                    if (size.isEmpty) return;
                    _setColor(
                      _hsv
                          .withHue((p.dx / size.width).clamp(0.0, 1.0) * 350)
                          .withSaturation((p.dy / size.height).clamp(0.0, 1.0)),
                    );
                  }

                  return Semantics(
                    label: 'Hue and saturation',
                    value: _hex(_color),
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerCancel: (_) =>
                          _endDrag(control, cancelled: true),
                      child: GestureDetector(
                        key: const ValueKey('one-ui-spectrum'),
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (details) {
                          if ((_drag == null || _drag?.control == control) &&
                              !hitsMarker(details.localPosition)) {
                            update(details.localPosition);
                          }
                        },
                        onPanDown: (details) {
                          final position = details.localPosition;
                          _startDrag(
                            control,
                            hitsMarker(position)
                                ? _spectrumPoint(size, _hsv) - position
                                : Offset.zero,
                          );
                        },
                        onPanStart: (d) =>
                            _updateDrag(control, d.localPosition, update),
                        onPanUpdate: (d) =>
                            _updateDrag(control, d.localPosition, update),
                        onPanEnd: (_) => _endDrag(control),
                        onPanCancel: () => _endDrag(control, cancelled: true),
                        child: CustomPaint(
                          painter: _SpectrumPainter(
                            _hsv,
                            radius,
                            math.max(1, (density * .25).round()) / density,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        SizedBox(height: landscape ? 212 - 12 - plane.height : 23),
      ],
    );
  }

  Widget _brightnessControl({required bool landscape}) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: landscape
            ? 338
            : _surfaceSize(context, spectrum: false).width,
      ),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: landscape ? 30 : 40,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const control = _ColorControl.brightness;
                  final size = constraints.biggest;
                  final rail = _brightnessRail(size);
                  bool hitsMarker(Offset position) =>
                      (position - _brightnessThumb(size, _hsv)).distance <= 10;
                  void update(Offset position) {
                    if (rail.width <= 0) return;
                    _setColor(
                      _hsv.withValue(
                        ((position.dx - rail.left) / rail.width).clamp(
                          0.0,
                          1.0,
                        ),
                      ),
                    );
                  }

                  return Semantics(
                    slider: true,
                    label: 'Brightness',
                    value: '${(_hsv.value * 100).round()}%',
                    increasedValue:
                        '${(math.min(1.0, _hsv.value + .05) * 100).round()}%',
                    decreasedValue:
                        '${(math.max(0.0, _hsv.value - .05) * 100).round()}%',
                    onIncrease: () => _setColor(
                      _hsv.withValue(math.min(1.0, _hsv.value + .05)),
                    ),
                    onDecrease: () => _setColor(
                      _hsv.withValue(math.max(0.0, _hsv.value - .05)),
                    ),
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerCancel: (_) =>
                          _endDrag(control, cancelled: true),
                      child: GestureDetector(
                        key: const ValueKey('one-ui-brightness'),
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (details) {
                          if ((_drag == null || _drag?.control == control) &&
                              !hitsMarker(details.localPosition)) {
                            update(details.localPosition);
                          }
                        },
                        onHorizontalDragDown: (details) {
                          final position = details.localPosition;
                          _startDrag(
                            control,
                            hitsMarker(position)
                                ? _brightnessThumb(size, _hsv) - position
                                : Offset.zero,
                          );
                        },
                        onHorizontalDragStart: (d) =>
                            _updateDrag(control, d.localPosition, update),
                        onHorizontalDragUpdate: (d) =>
                            _updateDrag(control, d.localPosition, update),
                        onHorizontalDragEnd: (_) => _endDrag(control),
                        onHorizontalDragCancel: () =>
                            _endDrag(control, cancelled: true),
                        child: CustomPaint(painter: _BrightnessPainter(_hsv)),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          SizedBox(width: landscape ? 20 : 16),
          // The percentage is a separate wrap_content group in the
          // 338dp landscape column. Leave room for an enlarged readout.
          ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: 52,
              maxWidth: landscape ? 169 : 52,
            ),
            child: Text(
              '${(_hsv.value * 100).round()} %',
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}

// SeslColorSpectrumView uses 350 for both touch and cursor coordinates.
Offset _spectrumPoint(Size size, HSVColor hsv) => Offset(
  math.min(1.0, hsv.hue / 350) * size.width,
  hsv.saturation * size.height,
);

Rect _brightnessRail(Size size) {
  final inset = math.min(10.0, size.width / 4);
  return Rect.fromLTWH(inset, size.height / 2 - 10, size.width - 2 * inset, 20);
}

Offset _brightnessThumb(Size size, HSVColor hsv) {
  final rail = _brightnessRail(size);
  return Offset(rail.left + rail.width * hsv.value, rail.center.dy);
}

class _SpectrumPainter extends CustomPainter {
  const _SpectrumPainter(this.hsv, this.innerRadius, this.stroke);
  final double innerRadius, stroke;
  final HSVColor hsv;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(rect, const Radius.circular(4));
    canvas.save();
    canvas.clipRRect(shape);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFFFF0000),
            Color(0xFFFFFF00),
            Color(0xFF00FF00),
            Color(0xFF00FFFF),
            Color(0xFF0000FF),
            Color(0xFFFF00FF),
            Color(0xFFFF0000),
          ],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0x00FFFFFF)],
        ).createShader(rect),
    );
    canvas.restore();
    canvas.drawRRect(
      shape,
      Paint()
        ..color = const Color(0xFFD6D6D6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    final center = _spectrumPoint(size, hsv);
    final radius = math.min(innerRadius + 1, size.shortestSide / 2);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = hsv.value == 0
            ? const Color(0xFFFFFFFF)
            : hsv.toColor().withValues(alpha: 1),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_SpectrumPainter oldDelegate) =>
      hsv != oldDelegate.hsv ||
      innerRadius != oldDelegate.innerRadius ||
      stroke != oldDelegate.stroke;
}

class _BrightnessPainter extends CustomPainter {
  const _BrightnessPainter(this.hsv);
  final HSVColor hsv;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final track = Rect.fromLTWH(0, size.height / 2 - 10, size.width, 20);
    final rail = _brightnessRail(size);
    canvas.drawRRect(
      RRect.fromRectAndRadius(track, const Radius.circular(10)),
      Paint()
        ..shader = LinearGradient(
          colors: [const Color(0xFF000000), hsv.withValue(1).toColor()],
        ).createShader(rail.width > 0 ? rail : track),
    );
    final center = _brightnessThumb(size, hsv);
    canvas.drawCircle(center, 7, Paint()..color = const Color(0xFFFCFCFF));
    canvas.drawCircle(
      center,
      7.5,
      Paint()
        ..color = const Color(0x33000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_BrightnessPainter oldDelegate) => hsv != oldDelegate.hsv;
}

class _PickerDividerPainter extends CustomPainter {
  const _PickerDividerPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var x = 0.0; x < size.width; x += 4.5) {
      canvas.drawRect(
        Rect.fromLTWH(x, 0, math.min(1.5, size.width - x), size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_PickerDividerPainter oldDelegate) =>
      color != oldDelegate.color;
}

/// Opens a bottom-aligned color picker and returns the color on Apply.
///
/// The dialog shows six recent colors on portrait phones. Providing
/// [onEyedropperPressed] replaces the last slot with the eyedropper unless
/// [showEyedropper] overrides this behavior. Dismissal returns null.
Future<Color?> showOneUiColorPicker({
  required BuildContext context,
  required Color initialColor,
  OneUiColorPickerMode initialMode = OneUiColorPickerMode.swatches,
  List<Color> recentColors = const [],
  VoidCallback? onEyedropperPressed,
  bool? showEyedropper,
  bool barrierDismissible = true,
}) {
  return showPickerDialog<Color>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Dismiss color picker',
    landscapePhoneWidth: _landscapeWidth,
    builder: (context) => OneUiColorPicker(
      initialColor: initialColor,
      initialMode: initialMode,
      recentColors: recentColors,
      onEyedropperPressed: onEyedropperPressed,
      showEyedropper: showEyedropper ?? onEyedropperPressed != null,
      onCancel: () => Navigator.of(context).pop(),
      onApply: (color) => Navigator.of(context).pop(color),
    ),
  );
}
