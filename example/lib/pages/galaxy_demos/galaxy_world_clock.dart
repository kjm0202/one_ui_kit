import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import 'galaxy_clock_toolbar.dart';
import 'galaxy_screen.dart';

enum _DaylightRule { none, uk, us }

class _City {
  const _City(
    this.name,
    this.country,
    this.minutes,
    this.sampleCelsius, [
    this.rule = _DaylightRule.none,
  ]);
  final String name;
  final String country;
  final int minutes;
  final int sampleCelsius;
  final _DaylightRule rule;

  int offset(DateTime utc) {
    if (rule == _DaylightRule.none) return minutes;
    final year = utc.year;
    late final DateTime start, end;
    if (rule == _DaylightRule.uk) {
      // The UK changes at 01:00 UTC on the last Sunday of March and October.
      DateTime lastSunday(int month) {
        final last = DateTime.utc(year, month + 1, 0, 1);
        return last.subtract(Duration(days: last.weekday % 7));
      }

      start = lastSunday(3);
      end = lastSunday(10);
    } else {
      // US clocks change at 02:00 local time, using the pre-change offset.
      DateTime firstSunday(int month) {
        final first = DateTime.utc(year, month, 1, 2);
        return first.add(Duration(days: (7 - first.weekday) % 7));
      }

      start = firstSunday(3).add(Duration(days: 7, minutes: -minutes));
      end = firstSunday(11).subtract(Duration(minutes: minutes + 60));
    }
    return utc.isBefore(start) || !utc.isBefore(end) ? minutes : minutes + 60;
  }

  DateTime wallTime(DateTime utc) => utc.add(Duration(minutes: offset(utc)));
}

const _seoul = _City('서울', '대한민국', 540, 3);
const _london = _City('런던', '영국', 0, 8, _DaylightRule.uk);
const _catalog = [
  _seoul,
  _london,
  _City('뉴델리', '인도', 330, 21),
  _City('뉴욕', '미국', -300, 7, _DaylightRule.us),
  _City('도쿄', '일본', 540, 12),
  _City('두바이', '아랍에미리트', 240, 24),
  _City('방콕', '태국', 420, 29),
  _City('샌프란시스코', '미국', -480, 15, _DaylightRule.us),
  _City('싱가포르', '싱가포르', 480, 28),
  _City('호놀룰루', '미국', -600, 25),
];

const _overcast = OneUiIconData(
  name: 'overcast',
  paths: [
    'M5 19C.8 19 .3 13 4.1 12C4 4.2 14.5 2.4 17 9.4'
        'C24 8.3 24.7 19 18 19Z',
  ],
);

DateTime _utcNow() => WidgetsBinding.instance.samplingClock.now().toUtc();

String _difference(_City city, DateTime utc) {
  if (city == _seoul) return '현지 시간대';
  final delta = city.offset(utc) - _seoul.minutes;
  if (delta == 0) return '서울과 시차 없음';
  final minutes = delta.abs();
  final span = [
    if (minutes >= 60) '${minutes ~/ 60}시간',
    if (minutes % 60 != 0) '${minutes % 60}분',
  ].join(' ');
  return '서울보다 $span ${delta < 0 ? '느림' : '빠름'}';
}

String _period(DateTime time) => time.hour < 12 ? '오전' : '오후';

/// Soft map colours shared by the clock list and the converter.
class GalaxyWorldClockBackdrop extends StatelessWidget {
  const GalaxyWorldClockBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = OneUiTheme.of(context).isDark;
    // The haze spans the window. Scrolling only moves the translucent rows.
    Widget glow(Alignment center, double radius, Color color) => DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: center,
          radius: radius,
          colors: [color, color.withValues(alpha: 0)],
          stops: const [.2, 1],
        ),
      ),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark
                  ? const [
                      Color(0xFF484B52),
                      Color(0xFF454A50),
                      Color(0xFF424950),
                    ]
                  : const [
                      Color(0xFFE0EBFF),
                      Color(0xFFE6EEFF),
                      Color(0xFFD8EBFF),
                    ],
            ),
          ),
        ),
        glow(
          const Alignment(.96, -.7),
          .77,
          dark ? const Color(0xFF514C4B) : const Color(0xFFFFF2F2),
        ),
        glow(
          const Alignment(.37, -.04),
          .58,
          dark ? const Color(0xFF3D4E50) : const Color(0xFFC8FAFE),
        ),
        glow(
          const Alignment(.95, .16),
          .29,
          dark ? const Color(0xFF3C4E50) : const Color(0xFFC6FFFF),
        ),
        glow(
          const Alignment(-.57, -.29),
          .43,
          dark ? const Color(0xFF4B4B52) : const Color(0xFFECEEFF),
        ),
      ],
    );
  }
}

