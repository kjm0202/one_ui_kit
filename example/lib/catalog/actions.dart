import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../gallery_l10n.dart';
import 'bottom_bar.dart';
import 'controls.dart';
import 'registry.dart';
import 'sample_panel.dart';

class ActionExamples extends StatefulWidget {
  const ActionExamples(this.sample, {super.key, this.variant});
  final Sample sample;
  final SampleVariant? variant;
  @override
  State<ActionExamples> createState() => _ActionExamplesState();
}

enum _ChipKind { filter, action, group }

class _ActionExamplesState extends State<ActionExamples> {
  OneUiButtonVariant variant = OneUiButtonVariant.accent;
  OneUiButtonSize size = OneUiButtonSize.medium;
  OneUiIconButtonStyle iconStyle = OneUiIconButtonStyle.plain;
  OneUiFabStyle fabStyle = OneUiFabStyle.primary;
  late _ChipKind kind = widget.variant == SampleVariant.chips
      ? _ChipKind.group
      : _ChipKind.filter;
  bool loading = false, disabled = false, extended = false, chip = true;
  bool showIcons = true, showLabels = true;
  Set<int> largeChips = {0};
  int action = 0;

  String get callback => disabled ? 'null' : '() {}';
  void notify(String message) =>
      showOneUiToast(context: context, message: message);

  String _buttonLabel(GalleryL10n l10n, OneUiButtonVariant variant) =>
      switch (variant) {
        OneUiButtonVariant.accent => l10n.t('Accent', '강조'),
        OneUiButtonVariant.tonal => l10n.t('Tonal', '톤'),
        OneUiButtonVariant.outlined => l10n.t('Outlined', '외곽선'),
        OneUiButtonVariant.text => l10n.t('Text', '텍스트'),
        OneUiButtonVariant.galaxyAi => 'Galaxy AI',
        OneUiButtonVariant.deviceDefault => l10n.t('Device default', '기기 기본'),
      };

  String _iconLabel(GalleryL10n l10n, OneUiIconButtonStyle style) =>
      switch (style) {
        OneUiIconButtonStyle.plain => l10n.t('Plain', '기본'),
        OneUiIconButtonStyle.tonal => l10n.t('Tonal', '톤'),
        OneUiIconButtonStyle.encapsulated => l10n.t('Encapsulated', '캡슐'),
        OneUiIconButtonStyle.accent => l10n.t('Accent', '강조'),
      };

