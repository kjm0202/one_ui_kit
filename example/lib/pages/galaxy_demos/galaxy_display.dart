import 'dart:ui' as ui show Gradient;

import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../../catalog/registry.dart' show GalaxyApp;
import 'galaxy_screen.dart';
import 'galaxy_settings_switch_screen.dart';

const _displaySurface = Color(0xFFF3F3F5);

bool _narrowHangul(OneUiThemeData theme) =>
    OneUiTypography.usesNarrowHangul(theme.textTheme.body);

OneUiThemeData _displayTheme(BuildContext context) {
  final theme = OneUiTheme.of(context);
  final useLightPalette = !theme.isDark && !MediaQuery.highContrastOf(context);
  final useDarkPalette = theme.isDark && !MediaQuery.highContrastOf(context);
  TextStyle settingsStyle(TextStyle style) => switch (style.color) {
    OneUiColors.white when useDarkPalette => style.copyWith(
      color: OneUiColors.darkSettingsTitle,
    ),
    OneUiColors.black when useLightPalette => style.copyWith(
      color: OneUiColors.lightSettingsTitle,
    ),
    _ => style,
  };
  return theme.copyWith(
    colorScheme: useLightPalette
        ? theme.colorScheme.copyWith(divider: const Color(0xFFE4E4E7))
        : theme.colorScheme,
    // Let the toolbar choose 19 or 20 sp. Keep the measured S25 line box.
    textTheme: theme.textTheme.copyWith(
      subheading: settingsStyle(theme.textTheme.subheading),
      subtitle: OneUiTheme.withDeviceContrast(
        context,
        settingsStyle(theme.textTheme.subtitle)
            .copyWith(height: _narrowHangul(theme) ? 25.65 / 20 : 1.3),
      ),
    ),
  );
}

Widget _displayHeading(OneUiThemeData theme, String title) => Padding(
  padding: EdgeInsets.only(top: 4 / 3 + (_narrowHangul(theme) ? 2 : 0)),
  child: Text(title, style: const TextStyle(height: 36.8 / 34)),
);

BorderSide? _inactiveRadioBorder(BuildContext context) =>
    OneUiTheme.of(context).isDark || MediaQuery.highContrastOf(context)
    ? null
    : const BorderSide(color: Color(0xFFA3A3A7), width: 1.5);

/// In-memory preview settings. No system brightness or schedule is changed.
class GalaxyDisplaySettings {
  double brightness = .216;
  bool adaptive = true;
  bool extraBrightness = false;
  bool eyeComfort = true;
  String comfortMode = '최적화';
  String motion = '최적화';
  String screenMode = '선명한 화면';
  bool adaptiveColor = true;
  int fontStep = 2;
  int zoomStep = 2;
  bool boldText = false;
  String fontName = '기본';
  String screenTimeout = '10분';
  static const cameraApps = [
    GalaxyApp.gallery,
    GalaxyApp.messages,
    GalaxyApp.clock,
  ];
  final cameraArea = {for (final app in cameraApps) app.ko: '자동'};
  bool? previewDark;
  String? schedule;
}

class GalaxyDisplayDemo extends StatefulWidget {
  const GalaxyDisplayDemo({super.key, required this.settings, this.onMode});

  final GalaxyDisplaySettings settings;
  final ValueChanged<OneUiThemeMode>? onMode;

  @override
  State<GalaxyDisplayDemo> createState() => _GalaxyDisplayDemoState();
}

class _GalaxyDisplayDemoState extends State<GalaxyDisplayDemo> {
  GalaxyDisplaySettings get settings => widget.settings;

  void _selectTheme(bool dark) {
    final change = widget.onMode;
    if (change != null) {
      change(dark ? OneUiThemeMode.dark : OneUiThemeMode.light);
    } else {
      setState(() => settings.previewDark = dark);
    }
  }

  Future<void> _schedule() async {
    final result = await showOneUiSelectionDialog<String>(
      context: context,
      title: '다크 모드 예약',
      cancelLabel: '취소',
      confirmLabel: '확인',
      selectedValue: settings.schedule ?? '사용 안 함',
      options: const [
        OneUiSelectionOption(value: '사용 안 함', label: '사용 안 함'),
        OneUiSelectionOption(value: '일몰부터 일출까지', label: '일몰부터 일출까지'),
        OneUiSelectionOption(
          value: '오후 7시부터 오전 7시까지',
          label: '오후 7시부터 오전 7시까지',
        ),
      ],
    );
    if (mounted && result != null) {
      setState(() => settings.schedule = result == '사용 안 함' ? null : result);
    }
  }