class GalaxyWorldClock extends StatefulWidget {
  const GalaxyWorldClock({super.key});
  @override
  State<GalaxyWorldClock> createState() => _GalaxyWorldClockState();
}

class _GalaxyWorldClockState extends State<GalaxyWorldClock> {
  final _cities = ValueNotifier<List<_City>>([_london, _seoul]);
  final _time = ValueNotifier<DateTime>(_utcNow());
  final _moreKey = GlobalKey();
  final _cityBackdrop = BackdropKey();
  Timer? _tick;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tick?.cancel();
    if (TickerMode.valuesOf(context).enabled) _sample();
  }

  void _sample() {
    final now = _utcNow();
    final previous = _time.value;
    _time.value = now;
    if (now.millisecondsSinceEpoch ~/ 60000 !=
        previous.millisecondsSinceEpoch ~/ 60000) {
      setState(() {});
    }
    final elapsed =
        now.millisecond * Duration.microsecondsPerMillisecond + now.microsecond;
    _tick = Timer(
      Duration(microseconds: Duration.microsecondsPerSecond - elapsed),
      _sample,
    );
  }

  @override
  void dispose() {
    _tick?.cancel();
    _time.dispose();
    _cities.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final city = await pushGalaxyScreen<_City>(
      context,
      _CityPicker(alreadyAdded: _cities.value),
    );
    if (mounted && city != null && !_cities.value.contains(city)) {
      _cities.value = [..._cities.value, city];
    }
  }

  Future<void> _manage() async {
    final manage = await showOneUiDropdownMenuFromKey<bool>(
      context: context,
      anchorKey: _moreKey,
      compact: true,
      barrierLabel: '더보기 닫기',
      items: const [OneUiMenuItem(value: true, label: '도시 관리')],
    );
    if (!mounted || manage != true || _cities.value.isEmpty) return;
    final removed = await showOneUiMultiChoiceDialog<_City>(
      context: context,
      title: '삭제할 도시 선택',
      cancelLabel: '취소',
      confirmLabel: '삭제',
      options: [
        for (final city in _cities.value)
          OneUiSelectionOption(value: city, label: city.name),
      ],
    );
    if (mounted && removed != null && removed.isNotEmpty) {
      _cities.value = _cities.value
          .where((city) => !removed.contains(city))
          .toList();
    }
  }

  void _convert([_City? selected]) => pushGalaxyScreen<void>(
    context,
    _Converter(cities: _cities, onAdd: _add, selected: selected),
  );

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final now = _time.value;
    return ValueListenableBuilder(
      valueListenable: _cities,
      builder: (context, cities, _) => OneUiCollapsingList(
        title: '세계시각',
        adaptiveHeader: true,
        compactActions: true,
        compactActionEndInset: 6,
        expandedSubtitle: '한국 표준시',
        bottomPadding: 88,
        expandedTitle: ValueListenableBuilder(
          valueListenable: _time,
          builder: (_, value, _) => FittedBox(
            fit: BoxFit.scaleDown,
            child: OneUiClockReadout(
              time: _seoul.wallTime(value),
              dayPeriod: _period(_seoul.wallTime(value)),
              color: theme.colorScheme.onSurface,
              seconds: true,
            ),
          ),
        ),
        actions: clockToolbarActions(
          context,
          addLabel: '도시 추가',
          onAdd: _add,
          onConvert: cities.isEmpty ? null : _convert,
          moreLabel: '세계시각 메뉴',
          moreKey: _moreKey,
          onMore: cities.isEmpty ? null : _manage,
        ),
        children: [
          for (final city in cities)
            Padding(
              key: ValueKey(city),
              padding: const EdgeInsets.only(bottom: 5),
              child: OneUiWorldClockCard(
                city: city.name,
                time: city.wallTime(now),
                dayPeriod: _period(city.wallTime(now)),
                difference: _difference(city, now),
                weatherIcon: _overcast,
                temperature: '${city.sampleCelsius}°',
                weatherLabel: '예시 날씨, 흐림, 섭씨 ${city.sampleCelsius}도',
                backdropGroupKey: _cityBackdrop,
                onTap: () => _convert(city),
              ),
            ),
          if (cities.isEmpty)
            const GalaxyEmpty(
              text: '추가한 도시가 없어요.',
              icon: OneUiIcons.globe,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w400),
            ),
        ],
      ),
    );
  }
}

