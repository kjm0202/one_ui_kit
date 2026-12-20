import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import 'galaxy_clock_toolbar.dart';
import 'galaxy_screen.dart';

class GalaxyStopwatch extends StatefulWidget {
  const GalaxyStopwatch({super.key});

  @override
  State<GalaxyStopwatch> createState() => _GalaxyStopwatchState();
}

class _GalaxyStopwatchState extends State<GalaxyStopwatch> {
  final _watch = WidgetsBinding.instance.samplingClock.stopwatch();
  final _laps = <Duration>[];

  void _toggle() {
    setState(() {
      if (_watch.isRunning) {
        _watch.stop();
      } else {
        _watch.start();
      }
    });
  }

  void _reset() => setState(() {
    _watch.reset();
    _laps.clear();
  });

  final _menu = GlobalKey();
  int _page = 0;
  final _visiblePage = ValueNotifier(0);

  @override
  void dispose() {
    _visiblePage.dispose();
    super.dispose();
  }

  Duration _lapDuration(int i) =>
      i == 0 ? _laps.first : _laps[i] - _laps[i - 1];

  Future<void> _copy() async {
    final text = [
      '스톱워치 ${_stopwatchLabel(_watch.elapsed)}',
      if (_laps.isNotEmpty) '랩\t구간 기록\t전체 기록',
      for (var i = 0; i < _laps.length; i++)
        '${i + 1}\t${_stopwatchLabel(_lapDuration(i))}\t${_stopwatchLabel(_laps[i])}',
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) showOneUiToast(context: context, message: '기록을 복사했습니다.');
  }

  Future<void> _options() async {
    final settings = await showOneUiDropdownMenuFromKey<bool>(
      context: context,
      anchorKey: _menu,
      profile: OneUiDropdownMenuProfile.clock,
      barrierLabel: '메뉴 닫기',
      items: const [OneUiMenuItem(value: true, label: '설정')],
    );
    if (!mounted || settings != true) return;
    final page = await showOneUiSelectionDialog<int>(
      context: context,
      title: '스톱워치 설정',
      cancelLabel: '취소',
      selectedValue: _page,
      options: const [
        OneUiSelectionOption(value: 0, label: '아날로그 보기'),
        OneUiSelectionOption(value: 1, label: '디지털 보기'),
      ],
    );
    if (mounted && page != null) setState(() => _page = page);
  }

