import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import 'galaxy_screen.dart';

enum _Mode {
  sound('소리', OneUiIcons.sound),
  vibrate('진동', OneUiIcons.vibrate),
  mute('무음', OneUiIcons.volumeMute);

  const _Mode(this.label, this.icon);
  final String label;
  final OneUiIconData icon;
}

/// Samples live only as long as the parent Settings page.
class GalaxySoundSettings {
  _Mode _mode = _Mode.sound;
  bool _vibrateWhenRinging = false;
  bool _mediaKeys = true;
  bool _vibrationSound = true;
  final _volume = <String, double>{
    '벨소리': .6,
    '미디어': 34 / 150,
    '알림': 7 / 15,
    '시스템': 8 / 15,
    'AI 어시스턴트': 5 / 15,
    '통화 중 전화알림음': .5,
    '알람': 1,
  };
  final _vibration = <String, double>{'전화': 1, '알림': 1, '시스템': .4, '미디어': 1};
}

class GalaxySoundDemo extends StatefulWidget {
  const GalaxySoundDemo({super.key, required this.settings});

  final GalaxySoundSettings settings;

  @override
  State<GalaxySoundDemo> createState() => _GalaxySoundDemoState();
}

class _GalaxySoundDemoState extends State<GalaxySoundDemo> {
  GalaxySoundSettings get settings => widget.settings;

