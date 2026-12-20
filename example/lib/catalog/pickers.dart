import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../gallery_l10n.dart';
import '../pages/galaxy_demos/galaxy_notes.dart';
import 'controls.dart';
import 'registry.dart';
import 'sample_panel.dart';
import 'styles_page.dart' show hexValue;

class PickerExamples extends StatefulWidget {
  const PickerExamples(this.sample, {super.key, this.variant});
  final Sample sample;
  final SampleVariant? variant;
  @override
  State<PickerExamples> createState() => _PickerExamplesState();
}

enum _TimeMode { sesl, standard, alarm }

enum _ColorMode { picker, palette, calendar }

class _PickerExamplesState extends State<PickerExamples> {
  late bool range = widget.variant == SampleVariant.dateRange;
  late _ColorMode colorMode = switch (widget.variant) {
    SampleVariant.palette => _ColorMode.palette,
    SampleVariant.swatch => _ColorMode.calendar,
    _ => _ColorMode.picker,
  };
  Color cover = GalaxyNotesDemo.coverColors.first;
  bool h24 = false;
  DateTime date = DateTime.now();
  OneUiDateRange? dates;
  late _TimeMode mode = widget.variant == SampleVariant.time
      ? _TimeMode.alarm
      : _TimeMode.sesl;
  OneUiTimeOfDay time = const OneUiTimeOfDay(hour: 9, minute: 30);
  Color color = const Color(0xFF387AFF);
  Color swatch = OneUiSwatchPalette.calendarColors.first;
  Color savedSwatch = OneUiSwatchPalette.calendarColors.first;
  static const recent = [
    Color(0xFF22C9A6),
    Color(0xFFFFCB0C),
    Color(0xFFD93E36),
  ];

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    return switch (widget.sample) {
      Sample.time => _time(l),
      Sample.date => _date(l),
      Sample.color => _color(l),
      _ => throw ArgumentError.value(widget.sample),
    };
  }

  Widget _time(GalleryL10n l) {
    final alarm = mode == _TimeMode.alarm;
    final style = mode == _TimeMode.sesl
        ? OneUiTimePickerStyle.sesl
        : OneUiTimePickerStyle.standard;
    final label = l.t('Choose a time', '시간 선택');
    final initial =
        'OneUiTimeOfDay(hour: ${time.hour}, minute: ${time.minute})';
    return SamplePanel(
      api: alarm ? SampleVariant.time.api : 'showOneUiTimePicker',
      padding: EdgeInsets.symmetric(horizontal: alarm ? 0 : 14, vertical: 16),
      preview: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            time.format(use24HourFormat: h24 || alarm),
            style: OneUiTheme.of(context).textTheme.heading,
          ),
          const SizedBox(height: 10),
          if (alarm)
            OneUiTimePicker.alarm(
              initialTime: time,
              onTimeChanged: (v) => setState(() => time = v),
            )
          else
            OneUiButton(
              label: label,
              onPressed: () async {
                final chosen = await showOneUiTimePicker(
                  context: context,
                  style: style,
                  use24HourFormat: h24,
                  initialTime: time,
                  title: label,
                );
                if (mounted && chosen != null) setState(() => time = chosen);
              },
            ),
        ],
      ),
      options: [
        ChoiceControl(
          label: l.t('Style', '스타일'),
          values: _TimeMode.values,
          value: mode,
          name: (v) =>
              ['SESL', l.t('Standard', '기본'), l.t('Alarm', '알람')][v.index],
          onChanged: (v) => setState(() => mode = v),
        ),
        if (!alarm)
          ToggleControl(
            l.t('24-hour format', '24시간 형식'),
            h24,
            (v) => setState(() => h24 = v),
          ),
      ],
      code: alarm
          ? '''OneUiTimePicker.alarm(
  initialTime: $initial,
  onTimeChanged: (time) {},
)'''
          : '''showOneUiTimePicker(
  context: context,
  title: ${literal(label)},
  initialTime: $initial,
  style: OneUiTimePickerStyle.${style.name},
  use24HourFormat: $h24,
)''',
    );
  }

  Widget _date(GalleryL10n l) {
    final year = DateTime.now().year;
    final first = DateTime(year - 5);
    final last = DateTime(year + 5, 12, 31);
    String source(DateTime d) => 'DateTime(${d.year}, ${d.month}, ${d.day})';
    String format(DateTime d) => d.toIso8601String().split('T').first;
    final period = dates;
    final initial = period == null
        ? 'null'
        : 'OneUiDateRange(start: ${source(period.start)}, end: ${source(period.end)})';
    return SamplePanel(
      api: range ? SampleVariant.dateRange.api : widget.sample.api,
      preview: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!range || period != null) ...[
            Text(
              range
                  ? '${format(period!.start)} – ${format(period.end)}'
                  : format(date),
              textAlign: TextAlign.center,
              style: OneUiTheme.of(context).textTheme.bodyEmphasised,
            ),
            const SizedBox(height: 12),
          ],
          OneUiButton(
            label: range
                ? l.t('Choose dates', '기간 선택')
                : l.t('Choose date', '날짜 선택'),
            onPressed: () async {
              if (range) {
                final chosen = await showOneUiDateRangePicker(
                  context: context,
                  firstDate: first,
                  lastDate: last,
                  initialDateRange: dates,
                );
                if (mounted && chosen != null) setState(() => dates = chosen);
              } else {
                final chosen = await showOneUiDatePicker(
                  context: context,
                  firstDate: first,
                  lastDate: last,
                  initialDate: date,
                );
                if (mounted && chosen != null) setState(() => date = chosen);
              }
            },
          ),
        ],
      ),
      options: [
        ToggleControl(
          l.t('Date range', '기간 선택'),
          range,
          (v) => setState(() => range = v),
        ),
      ],
      code:
          '''${range ? 'showOneUiDateRangePicker' : 'showOneUiDatePicker'}(
  context: context,
  firstDate: ${source(first)},
  lastDate: ${source(last)},
  ${range ? 'initialDateRange: $initial' : 'initialDate: ${source(date)}'},
)''',
    );
  }

  Widget _color(GalleryL10n l) {
    String source(Color v) =>
        'Color(0x${v.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()})';
    final (current, api) = switch (colorMode) {
      _ColorMode.picker => (color, widget.sample.api),
      _ColorMode.palette => (cover, SampleVariant.palette.api),
      _ColorMode.calendar => (swatch, SampleVariant.swatch.api),
    };
    return SamplePanel(
      api: api,
      preview: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: current,
                  shape: BoxShape.circle,
                ),
              ),
              Text(hexValue(current)),
            ],
          ),
          const SizedBox(height: 12),
          if (colorMode == _ColorMode.palette)
            OneUiSwatchPalette(
              colors: GalaxyNotesDemo.coverColors,
              value: cover,
              onChanged: (v) => setState(() => cover = v),
            )
          else if (colorMode == _ColorMode.calendar) ...[
            OneUiSwatchPalette.calendar(
              value: swatch,
              onChanged: (v) => setState(() => swatch = v),
            ),
            const SizedBox(height: 12),
            _calendarEvent(l, OneUiTheme.of(context)),
            const SizedBox(height: 12),
            OneUiActionBar(
              compact: true,
              actions: [
                OneUiToolbarAction(
                  icon: OneUiIcons.close,
                  label: l.t('Cancel', '취소'),
                  onPressed: () => setState(() => swatch = savedSwatch),
                ),
                OneUiToolbarAction(
                  icon: OneUiIcons.check,
                  label: l.t('Save', '저장'),
                  onPressed: () {
                    savedSwatch = swatch;
                    showOneUiToast(
                      context: context,
                      message: l.t('Saved', '저장했습니다'),
                    );
                  },
                ),
              ],
            ),
          ] else
            OneUiButton(
              label: l.t('Choose color', '색상 선택'),
              onPressed: () async {
                final chosen = await showOneUiColorPicker(
                  context: context,
                  initialColor: color,
                  recentColors: recent,
                );
                if (mounted && chosen != null) setState(() => color = chosen);
              },
            ),
        ],
      ),
      options: [
        ChoiceControl(
          label: l.t('Type', '종류'),
          values: _ColorMode.values,
          value: colorMode,
          name: (v) => switch (v) {
            _ColorMode.picker => l.t('Picker', '색상 선택'),
            _ColorMode.palette => l.t('Swatches', '노트 팔레트'),
            _ColorMode.calendar => l.t('Calendar palette', '캘린더 팔레트'),
          },
          onChanged: (v) => setState(() => colorMode = v),
        ),
      ],
      code: switch (colorMode) {
        _ColorMode.calendar =>
          '''OneUiSwatchPalette.calendar(
  value: ${source(swatch)},
  onChanged: (color) {},
)''',
        _ColorMode.palette =>
          '''OneUiSwatchPalette(
  colors: const [
    ${GalaxyNotesDemo.coverColors.map(source).join(',\n    ')},
  ],
  value: ${source(cover)},
  onChanged: (color) {},
)''',
        _ColorMode.picker =>
          '''showOneUiColorPicker(
  context: context,
  initialColor: ${source(color)},
  recentColors: const [
    ${recent.map(source).join(',\n    ')},
  ],
)''',
      },
    );
  }

  Widget _calendarEvent(GalleryL10n l, OneUiThemeData theme) {
    // Calendar values/colors.xml and values-night/colors.xml.
    return Wrap(
      alignment: WrapAlignment.spaceEvenly,
      spacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          l.t('Sun', '일'),
          style: theme.textTheme.body.copyWith(
            color: theme.isDark
                ? const Color(0xFFFC6C65)
                : const Color(0xFFD93E36),
          ),
        ),
        Container(
          padding: const EdgeInsetsDirectional.only(start: 2),
          decoration: BoxDecoration(
            color: theme.isDark
                ? const Color(0x1AFFFFFF)
                : const Color(0x08000000),
            border: BorderDirectional(
              start: BorderSide(width: 3, color: swatch),
            ),
          ),
          child: Text(l.t('Meeting', '회의 일정'), style: theme.textTheme.caption),
        ),
        Text(
          l.t('Sat', '토'),
          style: theme.textTheme.body.copyWith(color: const Color(0xFF216CC8)),
        ),
      ],
    );
  }
}
