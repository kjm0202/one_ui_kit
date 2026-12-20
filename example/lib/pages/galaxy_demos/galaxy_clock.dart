import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import 'galaxy_clock_toolbar.dart';
import 'galaxy_counters.dart';
import 'galaxy_screen.dart';
import 'galaxy_world_clock.dart';

const _defaultCues = (
  sound: true,
  ringtone: 'Telephone Bell',
  pattern: 'Basic call',
  skipHolidays: false,
);

typedef _Alarm = ({
  ({bool sound, String ringtone, String pattern, bool skipHolidays}) cues,
  String title,
  OneUiTimeOfDay time,
  DateTime? date,
  Set<int> repeat,
  bool enabled,
  bool vibrate,
});

class GalaxyClockDemo extends StatefulWidget {
  const GalaxyClockDemo({super.key});

  @override
  State<GalaxyClockDemo> createState() => _GalaxyClockDemoState();
}

class _GalaxyClockDemoState extends State<GalaxyClockDemo> {
  int _tab = 0;
  // Insertion order is also the user's custom order. Sorting is a view
  // operation so editing a time cannot move a row in the custom list.
  _AlarmOrder _order = _AlarmOrder.time;
  int _nextId = 5;
  final Map<int, _Alarm> _alarms = {
    0: (
      title: '기상',
      time: const OneUiTimeOfDay(hour: 7, minute: 0),
      date: null,
      repeat: const {0, 1, 2, 3, 4},
      enabled: true,
      cues: _defaultCues,
      vibrate: true,
    ),
    1: (
      title: '점심 산책',
      time: const OneUiTimeOfDay(hour: 12, minute: 30),
      date: null,
      repeat: const {},
      enabled: false,
      cues: _defaultCues,
      vibrate: false,
    ),
    2: (
      title: '스트레칭',
      time: const OneUiTimeOfDay(hour: 15, minute: 20),
      date: null,
      repeat: const {},
      enabled: false,
      cues: _defaultCues,
      vibrate: true,
    ),
    3: (
      title: '책 읽기',
      time: const OneUiTimeOfDay(hour: 20, minute: 45),
      date: null,
      repeat: const {5, 6},
      enabled: false,
      cues: _defaultCues,
      vibrate: false,
    ),
    4: (
      title: '내일 준비',
      time: const OneUiTimeOfDay(hour: 22, minute: 0),
      date: null,
      repeat: const {},
      enabled: false,
      cues: _defaultCues,
      vibrate: false,
    ),
  };

  List<MapEntry<int, _Alarm>> get _ordered {
    final rows = _alarms.entries.toList();
    if (_order == _AlarmOrder.time) {
      rows.sort((a, b) {
        final byTime = _alarmMinutes(a.value.time)
            .compareTo(_alarmMinutes(b.value.time));
        return byTime == 0 ? a.key.compareTo(b.key) : byTime;
      });
    }
    return rows;
  }

  static const _tabs = [
    OneUiNavigationDestination(
      label: '알람',
      icon: OneUiAppTabIcons.alarm,
      selectedIcon: OneUiAppTabIcons.alarmSelected,
    ),
    OneUiNavigationDestination(
      label: '세계시각',
      icon: OneUiAppTabIcons.worldClock,
      selectedIcon: OneUiAppTabIcons.worldClockSelected,
    ),
    OneUiNavigationDestination(
      label: '스톱워치',
      icon: OneUiAppTabIcons.stopwatch,
      selectedIcon: OneUiAppTabIcons.stopwatchSelected,
    ),
    OneUiNavigationDestination(
      label: '타이머',
      icon: OneUiAppTabIcons.timer,
      selectedIcon: OneUiAppTabIcons.timerSelected,
    ),
  ];

  Future<void> _editAlarm([int? index]) async {
    final result = await pushGalaxyScreen<_Alarm>(
      context,
      _AlarmEditor(alarm: index == null ? null : _alarms[index]),
    );
    if (!mounted || result == null) return;
    setState(() {
      _alarms[index ?? _nextId++] = result;
    });
  }