  String _fabLabel(GalleryL10n l10n, OneUiFabStyle style) => switch (style) {
    OneUiFabStyle.primary => l10n.t('Primary', '기본'),
    OneUiFabStyle.surface => l10n.t('Surface', '표면'),
    OneUiFabStyle.blur => l10n.t('Blur', '흐림'),
    OneUiFabStyle.galaxyAi => 'Galaxy AI',
  };

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    final style = l.t('Style', '스타일');
    final disabledOption = ToggleControl(
      l.t('Disabled', '사용 안 함'),
      disabled,
      (v) => setState(() => disabled = v),
    );
    switch (widget.sample) {
      case Sample.button:
        final label = l.t('Save', '저장');
        return SamplePanel(
          api: widget.sample.api,
          preview: OneUiButton(
            label: label,
            variant: variant,
            size: size,
            loading: loading,
            onPressed: disabled ? null : () => notify(l.t('Saved', '저장했습니다')),
          ),
          options: [
            ChoiceControl(
              label: style,
              values: OneUiButtonVariant.values,
              value: variant,
              name: (v) => _buttonLabel(l, v),
              onChanged: (v) => setState(() => variant = v),
            ),
            ChoiceControl(
              label: l.t('Size', '크기'),
              values: OneUiButtonSize.values,
              value: size,
              name: (v) => [
                l.t('Small', '작게'),
                l.t('Medium', '보통'),
                l.t('Large', '크게'),
              ][v.index],
              onChanged: (v) => setState(() => size = v),
            ),
            ToggleControl(
              l.t('Loading', '로딩'),
              loading,
              (v) => setState(() => loading = v),
            ),
            disabledOption,
          ],
          code:
              '''OneUiButton(
  label: ${literal(label)},
  variant: OneUiButtonVariant.${variant.name},
  size: OneUiButtonSize.${size.name},
  loading: $loading,
  onPressed: $callback,
)''',
        );
      case Sample.iconButton:
        final label = l.t('Edit', '편집');
        return SamplePanel(
          api: widget.sample.api,
          preview: OneUiIconButton(
            icon: OneUiIcons.edit,
            style: iconStyle,
            tooltip: label,
            onPressed: disabled ? null : () => notify(label),
          ),
          options: [
            ChoiceControl(
              label: style,
              values: OneUiIconButtonStyle.values,
              value: iconStyle,
              name: (v) => _iconLabel(l, v),
              onChanged: (v) => setState(() => iconStyle = v),
            ),
            disabledOption,
          ],
          code:
              '''OneUiIconButton(
  icon: OneUiIcons.edit,
  style: OneUiIconButtonStyle.${iconStyle.name},
  tooltip: ${literal(label)},
  onPressed: $callback,
)''',
        );
      case Sample.fab:
        final label = l.t('Add', '추가');
        return SamplePanel(
          api: widget.sample.api,
          preview: OneUiFloatingActionButton(
            icon: OneUiIcons.add,
            style: fabStyle,
            label: extended ? label : null,
            semanticsLabel: label,
            onPressed: () => notify(label),
          ),
          options: [
            ChoiceControl(
              label: style,
              values: OneUiFabStyle.values,
              value: fabStyle,
              name: (v) => _fabLabel(l, v),
              onChanged: (v) => setState(() => fabStyle = v),
            ),
            ToggleControl(
              l.t('Extended label', '라벨 확장'),
              extended,
              (v) => setState(() => extended = v),
            ),
          ],
          code:
              '''OneUiFloatingActionButton(
  icon: OneUiIcons.add,
  style: OneUiFabStyle.${fabStyle.name},
  label: ${extended ? literal(label) : 'null'},
  semanticsLabel: ${literal(label)},
  onPressed: () {},
)''',
        );
      case Sample.bottomBar:
        return BottomBarExample(variant: widget.variant);
      case Sample.chip:
        return _chips(l);
      case Sample.actions || Sample.toolbar || Sample.lowerBar:
        return _bars(l);
      default:
        throw ArgumentError.value(widget.sample);
    }
  }

  Widget _chips(GalleryL10n l) {
    final favorite = l.t('Favorite', '즐겨찾기');
    final share = l.t('Share', '공유');
    final chips = [
      OneUiLargeChip(label: l.t('Photo', '사진'), icon: OneUiIcons.camera),
      OneUiLargeChip(label: l.t('Video', '동영상'), icon: OneUiIcons.video),
      OneUiLargeChip(label: l.t('Music', '음악'), icon: OneUiIcons.music),
    ];
    return SamplePanel(
      api: kind == _ChipKind.group
          ? SampleVariant.chips.api
          : widget.sample.api,
      preview: switch (kind) {
        _ChipKind.filter => OneUiChip(
          label: favorite,
          selected: chip,
          leadingIcon: OneUiIcons.heart,
          onSelected: (v) => setState(() => chip = v),
        ),
        _ChipKind.action => OneUiChip(label: share, onTap: () => notify(share)),
        _ChipKind.group => OneUiLargeChipGroup(
          chips: chips,
          selectedIndices: largeChips,
          multiSelect: true,
          onSelectionChanged: (v) => setState(() => largeChips = v),
        ),
      },
      options: [
        ChoiceControl(
          label: l.t('Type', '종류'),
          values: _ChipKind.values,
          value: kind,
          name: (v) => [
            l.t('Filter', '필터'),
            l.t('Action', '액션'),
            l.t('Group', '그룹'),
          ][v.index],
          onChanged: (v) => setState(() => kind = v),
        ),
      ],
      code: switch (kind) {
        _ChipKind.filter =>
          '''OneUiChip(
  label: ${literal(favorite)},
  leadingIcon: OneUiIcons.heart,
  selected: $chip,
  onSelected: (value) {},
)''',
        _ChipKind.action => 'OneUiChip(label: ${literal(share)}, onTap: () {})',
        _ChipKind.group =>
          '''OneUiLargeChipGroup(
  chips: [
${chips.map((c) => '    OneUiLargeChip(label: ${literal(c.label)}, icon: OneUiIcons.${c.icon!.name}),').join('\n')}
  ],
  selectedIndices: <int>$largeChips,
  multiSelect: true,
  onSelectionChanged: (values) {},
)''',
      },
    );
  }

  Widget _bars(GalleryL10n l) {
    final labels = [
      l.t('Like', '좋아요'),
      l.t('Share', '공유'),
      l.t('Delete', '삭제'),
    ];
    const icons = [
      OneUiIcons.heartOutline,
      OneUiIcons.share,
      OneUiIcons.deleteOutline,
    ];
    final actions = [
      for (final (i, label) in labels.indexed)
        OneUiToolbarAction(
          icon: icons[i],
          label: label,
          selected: action == i,
          destructive: i == 2,
          onPressed: () => setState(() => action = i),
        ),
    ];
    final items = actions
        .map(
          (a) =>
              '''    OneUiToolbarAction(
      icon: OneUiIcons.${a.icon.name},
      label: ${literal(a.label!)},
      selected: ${a.selected},${a.destructive ? '\n      destructive: true,' : ''}
      onPressed: () {},
    ),''',
        )
        .join('\n');
    if (widget.sample == Sample.actions || widget.sample == Sample.toolbar) {
      final toolbar = widget.sample == Sample.toolbar;
      return SamplePanel(
        api: widget.sample.api,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        preview: toolbar
            ? OneUiFloatingToolbar(actions: actions, showLabels: showLabels)
            : OneUiActionBar(actions: actions, showIcons: showIcons),
        options: [
          if (toolbar)
            ToggleControl(
              l.t('Show labels', '라벨 표시'),
              showLabels,
              (v) => setState(() => showLabels = v),
            )
          else
            ToggleControl(
              l.t('Show icons', '아이콘 표시'),
              showIcons,
              (v) => setState(() => showIcons = v),
            ),
        ],
        code:
            '''${toolbar ? 'OneUiFloatingToolbar' : 'OneUiActionBar'}(
  ${toolbar ? 'showLabels: $showLabels' : 'showIcons: $showIcons'},
  actions: [
$items
  ],
)''',
      );
    }
    final position = l.t(
      '${action + 1} of ${actions.length}',
      '${action + 1} / ${actions.length}',
    );
    final previous = action == 0 ? null : actions[action - 1].onPressed;
    final next = action == actions.length - 1
        ? null
        : actions[action + 1].onPressed;
    return SamplePanel(
      api: widget.sample.api,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      preview: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          OneUiSimpleLowerBar(
            blur: true,
            leading: OneUiIconButton(
              icon: OneUiIcons.back,
              semanticsLabel: l.t('Previous action', '이전 동작'),
              onPressed: previous,
            ),
            center: Text(position, textAlign: TextAlign.center),
            trailing: OneUiIconButton(
              icon: OneUiIcons.forward,
              semanticsLabel: l.t('Next action', '다음 동작'),
              onPressed: next,
            ),
          ),
          const SizedBox(height: 12),
          OneUiButtonGrid(
            items: [
              for (final a in actions)
                OneUiButtonGridItem(
                  icon: a.icon,
                  label: a.label!,
                  selected: a.selected,
                  onPressed: a.onPressed,
                ),
            ],
          ),
        ],
      ),
      code:
          '''Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    OneUiSimpleLowerBar(
      blur: true,
      leading: OneUiIconButton(icon: OneUiIcons.back, onPressed: ${previous == null ? 'null' : '() {}'}),
      center: Text(${literal(position)}),
      trailing: OneUiIconButton(icon: OneUiIcons.forward, onPressed: ${next == null ? 'null' : '() {}'}),
    ),
    OneUiButtonGrid(items: [
${actions.map((a) => '      OneUiButtonGridItem(icon: OneUiIcons.${a.icon.name}, label: ${literal(a.label!)}, selected: ${a.selected}, onPressed: () {}),').join('\n')}
    ]),
  ],
)''',
    );
  }
}