  Widget _modeButton(_Mode mode) {
    final theme = OneUiTheme.of(context);
    final selected = settings._mode == mode;
    final color = selected
        ? (theme.isDark && !MediaQuery.highContrastOf(context)
              ? OneUiColors.darkSettingsValue
              : theme.colorScheme.primary)
        : theme.colorScheme.onSurfaceVariant;
    return Expanded(
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        child: OneUiTappable(
          semanticsButton: false,
          semanticsLabel: mode.label,
          semanticsChecked: selected,
          onTap: () => setState(() => settings._mode = mode),
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              mode == _Mode.sound ? 7.5599976 : 0,
              17,
              mode == _Mode.mute ? 7.5599976 : 0,
              17,
            ),
            child: ExcludeSemantics(
              child: Column(
                children: [
                  OneUiIcon(mode.icon, size: 24, color: color),
                  const SizedBox(height: 5),
                  Text(
                    mode.label,
                    style: theme.textTheme.body.copyWith(
                      color: color,
                      fontSize: 15,
                      height: 21 / 15,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  // sec_preference_sound_mode puts the 32 dp non-clickable
                  // radio 10 dp below the label. The whole column handles taps.
                  const SizedBox(height: 10),
                  SizedBox.square(
                    dimension: 32,
                    child: ExcludeFocus(
                      child: IgnorePointer(
                        child: OneUiRadio<_Mode>(
                          value: mode,
                          groupValue: settings._mode,
                          onChanged: (value) =>
                              setState(() => settings._mode = mode),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => OneUiScaffold(
    body: OneUiCollapsingList(
      adaptiveHeader: true,
      title: '소리 및 진동',
      showBack: true,
      startCollapsed: true,
      children: [
        OneUiCardGroup(
          dividerIndent: OneUiSpacing.listDividerInsetOf(context),
          dividerEndIndent: OneUiSpacing.listDividerInsetOf(context),
          dividerThickness: 1,
          children: [
            // S25 Settings v17, sec_sound_mode_btn_preference_* and
            // sec_sound_mode_icon_size. Labels follow sec_sound_mode_*.
            Padding(
              padding: EdgeInsets.zero,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final mode in _Mode.values) ...[
                    if (mode != _Mode.sound)
                      const Padding(
                        padding: EdgeInsets.only(
                          top: 24,
                          left: 7.0599976,
                          right: 7.0599976,
                        ),
                        child: OneUiVerticalDivider(
                          width: 1,
                          thickness: 1,
                          height: 41,
                        ),
                      ),
                    _modeButton(mode),
                  ],
                ],
              ),
            ),
            if (settings._mode == _Mode.sound)
              _toggle(
                '전화벨이 울릴 때 진동도 울림',
                settings._vibrateWhenRinging,
                (value) => setState(() => settings._vibrateWhenRinging = value),
              ),
          ],
        ),
        const SizedBox(height: OneUiSpacing.lg),
        OneUiCardGroup.settings(
          children: [
            const OneUiListTile.settings(
              title: '벨소리',
              subtitle: 'SIM 1 : 갤럭시 브랜드 사운드 / Galaxy Bells\neSIM 2 : 갤럭시 / Atomic Bell',
              minHeight: 80,
            ),
            const OneUiListTile.settings(
              title: '알림 소리',
              subtitle:
                  'SIM 1 : 갤럭시 브랜드 사운드 / Brightline\neSIM 2 : 갤럭시 / Three Star',
              minHeight: 80,
            ),
            const OneUiListTile.settings(title: '시스템 소리'),
            OneUiListTile.settings(
              title: '음량',
              minHeight: 163 / 3,
              onTap: () =>
                  pushGalaxyScreen<void>(context, _Levels(settings: settings)),
            ),
          ],
        ),
        const SizedBox(height: OneUiSpacing.lg),
        OneUiCardGroup.settings(
          children: [
            const OneUiListTile.settings(
              title: '전화 진동',
              subtitle: 'SIM 1 : Basic call\neSIM 2 : Basic call',
              minHeight: 80,
            ),
            const OneUiListTile.settings(title: '알림 진동', subtitle: 'Ticktock'),
            const OneUiListTile.settings(title: '시스템 진동'),
            OneUiListTile.settings(
              title: '진동 세기',
              onTap: () => pushGalaxyScreen<void>(
                context,
                _Levels(settings: settings, vibration: true),
              ),
            ),
          ],
        ),
        const OneUiCardGroup.settings(
          header: '고급',
          children: [
            OneUiListTile.settings(title: '음질 및 음향 효과'),
            OneUiListTile.settings(title: '앱 소리 분리 재생'),
          ],
        ),
      ],
    ),
  );
}

Widget _toggle(String label, bool value, ValueChanged<bool> change) =>
    OneUiListTile.settings(
      title: label,
      trailing: OneUiSwitch(
        compact: true,
        semanticsLabel: label,
        value: value,
        onChanged: change,
      ),
      onTap: () => change(!value),
    );

class _Levels extends StatefulWidget {
  const _Levels({required this.settings, this.vibration = false});

  final GalaxySoundSettings settings;
  final bool vibration;

  @override
  State<_Levels> createState() => _LevelsState();
}

class _LevelsState extends State<_Levels> {
  static const _icons = {
    '벨소리': OneUiIcons.sound,
    '전화': OneUiIcons.sound,
    '통화 중 전화알림음': OneUiIcons.phone,
    '알람': OneUiIcons.alarm,
    '미디어': OneUiIcons.music,
    '알림': OneUiIcons.notifications,
    '시스템': OneUiIcons.settingsOutline,
    'AI 어시스턴트': OneUiIcons.mic,
  };

  Widget _group(Map<String, double> levels, Iterable<String> labels) {
    final theme = OneUiTheme.of(context);
    final vibration = widget.vibration;
    // S25 rows span 285 px for volume and 307 px for vibration (3 px/dp).
    // Native title rows are 52 and 57 1/3 dp. Keep a 40 dp touch region
    // centered on the 30 / 28 dp seek bars. For volume this overlaps
    // the last 5 dp of the title row and leaves 7 dp at the bottom.
    return OneUiCardGroup.settings(
      children: [
        for (final label in labels)
          Padding(
            padding: EdgeInsetsDirectional.only(
              start: 18,
              end: vibration ? 0 : 10,
              bottom: vibration ? 4 : 7,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: BoxConstraints(
                    minHeight: vibration ? 172 / 3 : 47,
                  ),
                  alignment: AlignmentDirectional.centerStart,
                  child: Transform.translate(
                    offset: Offset(0, vibration ? 0 : 13 / 6),
                    child: Text(label, style: theme.textTheme.subheading),
                  ),
                ),
                Row(
                  children: [
                    Transform.translate(
                      offset: Offset(0, vibration ? 0 : 9),
                      child: OneUiIcon(
                        _icons[label]!,
                        size: 28,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    Expanded(
                      child: OneUiSlider(
                        semanticLabel: label,
                        trackHeight: 14,
                        thumbSize: vibration ? 20 : 22,
                        trackPadding: EdgeInsetsDirectional.only(
                          start: 12,
                          end: vibration ? 22 : 12,
                        ),
                        inactiveColor:
                            theme.isDark && !MediaQuery.highContrastOf(context)
                            ? (vibration
                                  ? const Color(0xFF3A3A3C)
                                  : const Color(0xFF5F5F61))
                            : null,
                        value: levels[label]!,
                        divisions: vibration ? 5 : null,
                        onChanged: (value) =>
                            setState(() => levels[label] = value),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;
    final levels = widget.vibration ? settings._vibration : settings._volume;
    return OneUiScaffold(
      body: OneUiCollapsingList(
        adaptiveHeader: true,
        title: widget.vibration ? '진동 세기' : '음량',
        showBack: true,
        startCollapsed: true,
        children: [
          _group(levels, levels.keys.take(4)),
          if (!widget.vibration) ...[
            const SizedBox(height: OneUiSpacing.lg),
            _group(levels, levels.keys.skip(4)),
          ],
          const SizedBox(height: OneUiSpacing.lg),
          OneUiCardGroup.settings(
            footer: widget.vibration
                ? '전화가 온 것을 잘 알 수 있도록 수신전화 진동을 소리로도 재생합니다.'
                : '음량 버튼으로 미디어 음량만 조절하도록 설정할 수 있습니다.',
            children: [
              if (widget.vibration)
                _toggle(
                  '전화올 때 진동 소리 재생',
                  settings._vibrationSound,
                  (value) => setState(() => settings._vibrationSound = value),
                )
              else
                _toggle(
                  '미디어 음량 조절',
                  settings._mediaKeys,
                  (value) => setState(() => settings._mediaKeys = value),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