  Future<void> _sortAlarms() async {
    final anchor = _alarmMenu.currentContext?.findRenderObject() as RenderBox?;
    if (anchor == null || !anchor.attached) return;
    final navigator = Navigator.of(context);
    final overlay = navigator.overlay!.context.findRenderObject()! as RenderBox;
    final toolbar = OneUiAppBarMetrics.of(context);
    // showAsDropDown(toolbar, 0, -toolbar.height + 4, END). Our action
    // is centered vertically in the toolbar's content area below its inset.
    final center = anchor.localToGlobal(
      anchor.size.center(Offset.zero),
      ancestor: overlay,
    );
    final top = center.dy - toolbar.toolbarHeight / 2 - toolbar.topPadding + 4;
    final order = await showGeneralDialog<_AlarmOrder>(
      context: context,
      useRootNavigator: false,
      barrierColor: const Color(0x00000000),
      barrierDismissible: true,
      barrierLabel: '메뉴 닫기',
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      pageBuilder: (_, animation, secondaryAnimation) =>
          _AlarmSortPopup(order: _order, top: top),
    );
    if (mounted && order != null) setState(() => _order = order);
  }

  int _alarmMinutes(OneUiTimeOfDay time) => time.hour * 60 + time.minute;

  final _alarmMenu = GlobalKey();

  Future<void> _manageAlarms() async {
    final action = await showOneUiDropdownMenuFromKey<String>(
      context: context,
      anchorKey: _alarmMenu,
      compact: true,
      barrierLabel: '메뉴 닫기',
      items: [
        OneUiMenuItem(value: 'edit', label: '편집', enabled: _alarms.isNotEmpty),
        OneUiMenuItem(
          value: 'delete',
          label: '삭제',
          enabled: _alarms.isNotEmpty,
        ),
        OneUiMenuItem(value: 'sort', label: '정렬', enabled: _alarms.length > 1),
        const OneUiMenuItem(value: 'add', label: '알람 추가'),
      ],
    );
    if (!mounted || action == null) return;
    final options = [
      for (final MapEntry(key: index, value: alarm) in _ordered)
        OneUiSelectionOption(
          value: index,
          label: alarm.title,
          subtitle: '${alarm.time} · ${_alarmDay(alarm)}',
        ),
    ];
    switch (action) {
      case 'sort':
        await _sortAlarms();
      case 'add':
        await _editAlarm();
      case 'edit':
        final index = await showOneUiSelectionDialog<int>(
          context: context,
          title: '알람 편집',
          showRadioIndicators: false,
          options: options,
          cancelLabel: '취소',
        );
        if (mounted && index != null) await _editAlarm(index);
      case 'delete':
        final indices = await showOneUiMultiChoiceDialog<int>(
          context: context,
          title: '알람 삭제',
          options: options,
          confirmLabel: '삭제',
          cancelLabel: '취소',
        );
        if (!mounted || indices == null || indices.isEmpty) return;
        setState(() {
          for (final index in indices) {
            _alarms.remove(index);
          }
        });
    }
  }