class _CityPicker extends StatefulWidget {
  const _CityPicker({required this.alreadyAdded});
  final List<_City> alreadyAdded;
  @override
  State<_CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends State<_CityPicker> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final options = _catalog.where(
      (city) => city.name.contains(_query) || city.country.contains(_query),
    );
    return GalaxyScreen(
      title: '도시 추가',
      bottom: Padding(
        padding: const EdgeInsets.all(10),
        child: OneUiSearchBar(
          actionStyle: OneUiSearchActionStyle.bottom,
          hintText: '도시 또는 국가 검색',
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          autofocus: true,
          showVoiceIcon: false,
          onChanged: (query) => setState(() => _query = query.trim()),
        ),
      ),
      body: GalaxyList(
        children: [
          for (final city in options)
            OneUiListTile(
              title: city.name,
              titleStyle: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w400,
              ),
              subtitle: city.country,
              trailing: widget.alreadyAdded.contains(city)
                  ? const OneUiIcon(OneUiIcons.check)
                  : null,
              enabled: !widget.alreadyAdded.contains(city),
              onTap: () => Navigator.pop(context, city),
            ),
          if (options.isEmpty)
            const GalaxyEmpty(
              text: '검색 결과가 없어요.',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w400),
            ),
        ],
      ),
    );
  }
}

class _Converter extends StatefulWidget {
  const _Converter({required this.cities, required this.onAdd, this.selected});
  final ValueListenable<List<_City>> cities;
  final VoidCallback onAdd;
  final _City? selected;
  @override
  State<_Converter> createState() => _ConverterState();
}

String? _relativeDay(DateTime wall, DateTime origin) {
  DateTime date(DateTime d) => DateTime.utc(d.year, d.month, d.day);
  return switch (date(wall).compareTo(date(origin))) {
    < 0 => '전날',
    > 0 => '다음 날',
    _ => null,
  };
}

class _ConverterState extends State<_Converter> {
  DateTime _origin = _utcNow();
  int _hours = 0;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final utc = _origin.add(Duration(hours: _hours));
    final origin = widget.selected ?? _seoul;
    final day = origin.wallTime(utc);
    return GalaxyScreen(
      title: '시간대 변환기',
      backdrop: const GalaxyWorldClockBackdrop(),
      actions: [
        OneUiIconButton(
          icon: OneUiIcons.add,
          tooltip: '도시 추가',
          size: 40,
          onPressed: widget.onAdd,
        ),
      ],
      body: ValueListenableBuilder(
        valueListenable: widget.cities,
        builder: (context, cities, _) => GalaxyList(
          padding: const EdgeInsets.only(top: 10, bottom: 16),
          children: [
            for (final city in [
              origin,
              if (origin != _seoul) _seoul,
              ...cities.where((c) => c != origin && c != _seoul),
            ])
              Padding(
                key: ValueKey(city),
                padding: const EdgeInsets.only(bottom: 10),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wall = city.wallTime(utc);
                    // WorldclockMainListAdapter uses the zone's raw offset,
                    // independent of the slider time or daylight saving.
                    final available = constraints.maxWidth;
                    final width = math.min(
                      available,
                      math.max(
                        200.0,
                        OneUiClockReadout.preferredWidth(context) + 44,
                      ),
                    );
                    final room = available - width;
                    final localStart = room / 2 + _seoul.minutes / 60 * 10;
                    final anchor =
                        room - localStart <
                            20 / MediaQuery.devicePixelRatioOf(context)
                        ? room - 20
                        : localStart;
                    // Keep distant zones accessible without a horizontal pan.
                    final start =
                        (anchor + (city.minutes - _seoul.minutes) / 60 * 10)
                            .clamp(0.0, room);
                    return Align(
                      alignment: AlignmentDirectional(
                        room == 0 ? 0 : start / room * 2 - 1,
                        0,
                      ),
                      child: SizedBox(
                        width: width,
                        child: OneUiWorldClockCard.converter(
                          city: city == _seoul ? '현지 시각' : city.name,
                          time: wall,
                          dayPeriod: _period(wall),
                          isLocal: city == _seoul,
                          relativeDay: _relativeDay(wall, day),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      bottom: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
          child: OneUiCard(
            padding: const EdgeInsets.fromLTRB(16, 6, 8, 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${day.month}월 ${day.day}일 · ${_hours > 0 ? '+' : ''}$_hours시간',
                  style: theme.textTheme.body.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: OneUiSlider(
                        value: _hours.toDouble(),
                        min: -12,
                        max: 12,
                        divisions: 24,
                        style: OneUiSliderStyle.notched,
                        trackHeight: 6,
                        semanticLabel: '시간 차이',
                        onChanged: (value) =>
                            setState(() => _hours = value.round()),
                      ),
                    ),
                    OneUiIconButton(
                      icon: OneUiIcons.refresh,
                      size: 40,
                      tooltip: '현재 시각으로',
                      onPressed: () => setState(() {
                        _origin = _utcNow();
                        _hours = 0;
                      }),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
