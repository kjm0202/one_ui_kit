import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../gallery_l10n.dart';
import 'controls.dart';
import 'pickers.dart';
import 'registry.dart';
import 'sample_panel.dart';

class InputExamples extends StatefulWidget {
  const InputExamples(this.sample, {super.key, this.variant});
  final Sample sample;
  final SampleVariant? variant;
  @override
  State<InputExamples> createState() => _InputExamplesState();
}

enum _Field { text, dropdown, autocomplete }

class _InputExamplesState extends State<InputExamples> {
  bool value = true,
      disabled = false,
      compact = false,
      tristate = true,
      toggleable = false;
  bool? check = false;
  int? radio = 0;
  late bool expanded = widget.variant != SampleVariant.collapsed;
  bool underlined = false, trim = false, obscure = false, hangul = true;
  String name = '', query = '', digits = '';
  late _Field field = switch (widget.variant) {
    SampleVariant.dropdown => _Field.dropdown,
    SampleVariant.autocomplete => _Field.autocomplete,
    _ => _Field.text,
  };
  late OneUiSliderStyle slider = switch (widget.variant) {
    SampleVariant.brightness => OneUiSliderStyle.brightness,
    SampleVariant.notched => OneUiSliderStyle.notched,
    SampleVariant.stepped => OneUiSliderStyle.stepped,
    _ => OneUiSliderStyle.seekBar,
  };
  double level = 40, step = 2;
  OneUiRangeValues bounds = const OneUiRangeValues(20, 75);

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    final disabledOption = ToggleControl(
      l.t('Disabled', '사용 안 함'),
      disabled,
      (v) => setState(() => disabled = v),
    );
    final callback = disabled ? 'null' : '(value) {}';
    switch (widget.sample) {
      case Sample.toggle:
        final label = l.t('Notifications', '알림');
        return SamplePanel(
          api: widget.sample.api,
          preview: OneUiSwitch(
            value: value,
            compact: compact,
            semanticsLabel: label,
            onChanged: disabled ? null : (v) => setState(() => value = v),
          ),
          options: [
            ToggleControl(
              l.t('Compact', '작게'),
              compact,
              (v) => setState(() => compact = v),
            ),
            disabledOption,
          ],
          code:
              '''OneUiSwitch(
  value: $value,
  compact: $compact,
  semanticsLabel: ${literal(label)},
  onChanged: $callback,
)''',
        );
      case Sample.check:
        final label = switch (check) {
          true => l.t('On', '선택됨'),
          false => l.t('Off', '해제됨'),
          null => l.t('Mixed', '일부 선택'),
        };
        return SamplePanel(
          api: widget.sample.api,
          preview: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            children: [
              OneUiCheckbox(
                value: check,
                tristate: tristate,
                semanticsLabel: label,
                onChanged: disabled ? null : (v) => setState(() => check = v),
              ),
              Text(label),
            ],
          ),
          options: [
            ToggleControl(
              l.t('Tristate', '3단계 선택'),
              tristate,
              (v) => setState(() {
                tristate = v;
                if (!v) check ??= false;
              }),
            ),
            disabledOption,
          ],
          code:
              '''OneUiCheckbox(
  value: $check,
  tristate: $tristate,
  semanticsLabel: ${literal(label)},
  onChanged: $callback,
)''',
        );
      case Sample.radio:
        final labels = [
          l.t('Sound', '소리'),
          l.t('Vibrate', '진동'),
          l.t('Mute', '무음'),
        ];
        return SamplePanel(
          api: widget.sample.api,
          preview: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, label) in labels.indexed)
                OneUiListTile(
                  title: label,
                  onTap: () => setState(
                    () => radio = toggleable && radio == i ? null : i,
                  ),
                  trailing: OneUiRadio<int>(
                    value: i,
                    groupValue: radio,
                    toggleable: toggleable,
                    onChanged: (v) => setState(() => radio = v),
                  ),
                ),
            ],
          ),
          options: [
            ToggleControl(
              l.t('Allow deselecting', '선택 해제 허용'),
              toggleable,
              (v) => setState(() {
                toggleable = v;
                if (!v) radio ??= 0;
              }),
            ),
          ],
          code:
              '''Column(children: [
  for (final (i, label) in ${jsonEncodeLabels(labels)}.indexed)
    OneUiListTile(
      title: label,
      trailing: OneUiRadio<int>(
        value: i,
        groupValue: $radio,
        toggleable: $toggleable,
        onChanged: (value) {},
      ),
    ),
])''',
        );
      case Sample.text:
        return _text(l);
      case Sample.search:
        return _search(l);
      case Sample.form:
        return _form(l);
      case Sample.slider:
        return _slider(l);
      case Sample.range:
        return _range(l);
      case Sample.dial:
        return _dial(l);
      case Sample.time || Sample.date || Sample.color:
        return PickerExamples(widget.sample, variant: widget.variant);
      default:
        throw ArgumentError.value(widget.sample);
    }
  }

  Widget _text(GalleryL10n l) {
    final label = l.t('Display name', '표시 이름');
    final hint = l.t('Enter a name', '이름을 입력하세요');
    final helper = l.t('Your profile name', '프로필에 표시될 이름');
    final style = underlined
        ? OneUiTextFieldStyle.underlined
        : OneUiTextFieldStyle.outlined;
    return SamplePanel(
      api: widget.sample.api,
      preview: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          OneUiTextField(
            label: label,
            hintText: hint,
            helperText: helper,
            prefixIcon: OneUiIcons.person,
            obscureText: obscure,
            style: style,
            onChanged: (v) => setState(() => name = v),
          ),
          if (!obscure) ...[
            const SizedBox(height: 12),
            Text(
              l.t(
                'Hello, ${name.isEmpty ? 'Galaxy user' : name}!',
                '안녕하세요, ${name.isEmpty ? '갤럭시 사용자' : name}님!',
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
      options: [
        ToggleControl(
          l.t('Underline', '밑줄'),
          underlined,
          (v) => setState(() => underlined = v),
        ),
        ToggleControl(
          l.t('Obscure text', '입력 내용 숨기기'),
          obscure,
          (v) => setState(() => obscure = v),
        ),
      ],
      code:
          '''OneUiTextField(
  label: ${literal(label)},
  hintText: ${literal(hint)},
  helperText: ${literal(helper)},
  prefixIcon: OneUiIcons.person,
  style: OneUiTextFieldStyle.${style.name},
  obscureText: $obscure,
  onChanged: (text) {},
)''',
    );
  }

  Widget _search(GalleryL10n l) {
    final label = l.t('Search controls', '컨트롤 검색');
    return SamplePanel(
      api: expanded ? widget.sample.api : SampleVariant.collapsed.api,
      preview: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (expanded)
            OneUiSearchBar(
              hintText: label,
              compact: compact,
              showVoiceIcon: false,
              onChanged: (v) => setState(() => query = v),
            )
          else
            OneUiCollapsedSearch(
              hintText: label,
              compact: compact,
              onChanged: (v) => setState(() => query = v),
            ),
          if (query.isNotEmpty) Text(query),
        ],
      ),
      options: [
        ToggleControl(
          l.t('Collapsed search', '확장형 검색창'),
          !expanded,
          (v) => setState(() {
            expanded = !v;
            query = '';
          }),
        ),
        ToggleControl(
          l.t('Compact', '작게'),
          compact,
          (v) => setState(() => compact = v),
        ),
      ],
      code:
          '''${expanded ? 'OneUiSearchBar' : 'OneUiCollapsedSearch'}(
  hintText: ${literal(label)},
  compact: $compact,${expanded ? '\n  showVoiceIcon: false,' : ''}
  onChanged: (text) {},
)''',
    );
  }

  Widget _form(GalleryL10n l) {
    final label = l.t('Profile name', '프로필 이름');
    final error = l.t('Enter at least two characters', '두 글자 이상 입력하세요');
    final type = l.t('Profile type', '프로필 유형');
    final types = [
      l.t('Personal', '개인'),
      l.t('Work', '업무'),
      l.t('Family', '가족'),
    ];
    final city = l.t('Search cities', '도시 검색');
    final cities = [
      l.t('Seoul', '서울'),
      l.t('Busan', '부산'),
      l.t('Incheon', '인천'),
    ];
    return SamplePanel(
      api: switch (field) {
        _Field.text => widget.sample.api,
        _Field.autocomplete => SampleVariant.autocomplete.api,
        _Field.dropdown => SampleVariant.dropdown.api,
      },
      preview: switch (field) {
        _Field.text => OneUiTextFormField(
          label: label,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (v) => (v ?? '').trim().length < 2 ? error : null,
        ),
        _Field.dropdown => OneUiDropdownFormField<String>(
          label: type,
          initialValue: types.first,
          items: [for (final t in types) OneUiMenuItem(value: t, label: t)],
          onChanged: (_) {},
        ),
        _Field.autocomplete => OneUiAutocomplete<String>(
          label: city,
          optionsBuilder: (v) => cities.where(
            (c) => c.toLowerCase().contains(v.text.toLowerCase()),
          ),
        ),
      },
      options: [
        ChoiceControl(
          label: l.t('Field', '입력 방식'),
          values: _Field.values,
          value: field,
          name: (v) => [
            l.t('Validation', '유효성 검사'),
            l.t('Dropdown', '드롭다운'),
            l.t('Autocomplete', '자동 완성'),
          ][v.index],
          onChanged: (v) => setState(() => field = v),
        ),
      ],
      code: switch (field) {
        _Field.text =>
          '''OneUiTextFormField(
  label: ${literal(label)},
  autovalidateMode: AutovalidateMode.onUserInteraction,
  validator: (v) => (v ?? '').trim().length < 2
      ? ${literal(error)}
      : null,
)''',
        _Field.dropdown =>
          '''OneUiDropdownFormField<String>(
  label: ${literal(type)},
  initialValue: ${literal(types.first)},
  items: [
    for (final t in ${jsonEncodeLabels(types)})
      OneUiMenuItem(value: t, label: t),
  ],
  onChanged: (value) {},
)''',
        _Field.autocomplete =>
          '''OneUiAutocomplete<String>(
  label: ${literal(city)},
  optionsBuilder: (v) => ${jsonEncodeLabels(cities)}
      .where((c) => c.toLowerCase().contains(v.text.toLowerCase())),
)''',
      },
    );
  }

  Widget _slider(GalleryL10n l) {
    final stepped = slider == OneUiSliderStyle.stepped;
    final values = [
      l.t('Regular', '기본'),
      l.t('Notched', '눈금'),
      l.t('Brightness', '밝기'),
      l.t('Continuous', '연속'),
      l.t('Stepped', '단계형'),
    ];
    final maximum = stepped ? 6.0 : 100.0;
    final divisions = stepped
        ? 6
        : slider == OneUiSliderStyle.notched
        ? 10
        : null;
    final label = values[slider.index];
    final current = stepped ? step : level;
    return SamplePanel(
      api: widget.sample.api,
      preview: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(stepped ? '${step.round()} / 6' : '${level.round()}%'),
          OneUiSlider(
            style: slider,
            value: current,
            max: maximum,
            divisions: divisions,
            icon: slider == OneUiSliderStyle.brightness
                ? OneUiIcons.brightness
                : null,
            semanticLabel: label,
            onChanged: (v) => setState(() {
              if (stepped) {
                step = v;
              } else {
                level = v;
              }
            }),
          ),
        ],
      ),
      options: [
        ChoiceControl(
          label: l.t('Style', '스타일'),
          values: OneUiSliderStyle.values,
          value: slider,
          name: (v) => values[v.index],
          onChanged: (v) => setState(() {
            slider = v;
            if (v == OneUiSliderStyle.notched) {
              level = (level / 10).round() * 10.0;
            }
          }),
        ),
      ],
      code:
          '''OneUiSlider(
  style: OneUiSliderStyle.${slider.name},${slider == OneUiSliderStyle.brightness ? '\n  icon: OneUiIcons.brightness,' : ''}
  value: $current,
  max: $maximum,
  divisions: $divisions,
  semanticLabel: ${literal(label)},
  onChanged: (value) {},
)''',
    );
  }

  Widget _range(GalleryL10n l) {
    final style = trim
        ? OneUiRangeSliderStyle.trim
        : OneUiRangeSliderStyle.regular;
    return SamplePanel(
      api: widget.sample.api,
      preview: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${bounds.start.round()} – ${bounds.end.round()}%'),
          OneUiRangeSlider(
            values: bounds,
            style: style,
            max: 100,
            divisions: 20,
            onChanged: (v) => setState(() => bounds = v),
          ),
        ],
      ),
      options: [
        ToggleControl(
          l.t('Trim handles', '구간 자르기'),
          trim,
          (v) => setState(() => trim = v),
        ),
      ],
      code:
          '''OneUiRangeSlider(
  values: OneUiRangeValues(${bounds.start}, ${bounds.end}),
  style: OneUiRangeSliderStyle.${style.name},
  max: 100,
  divisions: 20,
  onChanged: (values) {},
)''',
    );
  }

  Widget _dial(GalleryL10n l) => SamplePanel(
    api: widget.sample.api,
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
    preview: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          digits.isEmpty ? l.t('Enter a number', '번호를 입력하세요') : digits,
          textAlign: TextAlign.center,
          style: OneUiTheme.of(context).textTheme.heading,
        ),
        OneUiDialPad(
          showHangul: hangul,
          onPressed: (key) => setState(() => digits += key),
        ),
        OneUiIconButton(
          icon: OneUiIcons.back,
          tooltip: l.t('Delete digit', '한 자리 삭제'),
          onPressed: digits.isEmpty
              ? null
              : () => setState(
                  () => digits = digits.substring(0, digits.length - 1),
                ),
        ),
      ],
    ),
    options: [
      ToggleControl(
        l.t('Show Hangul', '한글 표시'),
        hangul,
        (v) => setState(() => hangul = v),
      ),
    ],
    code:
        '''OneUiDialPad(
  showHangul: $hangul,
  onPressed: (digit) {},
)''',
  );
}