  @override
  Widget build(BuildContext context) => GalaxyScreen(
    title: _tabs[_tab].label,
    showAppBar: false,
    extendBody: _tab < 2,
    backdrop: _clockBackdrop(OneUiTheme.of(context).isDark),
    body: IndexedStack(
      index: _tab,
      sizing: StackFit.expand,
      children: [
        TickerMode(enabled: _tab == 0, child: _alarmList()),
        TickerMode(enabled: _tab == 1, child: const GalaxyWorldClock()),
        TickerMode(enabled: _tab == 2, child: const GalaxyStopwatch()),
        TickerMode(enabled: _tab == 3, child: const GalaxyTimer()),
      ],
    ),
    bottom: DecoratedBox(
      decoration: BoxDecoration(
        gradient: _tab == 0
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _baseColor(OneUiTheme.of(context).isDark)
                      .withValues(alpha: 0),
                  _baseColor(OneUiTheme.of(context).isDark),
                ],
              )
            : null,
      ),
      child: OneUiNavigationBar(
        style: OneUiNavigationBarStyle.appTabs,
        backgroundTint:
            _tab == 1 &&
                OneUiTheme.of(context).isDark &&
                !MediaQuery.highContrastOf(context)
            ? const Color(0xBC222A31)
            : null,
        destinations: _tabs,
        showLabels: false,
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
      ),
    ),
  );

  Color _baseColor(bool dark) => switch (_tab) {
    0 => dark ? const Color(0xFF102733) : const Color(0xFFD8EBFF),
    _ => dark ? const Color(0xFF010101) : const Color(0xFFFCFCFC),
  };

  Widget _clockBackdrop(bool dark) {
    final base = _baseColor(dark);
    if (_tab == 0) return _alarmBackdrop(dark);
    if (_tab == 1) return const GalaxyWorldClockBackdrop();
    // Both counters have a lavender field with pale fades at either end.
    if (!dark) {
      const top = [
        Color(0xFFFCFCFF),
        Color(0xCFFCFCFF),
        Color(0x80FCFCFF),
        Color(0x33FCFCFF),
        Color(0x00FCFCFF),
      ];
      const bottom = [
        Color(0x00FCFCFF),
        Color(0x36FCFCFF),
        Color(0x80FCFCFF),
        Color(0xCCFCFCFF),
        Color(0xFFFCFCFF),
      ];
      // On tall phones the two fades share a slope. Combining them avoids
      // dithering the clear center twice. Wider layouts need separate angles.
      const phoneFade = LinearGradient(
        begin: Alignment(.596, -.782),
        end: Alignment(-.596, .781),
        colors: [...top, ...bottom],
        stops: [0, .054, .103, .148, .231, .753, .855, .902, .955, 1],
      );
      const wideFades = [
        LinearGradient(
          begin: Alignment(.14, -.856),
          end: Alignment(-.14, -.496),
          colors: top,
          stops: [0, .235, .445, .64, 1],
        ),
        LinearGradient(
          begin: Alignment(.145, .467),
          end: Alignment(-.145, .855),
          colors: bottom,
          stops: [0, .414, .603, .816, 1],
        ),
      ];
      final fades = MediaQuery.sizeOf(context).aspectRatio <= .65
          ? const [phoneFade]
          : wideFades;
      return Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(-.31, -.115),
                end: Alignment(1.35, .115),
                colors: [
                  Color(0xFFE9EEFE),
                  Color(0xFFE9EDFE),
                  Color(0xFFECECFE),
                  Color(0xFFECE9FA),
                ],
                stops: [0, .12, .51, 1],
              ),
            ),
          ),
          for (final fade in fades)
            DecoratedBox(decoration: BoxDecoration(gradient: fade)),
        ],
      );
    }
    const glow = Color(0xFF202747);
    const middle = Color(0xFF282344);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: const Alignment(.48, -.52),
          end: const Alignment(-.48, .68),
          colors: [base, middle, middle, base],
          stops: const [0, .34, .64, 1],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-.96, -.03),
            radius: .84,
            colors: [glow, glow.withValues(alpha: 0)],
            stops: const [.25, 1],
          ),
        ),
      ),
    );
  }

  Widget _alarmBackdrop(bool dark) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: const [0, .25, .62, 1],
        colors: dark
            ? const [
                Color(0xFF231B2C),
                Color(0xFF252332),
                Color(0xFF182A35),
                Color(0xFF102733),
              ]
            : const [
                Color(0xFFCCDDFD),
                Color(0xFFCCDEFA),
                Color(0xFFDBEEEF),
                Color(0xFFD8EBFF),
              ],
      ),
    ),
    child: dark
        ? null
        : const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(.98, -.74),
                radius: .84,
                stops: [0, .35, 1],
                colors: [
                  Color(0xFFE7E8FD),
                  Color(0xFFE7E8FD),
                  Color(0x00E7E8FD),
                ],
              ),
            ),
          ),
  );

  String _alarmDay(_Alarm alarm) {
    if (alarm.date case final date?) return galaxyDate(date);
    return alarm.repeat.isEmpty ? '한 번만' : _repeatText(alarm.repeat);
  }

  Widget _alarmList() {
    final theme = OneUiTheme.of(context);
    final inset = OneUiSpacing.listDividerInsetOf(context);
    final rows = _ordered;
    Widget row(int index) {
      final entry = rows[index];
      return Stack(
        children: [
          OneUiListTile(
            minHeight: 114,
            padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 68, 8),
            titleWidget: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.value.title,
                  style: OneUiTheme.withDeviceContrast(
                    context,
                    theme.textTheme.body.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                    ),
                    text: entry.value.title,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    entry.value.time.toString(),
                    style: theme.textTheme.title.copyWith(
                      fontSize: 40,
                      fontWeight: FontWeight.w600,
                      height: 1.08,
                      color: entry.value.enabled
                          ? Color(theme.isDark ? 0xFFFAFAFF : 0xFF010102)
                          : Color(theme.isDark ? 0x66FAFAFF : 0x66010102),
                    ),
                  ),
                ),
              ],
            ),
            subtitleStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
            subtitle: entry.value.repeat.isEmpty
                ? _alarmDay(entry.value)
                : null,
            subtitleWidget: entry.value.repeat.isEmpty
                ? null
                : _AlarmWeekdays(
                    days: entry.value.repeat,
                    enabled: entry.value.enabled,
                  ),
            onTap: () => _editAlarm(entry.key),
          ),
          // AlarmItemViewHolder pins the switch to the full row. The
          // 18 dp end padding is part of the switch's touch target.
          PositionedDirectional(
            top: 0,
            bottom: 0,
            end: 0,
            width: 50,
            child: OneUiSwitch(
              value: entry.value.enabled,
              trackAlignment: AlignmentDirectional.centerStart,
              activeColor: theme.isDark
                  ? const Color(0xFF8587FE)
                  : const Color(0xFF6060E6),
              compact: true,
              semanticsLabel: '${entry.value.title} 알람',
              onChanged: (value) => setState(() {
                final alarm = entry.value;
                _alarms[entry.key] = (
                  title: alarm.title,
                  time: alarm.time,
                  date: alarm.date,
                  repeat: alarm.repeat,
                  enabled: value,
                  cues: alarm.cues,
                  vibrate: alarm.vibrate,
                );
              }),
            ),
          ),
          if (index < rows.length - 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                child: OneUiDivider(
                  indent: inset,
                  endIndent: inset,
                  height: 1,
                  thickness: 1,
                  color: theme.isDark
                      ? const Color(0xff3a3a3d)
                      : const Color(0xffe4e4e7),
                ),
              ),
            ),
        ],
      );
    }

    return OneUiCollapsingList(
      adaptiveHeader: true,
      compactActions: true,
      compactActionEndInset: 6,
      bottomPadding: 88,
      title: '알람',
      expandedTitle: _MinuteBuilder(
        builder: (context, now) =>
            _AlarmSummary(alarms: _alarms.values.toList(), now: now),
      ),
      actions: clockToolbarActions(
        context,
        addLabel: '알람 추가',
        onAdd: _editAlarm,
        moreLabel: '알람 더보기',
        moreKey: _alarmMenu,
        onMore: _manageAlarms,
      ),
      children: [
        if (_alarms.isEmpty)
          const GalaxyEmpty(
            text: '알람을 추가해 보세요.',
            icon: OneUiIcons.alarm,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w400),
          )
        else
          OneUiCardGroup(
            // RoundedCornerRecyclerViewUtils fills each normal row once.
            color: theme.isDark
                ? const Color(0x993A3A3D)
                : const Color(0xB3FCFCFF),
            showDividers: false,
            children: [
              if (_order == _AlarmOrder.custom)
                ReorderableList(
                  shrinkWrap: true,
                  primary: false,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: rows.length,
                  itemBuilder: (context, index) =>
                      ReorderableDelayedDragStartListener(
                        key: ValueKey(rows[index].key),
                        index: index,
                        child: row(index),
                      ),
                  onReorderItem: (from, to) => setState(() {
                    final moved = rows.removeAt(from);
                    rows.insert(to, moved);
                    _alarms
                      ..clear()
                      ..addEntries(rows);
                  }),
                )
              else
                for (var i = 0; i < rows.length; i++)
                  KeyedSubtree(key: ValueKey(rows[i].key), child: row(i)),
            ],
          ),
      ],
    );
  }
}