  @override
  Widget build(BuildContext context) {
    final running = _watch.isRunning;
    final theme = OneUiTheme.of(context);
    final ink = theme.colorScheme.onSurface;
    final subtleDots = !theme.isDark && !MediaQuery.highContrastOf(context);
    return _CounterLayout(
      toolbarHeight: 64,
      toolbarTop: 8,
      toolbarEnd: 16.67,
      actions: [
        if (running || _watch.elapsed > Duration.zero || _laps.isNotEmpty)
          OneUiIconButton(
            icon: OneUiIcons.copyOutline,
            tooltip: '기록 복사',
            size: 40,
            onPressed: _copy,
          ),
        OneUiIconButton(
          key: _menu,
          icon: OneUiIcons.moreVert,
          size: 40,
          tooltip: '스톱워치 더보기',
          onPressed: _options,
        ),
      ],
      controls: OneUiClockActions.stopwatch(
        primary: running
            ? '중지'
            : _watch.elapsed == Duration.zero
            ? '시작'
            : '계속',
        onPrimary: _toggle,
        secondary: running
            ? '랩'
            : _watch.elapsed == Duration.zero
            ? '구간 기록'
            : '초기화',
        phase: running
            ? OneUiClockPhase.running
            : _watch.elapsed == Duration.zero
            ? OneUiClockPhase.ready
            : OneUiClockPhase.paused,
        onSecondary: running
            ? () => setState(() => _laps.add(_watch.elapsed))
            : _watch.elapsed == Duration.zero && _laps.isEmpty
            ? null
            : _reset,
      ),
      child: Column(
        children: [
          Expanded(
            child: OneUiTabView(
              selectedIndex: _page,
              transitionDuration: Duration.zero,
              onPageChanged: (index) => _visiblePage.value = index,
              onSelected: (index) => setState(() => _page = index),
              children: [
                for (final analog in [true, false])
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final fillsClockArea = analog || _laps.isEmpty;
                      final top = fillsClockArea
                          ? (_laps.isEmpty ? 23.83 : 7.83)
                          : 0.0;
                      final size = math.min(
                        fillsClockArea ? 274.0 : 154.0,
                        math.max(0, constraints.maxHeight - 96 - top),
                      );
                      return Column(
                        children: [
                          SizedBox(
                            height: size + top,
                            child: Padding(
                              padding: EdgeInsets.only(top: top),
                              child: Center(
                                child: _StopwatchDigits(
                                  watch: _watch,
                                  analog: analog,
                                  lastLap: _laps.lastOrNull,
                                ),
                              ),
                            ),
                          ),
                          if (_laps.isNotEmpty)
                            Expanded(child: _records(context, analog)),
                        ],
                      );
                    },
                  ),
              ],
            ),
          ),
          Transform.translate(
            offset: const Offset(0, 1),
            child: ValueListenableBuilder<int>(
              valueListenable: _visiblePage,
              builder: (context, index, _) => OneUiPageIndicator(
                count: 2,
                currentIndex: index,
                animationDuration: Duration.zero,
                onDotTapped: (index) => setState(() => _page = index),
                spacing: 12,
                dotSize: 7,
                activeDotWidth: 7,
                activeColor: subtleDots
                    ? const Color(0xFF848487)
                    : ink.withValues(alpha: .50),
                inactiveColor: subtleDots
                    ? const Color(0xFFB8B8C2)
                    : ink.withValues(alpha: .22),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _records(BuildContext context, bool analog) {
    final theme = OneUiTheme.of(context);
    final splits = [
      for (var i = 0; i < _laps.length; i++)
        _lapDuration(i).inMilliseconds ~/ 10,
    ];
    final fastest = splits.reduce(math.min);
    final slowest = splits.reduce(math.max);
    final highContrast = MediaQuery.highContrastOf(context);
    final textScale = math.max(
      1.0,
      MediaQuery.textScalerOf(context).scale(14) / 14,
    );
    final fastInk = theme.isDark
        ? const Color(0xFFB3ACFF)
        : highContrast
        ? const Color(0xFF403399)
        : const Color(0xFF5654C3);
    final slowInk = theme.isDark
        ? const Color(0xFFFFA29E)
        : highContrast
        ? const Color(0xFF972826)
        : const Color(0xFFBB4240);
    Widget row(List<String> values, TextStyle style) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Row(
        children: [
          for (final value in values)
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value, style: style),
                ),
              ),
            ),
        ],
      ),
    );
    final style = theme.textTheme.caption.copyWith(
      fontSize: MediaQuery.orientationOf(context) == Orientation.landscape
          ? 12.56
          : 14,
      fontWeight: FontWeight.w400,
      color: theme.colorScheme.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return LayoutBuilder(
      builder: (context, constraints) => Center(
        child: SizedBox(
          width: math.min(248 * textScale, constraints.maxWidth - 20),
          child: Column(
            children: [
              SizedBox(
                height: (constraints.maxHeight - 128).clamp(0, analog ? 8 : 32),
              ),
              SizedBox(
                height: 42,
                child: row(
                  ['랩', '구간 기록', '전체 기록'],
                  style.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const OneUiDivider(),
              Expanded(
                child: ListView.builder(
                  primary: false,
                  padding: EdgeInsets.zero,
                  itemCount: _laps.length,
                  itemBuilder: (context, index) {
                    final i = _laps.length - index - 1;
                    final fast = fastest < slowest && splits[i] == fastest;
                    final slow = fastest < slowest && splits[i] == slowest;
                    final split = _stopwatchLabel(_lapDuration(i));
                    final total = _stopwatchLabel(_laps[i]);
                    final rank = fast
                        ? '최단 구간, '
                        : slow
                        ? '최장 구간, '
                        : '';
                    return Semantics(
                      key: ValueKey('lap-${i + 1}'),
                      label: '랩 ${i + 1}, $rank구간 기록 $split, 전체 기록 $total',
                      excludeSemantics: true,
                      child: SizedBox(
                        height: 28 * textScale,
                        child: row(
                          [galaxyDigits(i + 1), split, total],
                          style.copyWith(
                            color: fast
                                ? fastInk
                                : slow
                                ? slowInk
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _stopwatchLabel(Duration elapsed) =>
    '${galaxyDigits(elapsed.inMinutes)}:${galaxyDigits(elapsed.inSeconds % 60)}.${galaxyDigits(elapsed.inMilliseconds ~/ 10 % 100)}';

Text _digitalStopwatchReadout(BuildContext context, Duration elapsed) {
  final theme = OneUiTheme.of(context);
  const gap = TextStyle(letterSpacing: 1.5);
  TextSpan group(int value) {
    final number = galaxyDigits(value);
    return TextSpan(
      children: [
        TextSpan(text: number.substring(0, number.length - 1)),
        TextSpan(text: number[number.length - 1], style: gap),
      ],
    );
  }

  return Text.rich(
    TextSpan(
      children: [
        group(elapsed.inMinutes),
        const TextSpan(text: ':', style: gap),
        group(elapsed.inSeconds % 60),
        const TextSpan(text: '.', style: gap),
        TextSpan(text: galaxyDigits(elapsed.inMilliseconds ~/ 10 % 100)),
      ],
    ),
    textDirection: TextDirection.ltr,
    style: theme.textTheme.title.copyWith(
      fontFamily: theme.fontFamily == OneUiTypography.defaultFontFamily
          ? OneUiTypography.fixedNumericFontFamily
          : null,
      fontSize: MediaQuery.orientationOf(context) == Orientation.landscape
          ? 43
          : 44,
      fontWeight: FontWeight.w600,
      fontVariations: [
        FontVariation('wght', MediaQuery.boldTextOf(context) ? 700 : 600),
      ],
      height: 1.1,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}

class _StopwatchDigits extends StatefulWidget {
  const _StopwatchDigits({
    required this.watch,
    required this.analog,
    required this.lastLap,
  });
  final bool analog;
  final Duration? lastLap;

  final Stopwatch watch;

  @override
  State<_StopwatchDigits> createState() => _StopwatchDigitsState();
}

class _StopwatchDigitsState extends State<_StopwatchDigits>
    with SingleTickerProviderStateMixin {
  late final _ticker = createTicker((_) => setState(() {}));

  @override
  void initState() {
    super.initState();
    _syncTicker();
  }

  @override
  void didUpdateWidget(_StopwatchDigits oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTicker();
  }

  void _syncTicker() {
    if (widget.watch.isRunning == _ticker.isActive) return;
    if (widget.watch.isRunning) {
      _ticker.start();
    } else {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = widget.watch.elapsed;
    return RepaintBoundary(
      child: widget.analog
          ? OneUiClockDial.stopwatch(
              diameter: 274,
              elapsed: elapsed,
              lastLap: widget.lastLap,
            )
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Transform.translate(
                  offset: const Offset(13 / 6, 1.27),
                  child: _digitalStopwatchReadout(context, elapsed),
                ),
              ),
            ),
    );
  }
}

class GalaxyTimer extends StatefulWidget {
  const GalaxyTimer({super.key});

  @override
  State<GalaxyTimer> createState() => _GalaxyTimerState();
}

class _GalaxyTimerState extends State<GalaxyTimer> {
  final _watch = WidgetsBinding.instance.samplingClock.stopwatch();
  Timer? _ticker;
  Duration _preset = const Duration(hours: 1);
  Duration? _remaining;
  final _menu = GlobalKey();
  bool _showEnd = true;
  final _favorites = [
    for (final minutes in [10, 15, 30]) Duration(minutes: minutes),
  ];

  Duration get _left {
    final elapsed = (_remaining ?? Duration.zero) - _watch.elapsed;
    return elapsed.isNegative ? Duration.zero : elapsed;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleTick();
  }

  void _scheduleTick() {
    _ticker?.cancel();
    if (!_watch.isRunning || !TickerMode.valuesOf(context).enabled) return;
    final left = _left;
    if (left == Duration.zero) {
      // A timer can expire while its tab is hidden. Discard the overrun
      // before adding time or restarting from the completed state.
      _watch
        ..stop()
        ..reset();
      _remaining = Duration.zero;
      return;
    }
    const ms = Duration.microsecondsPerMillisecond;
    final millisecondsLeft = (left.inMicroseconds + ms - 1) ~/ ms;
    final delay = (millisecondsLeft - 1) % Duration.millisecondsPerSecond + 1;
    _ticker = Timer(
      Duration(milliseconds: delay),
      () => setState(_scheduleTick),
    );
  }

  void _setPreset({int? hours, int? minutes, int? seconds}) => setState(() {
    _preset = Duration(
      hours: hours ?? _preset.inHours,
      minutes: minutes ?? _preset.inMinutes % 60,
      seconds: seconds ?? _preset.inSeconds % 60,
    );
  });

  void _toggle() => setState(() {
    if (_watch.isRunning) {
      _remaining = _left;
      _watch.stop();
      _watch.reset();
      _ticker?.cancel();
    } else {
      if (_remaining == null || _left == Duration.zero) {
        _watch.reset();
        _remaining = _preset;
      }
      _watch.start();
      _scheduleTick();
    }
  });

  void _reset() => setState(() {
    _ticker?.cancel();
    _watch.stop();
    _watch.reset();
    _remaining = null;
  });

  Widget _wheel(
    String label,
    int selected,
    int values,
    ValueChanged<int> onSelect,
  ) {
    final theme = OneUiTheme.of(context);
    final contrast = MediaQuery.highContrastOf(context);
    final useSystemDigits =
        theme.fontFamily == OneUiTypography.defaultFontFamily;
    final digitStyle = useSystemDigits
        ? TextStyle(
            fontFamily: OneUiTypography.fixedNumericFontFamily,
            fontFamilyFallback: const [
              OneUiTypography.numericFontFamily,
              ...OneUiTypography.fontFamilyFallback,
            ],
            fontSize: 40,
            fontWeight: FontWeight.w600,
            fontVariations: [
              FontVariation('wght', MediaQuery.boldTextOf(context) ? 700 : 600),
            ],
            height: 1,
          )
        : const TextStyle(
            fontSize: 40,
            letterSpacing: -.33,
            fontWeight: FontWeight.w600,
          );
    return Expanded(
      child: Column(
        children: [
          SizedBox(
            height: 20,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: OneUiTheme.withDeviceContrast(
                    context,
                    theme.textTheme.body.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: contrast
                          ? theme.colorScheme.onSurface
                          : theme.isDark
                          ? const Color(0xFFCCCCCE)
                          : const Color(0xFF4D4D52),
                    ),
                    text: label,
                    opacity: .57,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          SizedBox(
            key: ValueKey('timer-wheel-$label'),
            height: 222,
            child: Transform.translate(
              offset: Offset(0, useSystemDigits ? 1 : -3),
              transformHitTests: false,
              child: Transform.scale(
                scaleX: useSystemDigits ? 1 : 1.055,
                transformHitTests: false,
                child: OneUiWheelPicker(
                  semanticLabel: label,
                  items: List.generate(values, galaxyDigits),
                  initialIndex: selected,
                  height: 222,
                  itemExtent: 74,
                  style: OneUiWheelPickerStyle.flat,
                  selectedTextStyle: digitStyle,
                  unselectedTextStyle: digitStyle.copyWith(
                    color: theme.colorScheme.onSurface.withValues(
                      alpha: MediaQuery.highContrastOf(context) ? .65 : .20,
                    ),
                  ),
                  looping: true,
                  onSelectedItemChanged: onSelect,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _durationLabel(Duration d) => [
    if (d.inHours > 0) '${d.inHours}시간',
    if (d.inMinutes % 60 != 0) '${d.inMinutes % 60}분',
    if (d.inSeconds % 60 != 0) '${d.inSeconds % 60}초',
  ].join(' ');

  Future<void> _options() async {
    final action = await showOneUiDropdownMenuFromKey<String>(
      context: context,
      anchorKey: _menu,
      compact: true,
      barrierLabel: '메뉴 닫기',
      items: [
        OneUiMenuItem(value: 'end', label: _showEnd ? '종료 시간 숨기기' : '종료 시간 표시'),
        if (_remaining == null)
          OneUiMenuItem(
            value: 'add',
            label: '자주 쓰는 시간 추가',
            enabled: _preset > Duration.zero && !_favorites.contains(_preset),
          ),
        if (_remaining == null)
          OneUiMenuItem(
            value: 'delete',
            label: '자주 쓰는 시간 삭제',
            enabled: _favorites.isNotEmpty,
          ),
      ],
    );
    if (!mounted || action == null) return;
    if (action == 'add') {
      setState(() => _favorites.add(_preset));
      return;
    }
    if (action == 'end') {
      setState(() => _showEnd = !_showEnd);
      return;
    }
    final deleted = await showOneUiMultiChoiceDialog<Duration>(
      context: context,
      title: '자주 쓰는 시간 삭제',
      confirmLabel: '삭제',
      cancelLabel: '취소',
      options: [
        for (final value in _favorites)
          OneUiSelectionOption(value: value, label: _durationLabel(value)),
      ],
    );
    if (mounted && deleted != null) {
      setState(() => _favorites.removeWhere(deleted.contains));
    }
  }

  void _addMinute() {
    const extra = Duration(minutes: 1);
    setState(() {
      _preset += extra;
      _remaining = _remaining! + extra;
      _scheduleTick();
    });
  }

  void _restart() {
    setState(() {
      _remaining = _preset;
      _watch
        ..reset()
        ..start();
      _scheduleTick();
    });
  }

  Widget _setup(BuildContext context) {
    final theme = OneUiTheme.of(context);
    // TimerPresetAdapter.setPresetItem replaces timer_preset_item_bg_new.
    // Both add_timer_preset_item_*_layered resources draw the fill twice.
    final layer = theme.isDark
        ? const Color(0x992A2A2A)
        : const Color(0x99FFFFFF);
    final fill = Color.alphaBlend(layer, layer);
    final outline = theme.isDark
        ? const Color(0xFF3A3A3D)
        : const Color(0xFFE4E4E7);
    final selected = theme.isDark
        ? const Color(0xFF8587FE)
        : const Color(0xFF6060E6);
    final dot = DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface,
        shape: BoxShape.circle,
      ),
      child: const SizedBox.square(dimension: 7),
    );
    final separator = ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: 24),
        child: SizedBox(
          width: 34.67,
          child: Center(
            child: Transform.translate(
              offset: const Offset(1 / 6, -7 / 12),
              child: Column(
                key: const ValueKey('timer-time-separator'),
                mainAxisSize: MainAxisSize.min,
                children: [dot, const SizedBox(height: 11.17), dot],
              ),
            ),
          ),
        ),
      ),
    );
    return ListView(
      primary: false,
      padding: const EdgeInsets.only(top: 20, bottom: 12),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 41.33),
          child: Row(
            children: [
              _wheel('시간', _preset.inHours, 24, (v) => _setPreset(hours: v)),
              separator,
              _wheel(
                '분',
                _preset.inMinutes % 60,
                60,
                (v) => _setPreset(minutes: v),
              ),
              separator,
              _wheel(
                '초',
                _preset.inSeconds % 60,
                60,
                (v) => _setPreset(seconds: v),
              ),
            ],
          ),
        ),
        if (_favorites.isNotEmpty) ...[
          const SizedBox(height: 62),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 18,
              runSpacing: 8,
              children: [
                for (final value in _favorites)
                  OneUiTappable(
                    semanticsLabel: _durationLabel(value),
                    semanticsSelected: _preset == value,
                    borderRadius: BorderRadius.circular(26),
                    onTap: () => setState(() => _preset = value),
                    child: Container(
                      width: 92,
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: fill,
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: _preset == value ? selected : outline,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x11000000),
                            blurRadius: 2.5,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${galaxyDigits(value.inHours)}:${galaxyDigits(value.inMinutes % 60)}:${galaxyDigits(value.inSeconds % 60)}',
                          style: theme.textTheme.labelMedium.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _countdown(BuildContext context, Duration left) {
    const second = Duration.microsecondsPerSecond;
    final seconds = (left.inMicroseconds + second - 1) ~/ second;
    final end = WidgetsBinding.instance.samplingClock.now().add(left);
    final theme = OneUiTheme.of(context);
    final small = theme.textTheme.body.copyWith(
      fontSize: 17,
      fontWeight: FontWeight.w400,
    );
    final screen = MediaQuery.sizeOf(context);
    // timer_common_hms_textview_time_textsize_fragment and landscape variants.
    final double digitSize = screen.width <= screen.height
        ? 42
        : switch (screen.shortestSide) {
            < 512 => 40,
            < 585 => 50,
            < 682 => 53,
            _ => 50,
          };
    final colon = TextSpan(
      text: ':',
      style: TextStyle(
        fontFamily: theme.fontFamily,
        fontWeight: FontWeight.w400,
      ),
    );
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.only(top: 24),
        child: OneUiClockDial.timer(
          progress: (left.inMicroseconds / _preset.inMicroseconds).clamp(0, 1),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_durationLabel(_preset), style: small),
              const SizedBox(height: 6),
              Text.rich(
                TextSpan(
                  children: [
                    if (seconds >= 3600) ...[
                      TextSpan(text: '${seconds ~/ 3600}'),
                      colon,
                    ],
                    TextSpan(
                      text: seconds >= 3600
                          ? galaxyDigits(seconds ~/ 60 % 60)
                          : '${seconds ~/ 60}',
                    ),
                    colon,
                    TextSpan(text: galaxyDigits(seconds % 60)),
                  ],
                ),
                style: TextStyle(
                  fontSize: digitSize,
                  fontWeight: FontWeight.w600,
                  fontFamily:
                      theme.fontFamily == OneUiTypography.defaultFontFamily
                      ? OneUiTypography.numericFontFamily
                      : null,
                ),
              ),
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 26),
                child: _showEnd && _watch.isRunning
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const OneUiIcon(OneUiIcons.notifications, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            '${galaxyDigits(end.hour)}:${galaxyDigits(end.minute)}',
                            style: small,
                          ),
                        ],
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final left = _left;
    final setup = _remaining == null;
    final running = _watch.isRunning;
    final metrics = OneUiAppBarMetrics.of(context);
    // TimerFragmentHelper: preset creation stays in overflow in setup.
    // Running timers add refresh and plus. This single-timer demo keeps
    // its one-minute action on the latter.
    return _CounterLayout(
      toolbarHeight: metrics.toolbarHeight + metrics.topPadding,
      toolbarTop: metrics.topPadding,
      toolbarEnd: 16,
      actions: [
        for (final action in clockToolbarActions(
          context,
          onRestart: setup ? null : _restart,
          finished: left == Duration.zero,
          addLabel: '1분 추가',
          onAdd: !setup && _preset.inMinutes < 24 * 60 - 1 ? _addMinute : null,
          moreLabel: '타이머 더보기',
          moreKey: _menu,
          onMore: _options,
        ))
          SizedBox.fromSize(size: action.preferredSize, child: action),
      ],
      controls: Padding(
        padding: const EdgeInsets.only(bottom: 1),
        child: OneUiClockActions.timer(
          primary: running ? '일시정지' : (left > Duration.zero ? '계속' : '시작'),
          onPrimary: _preset == Duration.zero ? null : _toggle,
          secondary: setup
              ? null
              : running
              ? '취소'
              : '초기화',
          phase: setup
              ? OneUiClockPhase.ready
              : running
              ? OneUiClockPhase.running
              : OneUiClockPhase.paused,
          onSecondary: setup ? null : _reset,
        ),
      ),
      child: AnimatedSwitcher(
        duration: OneUiMotion.resolveDuration(context, OneUiMotion.normal),
        switchInCurve: OneUiMotion.standard,
        layoutBuilder: (current, previous) => Stack(
          fit: StackFit.expand,
          children: [
            for (final old in previous) IgnorePointer(child: old),
            ?current,
          ],
        ),
        child: setup ? _setup(context) : _countdown(context, left),
      ),
    );
  }
}

class _CounterLayout extends StatelessWidget {
  const _CounterLayout({
    required this.actions,
    required this.toolbarHeight,
    required this.toolbarTop,
    required this.toolbarEnd,
    required this.controls,
    required this.child,
  });

  final List<Widget> actions;
  final double toolbarHeight;
  final double toolbarTop;
  final double toolbarEnd;
  final Widget controls;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const minimumHeight = 510.0;
      final needsScrolling = constraints.maxHeight < minimumHeight;
      final height = math.max(minimumHeight, constraints.maxHeight);
      final content = SizedBox(
        height: height,
        child: Column(
          children: [
            SizedBox(
              height: toolbarHeight,
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  top: toolbarTop,
                  end: toolbarEnd,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: actions,
                ),
              ),
            ),
            Expanded(child: child),
            controls,
            const SizedBox(height: 16),
          ],
        ),
      );
      return SingleChildScrollView(
        primary: false,
        physics: needsScrolling ? null : const NeverScrollableScrollPhysics(),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: content,
          ),
        ),
      );
    },
  );
}