  Future<void> _selectMotion() async {
    final result = await pushGalaxyScreen<String>(
      context,
      _MotionSelection(initial: settings.motion),
    );
    if (mounted && result != null) setState(() => settings.motion = result);
  }

  Future<void> _chooseMode({required bool comfort}) async {
    final result = await showOneUiSelectionDialog<String>(
      context: context,
      title: comfort ? '편안하게 화면 보기' : '화면 모드',
      cancelLabel: '취소',
      confirmLabel: '확인',
      selectedValue: comfort ? settings.comfortMode : settings.screenMode,
      options: [
        for (final option
            in comfort ? ['최적화', '직접 설정'] : ['선명한 화면', '자연스러운 화면'])
          OneUiSelectionOption(value: option, label: option),
      ],
    );
    if (mounted && result != null) {
      setState(() {
        if (comfort) {
          settings.comfortMode = result;
        } else {
          settings.screenMode = result;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final primary = theme.colorScheme.primary;
    final preview = settings.previewDark;
    if (widget.onMode != null) return _page(context);
    return AnimatedOneUiTheme(
      data: switch (preview) {
        null => theme,
        true => OneUiThemeData.dark(
          primaryColor: primary,
          blurEnabled: theme.blurEnabled,
        ),
        false => OneUiThemeData.light(
          primaryColor: primary,
          blurEnabled: theme.blurEnabled,
        ),
      },
      child: Builder(builder: _page),
    );
  }

  Widget _page(BuildContext context) {
    final theme = _displayTheme(context);
    final colors = theme.colorScheme;
    final useLightPalette =
        !theme.isDark && !MediaQuery.highContrastOf(context);
    // Use the resource sizes directly and retain the calibrated line advances.
    final text = OneUiTheme.withDeviceContrast(
      context,
      theme.textTheme.subheading.copyWith(fontSize: 17, height: 22.08 / 17),
    );
    // Center the visible glyphs within the same rows on both font stacks.
    final baseline = _narrowHangul(theme) ? 1.0 : 0.0;

    Widget setting(String label, bool value, ValueChanged<bool> onChanged) =>
        OneUiListTile.settings(
          title: label,
          trailing: OneUiSwitch(
            compact: true,
            value: value,
            semanticsLabel: label,
            onChanged: onChanged,
          ),
          onTap: () => onChanged(!value),
        );

    return OneUiTheme(
      data: theme,
      child: GalaxyScreen(
        title: '디스플레이',
        showAppBar: false,
        edgeToEdgeList: true,
        surfaceColor: useLightPalette ? _displaySurface : null,
        body: OneUiCollapsingList(
          adaptiveHeader: true,
          title: '디스플레이',
          expandedTitle: _displayHeading(theme, '디스플레이'),
          startCollapsed: true,
          showBack: true,
          children: [
            OneUiCardGroup.settings(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      for (final dark in [false, true])
                        Expanded(
                          child: _AppearancePreview(
                            dark: dark,
                            selected: dark == theme.isDark,
                            onSelected: () => _selectTheme(dark),
                          ),
                        ),
                    ],
                  ),
                ),
                OneUiListTile.settings(
                  title: '다크 모드 예약',
                  subtitle: settings.schedule,
                  onTap: _schedule,
                ),
              ],
            ),
            const SizedBox(height: 20),
            OneUiCardGroup.settings(
              children: [
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    18,
                    11,
                    18,
                    (61 + baseline) / 3,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (106 - baseline) / 3,
                        ),
                        child: Padding(
                          padding: EdgeInsets.only(top: baseline),
                          child: Text('밝기', style: text),
                        ),
                      ),
                      Row(
                        children: [
                          SizedBox(
                            width: 32,
                            child: OneUiIcon(
                              const OneUiIconData(
                                name: 'brightnessOutline',
                                paths: [
                                  'M 17 12 C 17 14.76 14.76 17 12 17 C 9.24 17 7 14.76 7 12 C 7 9.24 9.24 7 12 7 C 14.76 7 17 9.24 17 12 Z',
                                  'M 12 1 V 3 M 12 21 V 23 M 1 12 H 3 M 21 12 H 23 M 4.2 4.2 L 5.6 5.6 M 18.4 18.4 L 19.8 19.8 M 4.2 19.8 L 5.6 18.4 M 18.4 5.6 L 19.8 4.2',
                                ],
                                strokePathIndices: [0, 1],
                                strokeWidth: 1.4,
                              ),
                              size: 32,
                              color: useLightPalette
                                  ? const Color(0xFF979797)
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                          Expanded(
                            child: SizedBox(
                              height: 49,
                              child: OneUiSlider(
                                style: OneUiSliderStyle.brightness,
                                semanticLabel: '밝기',
                                inactiveColor: useLightPalette
                                    ? const Color(0xFFE4E4E8)
                                    : null,
                                trackPadding: const EdgeInsetsDirectional.only(
                                  start: 12,
                                  end: 22,
                                ),
                                value: settings.brightness,
                                onChanged: (value) =>
                                    setState(() => settings.brightness = value),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                setting(
                  '밝기 최적화',
                  settings.adaptive,
                  (value) => setState(() => settings.adaptive = value),
                ),
                if (!settings.adaptive)
                  setting(
                    '더 밝게',
                    settings.extraBrightness,
                    (value) => setState(() => settings.extraBrightness = value),
                  ),
              ],
            ),
            if (!settings.adaptive)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                child: Text(
                  '최대 밝기를 높입니다. 배터리 사용량이 늘어날 수 있습니다.',
                  style: theme.textTheme.caption,
                ),
              ),
            const SizedBox(height: 20),
            settingsSwitchGroup(context, [
              OneUiListTile.settings(
                title: '부드러운 모션 및 화면 전환',
                subtitle: settings.motion,
                minHeight: 196 / 3,
                onTap: _selectMotion,
              ),
              GalaxySettingsSwitchScreen(
                content: OneUiListTile.settings(
                  title: '편안하게 화면 보기',
                  subtitle: settings.comfortMode,
                  onTap: () => _chooseMode(comfort: true),
                  minHeight: 196 / 3,
                  padding: EdgeInsetsDirectional.fromSTEB(
                    MediaQuery.sizeOf(context).width < 251 ? 12 : 18,
                    7,
                    2,
                    7,
                  ),
                ),
                label: '편안하게 화면 보기',
                value: settings.eyeComfort,
                onChanged: (value) =>
                    setState(() => settings.eyeComfort = value),
              ),
              OneUiListTile.settings(
                title: '화면 모드',
                subtitle: settings.screenMode,
                minHeight: 196 / 3,
                onTap: () => _chooseMode(comfort: false),
              ),
            ]),
            const SizedBox(height: 20),
            OneUiCardGroup.settings(
              footerWidget: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                child: Text(
                  '주변 밝기에 따라 색상과 화이트밸런스를 자동으로 조절합니다.',
                  style: theme.textTheme.caption.copyWith(
                    fontSize: 12,
                    height: 17 / 12,
                    color: useLightPalette
                        ? const Color(0xFF848487)
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
              children: [
                setting(
                  '색상 최적화',
                  settings.adaptiveColor,
                  (value) => setState(() => settings.adaptiveColor = value),
                ),
              ],
            ),
            OneUiCardGroup.settings(
              children: [
                for (final fonts in [true, false])
                  OneUiListTile.settings(
                    title: fonts ? '글자 크기와 스타일' : '화면 크게/작게',
                    onTap: () => pushGalaxyScreen<void>(
                      context,
                      OneUiTheme(
                        data: theme,
                        child: _SizePreview(settings: settings, fonts: fonts),
                      ),
                    ),
                  ),
                OneUiListTile.settings(
                  title: '카메라 영역',
                  onTap: () => pushGalaxyScreen<void>(
                    context,
                    OneUiTheme(
                      data: theme,
                      child: _CameraArea(settings: settings),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            OneUiCardGroup.settings(
              children: [
                OneUiListTile.settings(
                  title: '화면 자동 꺼짐 시간',
                  minHeight: 218 / 3,
                  subtitle: settings.screenTimeout,
                  subtitleStyle: const TextStyle(fontSize: 13, height: 17 / 13),
                  onTap: () async {
                    final value = await _displayChoice(
                      context,
                      '화면 자동 꺼짐 시간',
                      settings.screenTimeout,
                      const ['15초', '30초', '1분', '2분', '5분', '10분'],
                    );
                    if (mounted && value != null) {
                      setState(() => settings.screenTimeout = value);
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<String?> _displayChoice(
  BuildContext context,
  String title,
  String selected,
  List<String> options,
) => showOneUiSelectionDialog<String>(
  context: context,
  title: title,
  selectedValue: selected,
  cancelLabel: '취소',
  confirmLabel: '확인',
  options: [
    for (final option in options)
      OneUiSelectionOption(value: option, label: option),
  ],
);

class _CameraArea extends StatefulWidget {
  const _CameraArea({required this.settings});
  final GalaxyDisplaySettings settings;

  @override
  State<_CameraArea> createState() => _CameraAreaState();
}

class _CameraAreaState extends State<_CameraArea> {
  @override
  Widget build(BuildContext context) {
    final apps = widget.settings.cameraArea;
    return GalaxyScreen(
      title: '카메라 영역',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 24),
        children: [
          OneUiCardGroup.settings(
            footer: '예제 앱별로 카메라 주변의 화면을 사용할지 선택하세요. 기기의 설정은 바뀌지 않습니다.',
            children: [
              for (final app in GalaxyDisplaySettings.cameraApps)
                OneUiListTile.settings(
                  title: app.ko,
                  // AppPicker IconFramePadding (2 + 60) and title/sublabel.
                  leading: SizedBox.square(
                    dimension: 28,
                    child: app.leadingIcon,
                  ),
                  padding: const EdgeInsetsDirectional.fromSTEB(18, 0, 22, 0),
                  minHeight: 68,
                  subtitle: apps[app.ko],
                  subtitleStyle: const TextStyle(fontSize: 13, height: 17 / 13),
                  onTap: () async {
                    final value = await _displayChoice(
                      context,
                      app.ko,
                      apps[app.ko]!,
                      const ['자동', '카메라 영역 표시', '카메라 영역 숨기기'],
                    );
                    if (mounted && value != null) {
                      setState(() => apps[app.ko] = value);
                    }
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SizePreview extends StatefulWidget {
  const _SizePreview({required this.settings, required this.fonts});
  final GalaxyDisplaySettings settings;
  final bool fonts;

  @override
  State<_SizePreview> createState() => _SizePreviewState();
}

class _SizePreviewState extends State<_SizePreview> {
  GalaxyDisplaySettings get settings => widget.settings;
  static const _zoomHint = '화면에 있는 항목을 확대/축소하려면 아래 슬라이더를 사용하세요. 글자 크기는 ';
  static const _faces = {
    '기본': null,
    '산세리프': 'sans-serif',
    '세리프': 'serif',
    '고정폭': 'monospace',
  };
  static const _sizes = [14.0, 16.0, 19.0, 20.0, 22.0, 24.0, 28.0, 32.0, 36.0];

  TextStyle _previewStyle(OneUiThemeData theme, bool light) {
    final style = theme.textTheme.subheading.copyWith(
      fontFamily: _faces[settings.fontName],
      fontSize: _sizes[settings.fontStep],
      fontWeight: settings.boldText ? FontWeight.w700 : FontWeight.w400,
      height: 1.45,
      color: light ? OneUiColors.darkBackground : theme.colorScheme.onSurface,
    );
    // Only the initial step has a verified resource size.
    return settings.fontStep == 2
        ? style.copyWith(height: 26.1 / 19)
        : OneUiTypography.forHangul(style);
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final fonts = widget.fonts;
    final light = !theme.isDark && !MediaQuery.highContrastOf(context);
    final title = fonts ? '글자 크기와 스타일' : '화면 크게/작게';
    return GalaxyScreen(
      title: title,
      showAppBar: false,
      surfaceColor: light ? _displaySurface : null,
      bottom: _SizeControl(
        fonts: fonts,
        value: fonts ? settings.fontStep : settings.zoomStep,
        max: fonts ? _sizes.length - 1 : 4,
        onChanged: (value) => setState(() {
          if (fonts) {
            settings.fontStep = value;
          } else {
            settings.zoomStep = value;
          }
        }),
      ),
      body: OneUiCollapsingList(
        adaptiveHeader: true,
        title: title,
        showBack: true,
        expandedTitle: _displayHeading(theme, title),
        startCollapsed: true,
        children: [
          if (fonts) ...[
            OneUiCard(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 220),
                child: Center(
                  child: Text(
                    '글자가 이 크기로 표시됩니다.\n1234567890!@#%&*()_+-=',
                    textAlign: TextAlign.center,
                    style: _previewStyle(theme, light),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            OneUiCardGroup.settings(
              children: [
                OneUiListTile.settings(
                  title: '글꼴',
                  subtitle: settings.fontName,
                  onTap: () async {
                    final result = await _displayChoice(
                      context,
                      '글꼴',
                      settings.fontName,
                      _faces.keys.toList(),
                    );
                    if (mounted && result != null) {
                      setState(() => settings.fontName = result);
                    }
                  },
                ),
                OneUiListTile.settings(
                  title: '글자 굵게',
                  onTap: () =>
                      setState(() => settings.boldText = !settings.boldText),
                  trailing: OneUiSwitch(
                    inactiveColor: light ? const Color(0xFFA3A3A7) : null,
                    value: settings.boldText,
                    compact: true,
                    semanticsLabel: '글자 굵게',
                    onChanged: (value) =>
                        setState(() => settings.boldText = value),
                  ),
                ),
              ],
            ),
          ] else ...[
            _MessagePreview(scale: .8 + settings.zoomStep * .1),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: _zoomHint.replaceAll(_withinKoreanWord, '\u2060'),
                      semanticsLabel: _zoomHint,
                    ),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.baseline,
                      baseline: TextBaseline.alphabetic,
                      child: OneUiTappable(
                        onTap: () => pushGalaxyScreen<void>(
                          context,
                          OneUiTheme(
                            data: theme,
                            child: _SizePreview(
                              settings: settings,
                              fonts: true,
                            ),
                          ),
                        ),
                        // The inline widget paints its underline 1 dp below
                        // the measured position. Keep its tap area in place.
                        child: Transform.translate(
                          offset: const Offset(0, -1),
                          child: Text(
                            '글자 크기와 스타일',
                            style: theme.textTheme.body.copyWith(
                              fontSize: 14,
                              height: 18.2 / 14,
                              color:
                                  light && colors.primary == OneUiColors.primary
                                  ? const Color(0xFF2E65D4)
                                  : colors.primary,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const TextSpan(text: '에서 변경할 수 있습니다.'),
                  ],
                ),
                style: theme.textTheme.body.copyWith(
                  fontSize: 14,
                  // Keep the line advance near 23 dp, including the link.
                  height: 22.75 / 14,
                  color: light ? const Color(0xFF252528) : colors.onSurface,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SizeControl extends StatelessWidget {
  const _SizeControl({
    required this.fonts,
    required this.value,
    required this.max,
    required this.onChanged,
  });
  final bool fonts;
  final int value, max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final highContrast = MediaQuery.highContrastOf(context);
    final label = fonts ? '글자 크기' : '화면 크기';
    Widget step(int delta) {
      final next = value + delta;
      final increase = delta > 0;
      return OneUiIconButton(
        size: 48,
        semanticsLabel: '$label ${increase ? "키우기" : "줄이기"}',
        icon: fonts
            ? null
            : increase
            ? OneUiIcons.add
            : OneUiIcons.remove,
        color: fonts || highContrast
            ? null
            : increase
            ? const Color(0xff00a53c)
            : const Color(0xffdc2217),
        iconWidget: fonts
            ? FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'A',
                  style: theme.textTheme.heading.copyWith(
                    fontSize: increase ? 32 : 21,
                  ),
                ),
              )
            : null,
        onPressed: next < 0 || next > max ? null : () => onChanged(next),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(10),
      child: OneUiBlurSurface(
        enableBlur: false,
        color: colors.containerBackground,
        shape: const StadiumBorder(),
        shadows: const [
          BoxShadow(
            color: Color(0x19000000),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
        padding: EdgeInsets.symmetric(horizontal: fonts ? 8 : 10, vertical: 11),
        child: Row(
          children: [
            step(-1),
            Expanded(
              child: OneUiSlider(
                style: OneUiSliderStyle.stepped,
                semanticLabel: label,
                value: value.toDouble(),
                max: max.toDouble(),
                divisions: max,
                onChanged: (v) => onChanged(v.round()),
              ),
            ),
            step(1),
          ],
        ),
      ),
    );
  }
}

class _MessagePreview extends StatelessWidget {
  const _MessagePreview({required this.scale});
  final double scale;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final light = !theme.isDark && !MediaQuery.highContrastOf(context);
    Widget bubble(String message, double width, {bool incoming = false}) {
      final multiline = message.contains('\n');
      final foreground = incoming
          ? (light ? const Color(0xFF252525) : colors.onSurface)
          : (light && colors.primary == OneUiColors.primary
                ? const Color(0xFFFAFAFF)
                : colors.onPrimary);
      return Padding(
        padding: EdgeInsets.only(bottom: 10 * scale),
        child: Row(
          mainAxisAlignment: incoming
              ? MainAxisAlignment.start
              : MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (incoming) ...[
              ExcludeSemantics(
                child: SizedBox.square(
                  dimension: 32 * scale,
                  child: CustomPaint(
                    painter: light ? const _AvatarPainter() : null,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: light ? null : colors.primary,
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'A',
                            style: theme.textTheme.subheading.copyWith(
                              color: light
                                  ? const Color(0xFFFAFAFA)
                                  : colors.onPrimary,
                              fontSize: 20 * scale,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 5 * scale),
            ],
            Flexible(
              child: Container(
                width: width * scale,
                decoration: BoxDecoration(
                  color: incoming
                      ? (light ? const Color(0xffededed) : colors.component)
                      : colors.primary,
                  borderRadius: BorderRadius.circular(16 * scale),
                ),
                padding: EdgeInsetsDirectional.fromSTEB(
                  12 * scale,
                  (multiline ? 8 : 19 / 3) * scale,
                  12 * scale,
                  (multiline ? 20 / 3 : 17 / 3) * scale,
                ),
                child: Text(
                  message,
                  style: theme.textTheme.body.copyWith(
                    fontSize: 15 * scale,
                    height: 20 / 15,
                    color: foreground,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return OneUiCard(
      padding: const EdgeInsets.fromLTRB(15, 13, 15, 53 / 3),
      child: Column(
        children: [
          // The preview scales the same conversation, including bubble widths.
          bubble('돌아왔어요.', 104),
          bubble('어서 와요!', 84, incoming: true),
          bubble('금요일에 만날까요?', 144),
          bubble('좋아요! 공원 앞 카페 가본 적\n있어요?', 244, incoming: true),
          bubble('아니요, 하지만 매우 멋진 곳이라고\n들었어요.', 244),
        ],
      ),
    );
  }
}

class _AvatarPainter extends CustomPainter {
  const _AvatarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.clipPath(Path()..addOval(bounds));
    canvas.scale(size.width, size.height);
    final paint = Paint();
    void band(Color start, Color end) {
      paint.shader = ui.Gradient.linear(Offset.zero, const Offset(1, 0), [
        start,
        end,
      ]);
    }

    band(const Color(0xFFA070C9), const Color(0xFF5472FF));
    canvas.drawRect(const Rect.fromLTWH(0, 0, 1, 1), paint);
    band(const Color(0xFFC370B0), const Color(0xFF8B72D7));
    canvas.drawPath(
      Path()
        ..lineTo(.64, 0)
        ..lineTo(0, .64)
        ..close(),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(.36, 0)
        ..lineTo(1, 0)
        ..lineTo(1, .64)
        ..close(),
      Paint()..color = const Color(0xFF5472FF),
    );
  }

  @override
  bool shouldRepaint(_AvatarPainter oldDelegate) => false;
}

class _MotionSelection extends StatefulWidget {
  const _MotionSelection({required this.initial});
  final String initial;

  @override
  State<_MotionSelection> createState() => _MotionSelectionState();
}

// Korean settings copy wraps at word boundaries. Some Flutter hosts allow
// a break between every Hangul syllable.
final _withinKoreanWord = RegExp(r'(?<=[가-힣A-Za-z0-9])(?=[가-힣])');

class _MotionSelectionState extends State<_MotionSelection> {
  late String selected = widget.initial;

  @override
  Widget build(BuildContext context) {
    final theme = _displayTheme(context);
    final useLightPalette =
        !theme.isDark && !MediaQuery.highContrastOf(context);
    final calibratedHangul = _narrowHangul(theme);
    final darkPalette = theme.isDark && !MediaQuery.highContrastOf(context);
    final previewColor = switch (theme.colorScheme.primary) {
      OneUiColors.primary when useLightPalette => const Color(0xFF376FDE),
      OneUiColors.primary when darkPalette => OneUiColors.darkSettingsValue,
      final color => color,
    };
    final descriptionColor =
        darkPalette &&
            theme.colorScheme.onSurfaceVariant == OneUiColors.darkSecondary
        ? const Color(0xFFA3A3A7)
        : theme.colorScheme.onSurfaceVariant;
    const title = '부드러운 모션 및 화면 전환';
    const choices = {
      '최적화': '화면 재생률이 최대 120Hz까지 자동으로 조절되도록 설정해 두면 생생한 애니메이션 화질과 부드러운 화면 전환을 경험할 수 있습니다.',
      '일반': '화면 재생률이 60Hz 이내로 자동 조절되도록 설정하여 배터리 사용 시간을 늘립니다.',
    };
    final sections = <Widget>[
      OneUiCard(
        padding: const EdgeInsets.fromLTRB(40, 104 / 3, 40, 20),
        child: Row(
          children: [
            for (final label in choices.keys)
              Expanded(
                child: Column(
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: CustomPaint(
                        size: const Size(66, 129),
                        painter: _SettingsPreviewPainter(theme.isDark),
                      ),
                    ),
                    const SizedBox(height: 52 / 3),
                    Transform.translate(
                      offset: calibratedHangul
                          ? const Offset(-1 / 3, 1 / 3)
                          : Offset.zero,
                      child: Text(
                        label,
                        style: OneUiTheme.withDeviceContrast(
                          context,
                          theme.textTheme.body.copyWith(
                            color: previewColor,
                            fontSize: 15,
                            height: 19.32 / 15,
                            fontWeight: FontWeight.w400,
                          ),
                          opacity: previewColor == OneUiColors.darkSettingsValue
                              ? .35
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 50 / 3),
        child: Text(
          '원하는 화면 재생률을 선택해 보세요.',
          style: OneUiTheme.withDeviceContrast(
            context,
            theme.textTheme.body.copyWith(
              color: useLightPalette
                  ? const Color(0xFF252528)
                  : darkPalette &&
                        theme.textTheme.body.color == OneUiColors.white
                  ? const Color(0xFFE9E9EC)
                  : null,
              fontSize: 14,
              height: 19 / 14,
              fontWeight: FontWeight.w400,
            ),
            opacity: .8,
          ),
        ),
      ),
      OneUiCardGroup(
        dividerIndent: 62,
        dividerEndIndent: 16,
        dividerThickness: 1,
        children: [
          for (final entry in choices.entries)
            Semantics(
              checked: selected == entry.key,
              inMutuallyExclusiveGroup: true,
              child: OneUiListTile(
                titleWidget: Padding(
                  padding: EdgeInsets.only(top: calibratedHangul ? 4 / 3 : 0),
                  child: Text(
                    entry.key,
                    style: OneUiTheme.withDeviceContrast(
                      context,
                      theme.textTheme.subheading.copyWith(
                        fontSize: 17,
                        height: 22.08 / 17,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
                subtitleWidget: Text(
                  entry.value.replaceAll(_withinKoreanWord, '\u2060'),
                  semanticsLabel: entry.value,
                  style: OneUiTheme.withDeviceContrast(
                    context,
                    theme.textTheme.caption.copyWith(
                      color: descriptionColor,
                      fontSize: 12,
                      height: 15.96 / 12,
                      fontWeight: FontWeight.w400,
                    ),
                    opacity: descriptionColor == const Color(0xFFA3A3A7)
                        ? .35
                        : null,
                  ),
                ),
                standalone: false,
                subtitleGap: calibratedHangul ? 4 / 3 : 1,
                leadingGap: 10,
                minHeight: entry.key == '최적화' ? 96 : 80,
                leading: ExcludeSemantics(
                  child: ExcludeFocus(
                    child: IgnorePointer(
                      child: OneUiRadio<String>(
                        value: entry.key,
                        groupValue: selected,
                        inactiveBorder: _inactiveRadioBorder(context),
                        onChanged: (_) => setState(() => selected = entry.key),
                      ),
                    ),
                  ),
                ),
                onTap: () => setState(() => selected = entry.key),
                padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 18, 10),
              ),
            ),
        ],
      ),
      const SizedBox(height: 20),
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints.tightFor(width: 200)
              .copyWith(minHeight: 52),
          child: OneUiButton(
            onPressed: selected == widget.initial
                ? null
                : () => Navigator.pop(context, selected),
            child: Padding(
              padding: calibratedHangul
                  ? const EdgeInsetsDirectional.only(top: 8 / 3, start: 2 / 3)
                  : const EdgeInsets.only(top: 4 / 3),
              child: const Text(
                '적용',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  height: 20 / 17,
                ),
              ),
            ),
          ),
        ),
      ),
    ];
    return OneUiTheme(
      data: theme,
      child: GalaxyScreen(
        title: title,
        showAppBar: false,
        surfaceColor: useLightPalette ? _displaySurface : null,
        body: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: CustomScrollView(
            slivers: [
              OneUiSliverAppBar(
                title: title,
                collapsedHeight: 60,
                expandedHeight: 60,
                controlsBelowHeader: true,
                style: OneUiTopAppBarStyle.legacy,
                leading: OneUiIconButton(
                  icon: OneUiIcons.back,
                  tooltip: '뒤로',
                  onPressed: () => Navigator.maybePop(context),
                ),
                automaticallyImplyLeading: false,
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 24),
                sliver: SliverList.list(children: sections),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppearancePreview extends StatelessWidget {
  const _AppearancePreview({
    required this.dark,
    required this.selected,
    required this.onSelected,
  });
  final bool dark;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final standardInk = theme.isDark
        ? OneUiColors.darkSettingsTitle
        : OneUiColors.lightSettingsTitle;
    final standardPalette =
        !MediaQuery.highContrastOf(context) &&
        theme.colorScheme.primary == OneUiColors.primary &&
        theme.colorScheme.onSurface == standardInk;
    final useLightPalette = !theme.isDark && standardPalette;
    final useDarkPalette = theme.isDark && standardPalette;
    final label = dark ? '다크' : '라이트';
    final narrow = _narrowHangul(theme);
    return Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      onTap: onSelected,
      child: ExcludeSemantics(
        child: OneUiTappable(
          borderRadius: OneUiRadius.cardBorder,
          onTap: onSelected,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Keep the thumbnail at y=355px after the 64 dp S25 app bar.
              const SizedBox(height: 19),
              CustomPaint(
                size: const Size(85, 165),
                painter: _SettingsPreviewPainter(dark),
              ),
              SizedBox(height: narrow ? 31 / 3 : 28 / 3),
              Padding(
                // Center the regular and semibold ink on the radio below.
                padding: EdgeInsetsDirectional.only(
                  start: narrow && !selected && useLightPalette ? .5 : 0,
                ),
                child: Text(
                  label,
                  style: OneUiTheme.withDeviceContrast(
                    context,
                    theme.textTheme.body.copyWith(
                      height: 21 / 15,
                      fontSize: 15,
                      letterSpacing: narrow && !theme.isDark ? .075 : null,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: switch ((useLightPalette, selected)) {
                        (true, true) => const Color(0xFF376FDE),
                        (true, false) => const Color(0xFF3F3F3F),
                        (false, true) when useDarkPalette =>
                          OneUiColors.darkSettingsValue,
                        (false, false) when useDarkPalette =>
                          OneUiColors.darkSecondary,
                        (false, true) => theme.colorScheme.primary,
                        (false, false) => theme.colorScheme.onSurface,
                      },
                    ),
                    opacity: useDarkPalette ? (selected ? .35 : 1) : null,
                  ),
                ),
              ),
              if (!narrow) const SizedBox(height: 2 / 3),
              ExcludeFocus(
                child: IgnorePointer(
                  child: OneUiRadio<bool>(
                    value: dark,
                    groupValue: theme.isDark,
                    inactiveBorder: _inactiveRadioBorder(context),
                    onChanged: (_) => onSelected(),
                  ),
                ),
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small, theme-independent sketches of the settings list.
class _SettingsPreviewPainter extends CustomPainter {
  const _SettingsPreviewPainter(this.dark);
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 85, size.height / 165);
    final paint = Paint();
    void panel(
      double x,
      double y,
      double w,
      double h,
      double radius,
      Color color,
    ) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          Radius.circular(radius),
        ),
        paint..color = color,
      );
    }

    final surface = dark ? const Color(0xFF5B606A) : const Color(0xFFFEFEFE);
    panel(
      0,
      0,
      85,
      165,
      8,
      dark ? const Color(0xFF333940) : const Color(0xFFE6E9ED),
    );
    panel(7.5, 10, 70, 16, 8, surface);
    canvas.drawCircle(
      const Offset(70, 18),
      6,
      paint..color = dark ? const Color(0xFF868B95) : const Color(0xFFC9CFD6),
    );
    paint.color = OneUiColors.white;
    canvas.drawCircle(const Offset(70, 16.15), 1.55, paint);
    canvas.drawOval(const Rect.fromLTWH(67.2, 18.45, 5.6, 3.65), paint);

    panel(7.5, 32.3, 70, 29, 5, surface);
    panel(7.5, 67.7, 70, 55.3, 5, surface);
    panel(7.5, 129, 70, 29, 5, surface);
    const icons = [
      (40.15, Color(0xFF387AFF)),
      (53.3, Color(0xFF387AFF)),
      (88.7, Color(0xFF715AFF)),
      (101.8, Color(0xFF715AFF)),
      (114.9, Color(0xFFE65A16)),
      (137.0, Color(0xFFA4D925)),
      (150.2, Color(0xFF7BC956)),
    ];
    for (final (y, color) in icons) {
      canvas.drawCircle(Offset(16.2, y), 4.1, paint..color = color);
    }
    paint.shader = ui.Gradient.linear(
      const Offset(16.2, 71.3),
      const Offset(16.2, 79.5),
      const [Color(0xFF715AFF), Color(0xFF2A9AF4), Color(0xFF64CC4C)],
      const [0, .55, 1],
    );
    canvas.drawCircle(const Offset(16.2, 75.4), 4.1, paint);
  }

  @override
  bool shouldRepaint(_SettingsPreviewPainter oldDelegate) =>
      oldDelegate.dark != dark;
}