const _week = ['월', '화', '수', '목', '금', '토', '일'];

enum _AlarmOrder { time, custom }

class _AlarmSortPopup extends StatelessWidget {
  const _AlarmSortPopup({required this.order, required this.top});
  final _AlarmOrder order;
  final double top;
  static const _tick = OneUiIconData(
    name: 'ic_tw_dropdown_ic_check',
    viewBoxWidth: 60,
    viewBoxHeight: 60,
    paths: [
      'M57.8396,13.2829C56.9606,12.4039 55.5326,12.4069 54.6566,13.2859L25.3796,42.6559C25.1846,42.8449 24.9626,42.8749 24.8456,42.8749C24.7316,42.8749 24.5066,42.8449 24.3146,42.6559L5.3456,23.6269C4.4666,22.7449 3.0416,22.7449 2.1626,23.6209C1.2806,24.4999 1.2776,25.9249 2.1566,26.8039L21.1286,45.8329C22.1216,46.8289 23.4416,47.3749 24.8456,47.3749C26.2526,47.3749 27.5726,46.8289 28.5626,45.8329L57.8456,16.4659C58.7216,15.5839 58.7186,14.1589 57.8396,13.2829',
    ],
  );
  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final density = MediaQuery.devicePixelRatioOf(context);
    final dark = theme.isDark;
    final accent = dark ? const Color(0xff8587fe) : const Color(0xff6060e6);
    final radius = BorderRadius.circular(26);
    Widget option(_AlarmOrder value, String label) {
      final selected = order == value;
      return OneUiTappable(
        semanticsSelected: selected,
        onTap: () => Navigator.of(context).pop(value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          child: Row(
            children: [
              Expanded(child: Text(label, style: theme.textTheme.subheading)),
              const SizedBox(width: 16),
              SizedBox.square(
                dimension: 20,
                child: selected
                    ? OneUiIcon(_tick, size: 20, color: accent)
                    : null,
              ),
            ],
          ),
        ),
      );
    }

    final safe = MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, bounds) {
        final y = top.clamp(
          safe.top,
          (bounds.maxHeight - safe.bottom - 112).clamp(
            safe.top,
            double.infinity,
          ),
        );
        return Stack(
          children: [
            PositionedDirectional(
              top: y,
              end:
                  10 +
                  (Directionality.of(context) == TextDirection.ltr
                      ? safe.right
                      : safe.left),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: (bounds.maxWidth - safe.horizontal - 20).clamp(
                    0,
                    double.infinity,
                  ),
                  maxHeight: (bounds.maxHeight - y - safe.bottom - 3).clamp(
                    0,
                    double.infinity,
                  ),
                ),
                child: Container(
                  key: const ValueKey('alarm-sort-popup'),
                  decoration: BoxDecoration(
                    color: dark
                        ? const Color(0xff252528)
                        : const Color(0xfffcfcff),
                    borderRadius: radius,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0x24000000),
                        blurRadius: 8 / density,
                        offset: Offset(0, 4 / density),
                      ),
                    ],
                  ),
                  foregroundDecoration: BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(
                      color: dark
                          ? const Color(0xff3a3a3d)
                          : const Color(0xffdedee1),
                      width: 2 / density,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: IntrinsicWidth(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          option(_AlarmOrder.time, '알람 시간순'),
                          option(_AlarmOrder.custom, '직접 설정한 순서'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AlarmWeekdays extends StatelessWidget {
  const _AlarmWeekdays({required this.days, required this.enabled});
  final Set<int> days;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final accent = theme.isDark
        ? const Color(0xFFA6A7FF)
        : const Color(0xFF5152BA);
    final normal = theme.colorScheme.onSurfaceVariant;
    return Semantics(
      label: _repeatText(days),
      excludeSemantics: true,
      child: Wrap(
        // alarm_alert_day_divider is a blank spacer between the labels.
        // The Korean locale takes precedence over the sw321dp variant.
        spacing: Localizations.localeOf(context).languageCode == 'ko'
            ? 2
            : MediaQuery.sizeOf(context).shortestSide >= 321
            ? 5
            : 2.5,
        children: [
          for (final day in const [6, 0, 1, 2, 3, 4, 5])
            Text(
              _week[day],
              style: TextStyle(
                color: enabled && days.contains(day) ? accent : normal,
              ),
            ),
        ],
      ),
    );
  }
}

class _AlarmSummary extends StatelessWidget {
  const _AlarmSummary({required this.alarms, required this.now});
  final List<_Alarm> alarms;
  final DateTime now;

  DateTime? _nextOccurrence(_Alarm alarm) {
    if (!alarm.enabled) return null;
    final start = alarm.date ?? now;
    // Construct each local day separately so a daylight-saving change does
    // not shift a recurring wall-clock time.
    for (var offset = 0; offset <= (alarm.date == null ? 7 : 0); offset++) {
      final candidate = DateTime(
        start.year,
        start.month,
        start.day + offset,
        alarm.time.hour,
        alarm.time.minute,
      );
      if (candidate.isAfter(now) &&
          (alarm.repeat.isEmpty ||
              alarm.repeat.contains(candidate.weekday - 1))) {
        return candidate;
      }
    }
    return null;
  }

  String _countdown(DateTime next) {
    final remaining = next.difference(now);
    if (remaining.inDays > 0) {
      final days = DateTime.utc(
        next.year,
        next.month,
        next.day,
      ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
      return '$days일 후 알람';
    }
    final minutes = (remaining.inMicroseconds / Duration.microsecondsPerMinute)
        .ceil();
    return [
      if (minutes >= 60) '${minutes ~/ 60}시간',
      if (minutes % 60 != 0) '${minutes % 60}분',
      '후 알람',
    ].join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    DateTime? next;
    for (final alarm in alarms) {
      final candidate = _nextOccurrence(alarm);
      if (candidate != null && (next == null || candidate.isBefore(next))) {
        next = candidate;
      }
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          next == null ? '예정된 알람 없음' : _countdown(next),
          style: theme.textTheme.title.copyWith(
            fontSize: MediaQuery.sizeOf(context).shortestSide >= 768 ? 32 : 30,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (next != null) ...[
          const SizedBox(height: 4),
          Text(
            '${next.month}월 ${next.day}일 (${_week[next.weekday - 1]}) '
            '${galaxyDigits(next.hour)}:${galaxyDigits(next.minute)}',
            style: theme.textTheme.body.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface.withValues(alpha: .64),
            ),
          ),
          SizedBox(
            height: MediaQuery.sizeOf(context).shortestSide >= 600 ? 16 : 5,
          ),
        ],
      ],
    );
  }
}

String _repeatText(Set<int> days) => [
  for (var day = 0; day < 7; day++)
    if (days.contains(day)) _week[day],
].join(' ');

class _AlarmEditor extends StatefulWidget {
  const _AlarmEditor({this.alarm});

  final _Alarm? alarm;

  @override
  State<_AlarmEditor> createState() => _AlarmEditorState();
}

class _AlarmEditorState extends State<_AlarmEditor> {
  late final _title = TextEditingController(text: widget.alarm?.title);
  late var _time =
      widget.alarm?.time ?? const OneUiTimeOfDay(hour: 7, minute: 30);
  late DateTime? _date = widget.alarm?.date;
  late Set<int> _repeat = widget.alarm?.repeat ?? const {};
  late bool _vibrate = widget.alarm?.vibrate ?? true;
  late bool _sound = widget.alarm?.cues.sound ?? _defaultCues.sound;
  late String _ringtone = widget.alarm?.cues.ringtone ?? _defaultCues.ringtone;
  late String _pattern = widget.alarm?.cues.pattern ?? _defaultCues.pattern;
  late bool _skipHolidays = widget.alarm?.cues.skipHolidays ?? false;

  Future<void> _chooseCue({required bool sound}) async {
    final selected = await showOneUiSelectionDialog<String>(
      context: context,
      title: sound ? '소리' : '진동',
      cancelLabel: '취소',
      confirmLabel: '완료',
      selectedValue: sound ? _ringtone : _pattern,
      options: [
        for (final label
            in sound
                ? const ['Telephone Bell', 'Morning Breeze', 'Chime']
                : const ['Basic call', 'Heartbeat', 'Pulse'])
          OneUiSelectionOption(value: label, label: label),
      ],
    );
    if (!mounted || selected == null) return;
    setState(() {
      if (sound) {
        _ringtone = selected;
        _sound = true;
      } else {
        _pattern = selected;
        _vibrate = true;
      }
    });
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initialDate = _date;
    final date = await showOneUiDatePicker(
      context: context,
      locale: const Locale('ko'),
      firstDate: today,
      lastDate: DateTime(today.year + 5, today.month, today.day),
      initialDate: initialDate != null && !initialDate.isBefore(today)
          ? initialDate
          : _nextAlarmDate(now),
      cancelLabel: '취소',
      confirmLabel: '완료',
    );
    if (mounted && date != null) {
      setState(() {
        _date = date;
        _repeat = const {};
      });
    }
  }

  DateTime _nextAlarmDate(DateTime now) {
    final passed = _time.hour * 60 + _time.minute <= now.hour * 60 + now.minute;
    return DateTime(now.year, now.month, now.day + (passed ? 1 : 0));
  }

  String _dateLabel(DateTime now) {
    if (_repeat.isNotEmpty) {
      final days = [
        for (final day in [6, 0, 1, 2, 3, 4, 5])
          if (_repeat.contains(day)) _week[day],
      ];
      return '매주 ${days.join(' ')}';
    }
    final date = _date ?? _nextAlarmDate(now);
    final day = _week[date.weekday - 1];
    final label = '${date.month}월 ${date.day}일 ($day)';
    if (_date != null) return label;
    return '${date.day == now.day ? '오늘' : '내일'}-$label';
  }

  Widget _schedule(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final summary = _dateLabel(DateTime.now());
    return Column(
      children: [
        const SizedBox(height: 13),
        Semantics(
          value: summary,
          child: OneUiTappable(
            semanticsLabel: '날짜 선택',
            onTap: _chooseDate,
            borderRadius: OneUiRadius.cardBorder,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(18, 10, 18, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: ExcludeSemantics(
                        child: Text(
                          summary,
                          style: theme.textTheme.body.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const OneUiIcon(OneUiIcons.calendar),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: OneUiWeekdayPicker(
            locale: const Locale('ko'),
            selectedDays: {for (final day in _repeat) day + 1},
            onChanged: (days) => setState(() {
              _repeat = {for (final day in days) day - 1};
              if (_repeat.isNotEmpty) _date = null;
            }),
          ),
        ),
      ],
    );
  }

  void _save() {
    final title = _title.text.trim();
    Navigator.of(context).pop((
      title: title.isEmpty ? '알람' : title,
      time: _time,
      date: _date,
      repeat: _repeat,
      enabled: widget.alarm?.enabled ?? true,
      cues: (
        sound: _sound,
        ringtone: _ringtone,
        pattern: _pattern,
        skipHolidays: _repeat.isNotEmpty && _skipHolidays,
      ),
      vibrate: _vibrate,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final classic = !theme.isDark && !MediaQuery.highContrastOf(context);
    const rowPadding = EdgeInsetsDirectional.fromSTEB(18, 8, 9, 8);
    const cueTitle = TextStyle(fontSize: 17, fontWeight: FontWeight.w400);
    const cueValue = TextStyle(
      fontWeight: FontWeight.w400,
      fontSize: 13,
      height: 18 / 13,
      leadingDistribution: TextLeadingDistribution.even,
    );
    Widget cue(
      String label,
      String value,
      bool active,
      ValueChanged<bool> toggle,
      VoidCallback open,
    ) => OneUiListTile.settings(
      title: label,
      standalone: false,
      titleStyle: cueTitle,
      subtitleStyle: cueValue,
      subtitle: active ? value : '사용 안 함',
      subtitleGap: 1 / 3,
      minHeight: 209 / 3,
      padding: rowPadding,
      showVerticalDivider: true,
      trailingGap: 0,
      trailing: OneUiSwitch(
        semanticsLabel: label,
        compact: true,
        value: active,
        onChanged: toggle,
      ),
      onTap: open,
    );

    return OneUiTheme(
      data: classic
          ? theme.copyWith(
              colorScheme: theme.colorScheme.copyWith(
                primary: const Color(0xff6060e6),
                divider: const Color(0xffe4e4e7),
              ),
            )
          : theme,
      child: GalaxyScreen(
        surfaceColor: classic ? const Color(0xfff3f3f5) : null,
        extendBody: true,
        title: widget.alarm == null ? '새 알람' : '알람 편집',
        showAppBar: false,
        body: GalaxyList(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 92),
          children: [
            OneUiTimePicker.alarm(
              initialTime: _time,
              onTimeChanged: (value) {
                final now = DateTime.now();
                final previous = _nextAlarmDate(now);
                _time = value;
                if (_date == null &&
                    _repeat.isEmpty &&
                    _nextAlarmDate(now) != previous) {
                  setState(() {});
                }
              },
            ),
            const SizedBox(height: 16),
            OneUiCard(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _schedule(context),
                  const SizedBox(height: 3),
                  OneUiListTile.settings(
                    title: '공휴일에는 끄기',
                    titleStyle: cueTitle,
                    subtitleStyle: cueValue,
                    subtitle: '대체 및 임시 공휴일에는 켜기',
                    subtitleGap: 1 / 3,
                    standalone: false,
                    minHeight: 209 / 3,
                    padding: rowPadding,
                    trailingGap: 0,
                    showVerticalDivider: true,
                    enabled: _repeat.isNotEmpty,
                    trailing: OneUiSwitch(
                      semanticsLabel: '공휴일에는 끄기',
                      compact: true,
                      value: _repeat.isNotEmpty && _skipHolidays,
                      onChanged: (value) =>
                          setState(() => _skipHolidays = value),
                    ),
                    onTap: () => setState(() => _skipHolidays = !_skipHolidays),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 40 / 3, 18, 26),
                    child: OneUiTextField(
                      hintText: '알람 이름',
                      style: OneUiTextFieldStyle.underlined,
                      showClearButton: true,
                      clearLabel: '알람 이름 지우기',
                      controller: _title,
                    ),
                  ),
                  cue(
                    '소리',
                    _ringtone,
                    _sound,
                    (value) => setState(() => _sound = value),
                    () => _chooseCue(sound: true),
                  ),
                  const OneUiDivider(indent: 16, endIndent: 16, thickness: 1),
                  cue(
                    '진동',
                    _pattern,
                    _vibrate,
                    (value) => setState(() => _vibrate = value),
                    () => _chooseCue(sound: false),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottom: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: OneUiActionBar(
            compact: true,
            actions: [
              OneUiToolbarAction(
                icon: OneUiIcons.close,
                label: '취소',
                onPressed: () => Navigator.pop(context),
              ),
              OneUiToolbarAction(
                icon: OneUiIcons.check,
                label: '저장',
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MinuteBuilder extends StatefulWidget {
  const _MinuteBuilder({required this.builder});
  final Widget Function(BuildContext, DateTime) builder;

  @override
  State<_MinuteBuilder> createState() => _MinuteBuilderState();
}

class _MinuteBuilderState extends State<_MinuteBuilder> {
  Timer? _refresh;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _refresh?.cancel();
    if (TickerMode.valuesOf(context).enabled) _scheduleMinute();
  }

  void _scheduleMinute() {
    final now = WidgetsBinding.instance.samplingClock.now();
    final elapsed = Duration(
      seconds: now.second,
      milliseconds: now.millisecond,
    );
    _refresh = Timer(
      const Duration(minutes: 1) - elapsed,
      () => setState(_scheduleMinute),
    );
  }

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, WidgetsBinding.instance.samplingClock.now());
}
