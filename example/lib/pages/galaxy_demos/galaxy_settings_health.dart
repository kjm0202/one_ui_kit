import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../galaxy_connections_page.dart';
import 'galaxy_display.dart';
import 'galaxy_modes.dart';
import 'galaxy_screen.dart';
import 'galaxy_sound.dart';

part 'galaxy_health_home.dart';
part 'galaxy_health_art.dart';
part 'galaxy_health_pillars.dart';
part 'galaxy_health_sections.dart';
part 'galaxy_health_discover.dart';
part 'galaxy_health_discover_art.dart';
part 'galaxy_health_discover_screens.dart';
part 'galaxy_health_discover_promo.dart';
part 'galaxy_health_fitness_art.dart';
part 'galaxy_health_training_art.dart';
part 'galaxy_health_backdrop.dart';
part 'galaxy_health_quick_add.dart';

class GalaxySettingsDemo extends StatefulWidget {
  const GalaxySettingsDemo({super.key, this.onMode});

  final ValueChanged<OneUiThemeMode>? onMode;

  @override
  State<GalaxySettingsDemo> createState() => _GalaxySettingsDemoState();
}

typedef _SettingRow = ({
  String label,
  String keywords,
  OneUiIconData icon,
  Color color,
});

class _GalaxySettingsDemoState extends State<GalaxySettingsDemo> {
  static const _blue = Color(0xFF387AFF);
  static const _green = Color(0xFF65C23B);
  static const _purple = Color(0xFF715AFF);
  static const _orange = Color(0xFFE65B17);

  static const _groups = <List<_SettingRow>>[
    [(label: '보증 및 케어', keywords: '기기 지원 보증', icon: _warranty, color: _green)],
    [
      (
        label: '연결',
        keywords: 'Wi-Fi 블루투스 모바일 네트워크',
        icon: OneUiIcons.wifi,
        color: _blue,
      ),
      (
        label: '기기 간 연결',
        keywords: '퀵 셰어 다른 기기에서 이어서 사용',
        icon: _devices,
        color: _blue,
      ),
    ],
    [
      (
        label: 'Galaxy AI',
        keywords: '갤럭시 인공지능',
        icon: _intelligence,
        color: _blue,
      ),
      (label: '모드 및 루틴', keywords: '일상 자동화', icon: _routines, color: _purple),
      (
        label: '소리 및 진동',
        keywords: '벨소리 음량 진동 세기 무음 미디어 시스템 AI 어시스턴트',
        icon: OneUiIcons.sound,
        color: _purple,
      ),
      (
        label: '알림',
        keywords: '앱 알림 잠금화면 알림',
        icon: OneUiIcons.notifications,
        color: _orange,
      ),
      (
        label: '디스플레이',
        keywords: '밝기 글자 크기 화면 모드',
        icon: OneUiIcons.brightness,
        color: Color(0xFFA4D925),
      ),
      (
        label: '배터리',
        keywords: '충전 절전 모드',
        icon: OneUiIcons.battery,
        color: _green,
      ),
    ],
    [
      (
        label: '배경화면 및 스타일',
        keywords: '배경 색상 팔레트',
        icon: _wallpaper,
        color: Color(0xFFEC5881),
      ),
      (label: '홈 화면', keywords: '앱스 화면', icon: OneUiIcons.home, color: _blue),
      (
        label: '잠금화면 및 AOD',
        keywords: '시계 화면 잠금',
        icon: OneUiIcons.lock,
        color: _blue,
      ),
      (
        label: '보안 및 개인정보 보호',
        keywords: '권한 개인정보',
        icon: OneUiIcons.security,
        color: _purple,
      ),
      (label: '위치', keywords: '위치 서비스', icon: _location, color: _purple),
    ],
    [
      (label: '애플리케이션', keywords: '앱 관리', icon: OneUiIcons.apps, color: _blue),
      (
        label: '일반',
        keywords: '언어 날짜 및 시간',
        icon: OneUiIcons.tune,
        color: Color(0xFF6868A3),
      ),
      (
        label: '접근성',
        keywords: '시각 청각 보조',
        icon: OneUiIcons.accessibility,
        color: _green,
      ),
      (
        label: '휴대전화 정보',
        keywords: '기기 이름 모델',
        icon: _about,
        color: Color(0xFF6868A3),
      ),
    ],
  ];

  final _scroll = OneUiHeaderScrollController();
  final _searchFocus = FocusNode();
  final _display = GalaxyDisplaySettings();
  final _sound = GalaxySoundSettings();
  String _query = '';

  @override
  void dispose() {
    _scroll.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _search(String value) {
    final query = value.trim().toLowerCase();
    if (query == _query) return;
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() => _query = query);
  }

  void _open(Widget page) {
    _searchFocus.unfocus();
    pushGalaxyScreen<void>(context, page);
  }

  @override
  Widget build(BuildContext context) {
    final inheritedTheme = OneUiTheme.of(context);
    final colors = inheritedTheme.colorScheme.copyWith(
      background: inheritedTheme.isDark ? null : const Color(0xFFF3F3F5),
    );
    final theme = inheritedTheme.copyWith(colorScheme: colors);
    final expandedHeight = (MediaQuery.sizeOf(context).height * .325).clamp(
      152.0,
      272.0,
    );
    final groups = [
      for (final group in _groups)
        [
          for (final setting in group)
            if ('${setting.label} ${setting.keywords}'.toLowerCase().contains(
              _query,
            ))
              setting,
        ],
    ].where((group) => group.isNotEmpty);
    return OneUiTheme(
      data: theme,
      child: OneUiScaffold(
        extendBody: true,
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                colors.background.withValues(alpha: 0),
                colors.background,
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Center(
              heightFactor: 1,
              child: OneUiBlurSurface(
                height: 52,
                constraints: const BoxConstraints(maxWidth: 244),
                shape: const StadiumBorder(),
                sigma: OneUiBlur.subtleSigma,
                color: theme.isDark
                    ? const Color(0xE6252528)
                    : const Color(0xF5F9F9FB),
                borderSide: BorderSide(color: colors.divider, width: .7),
                shadows: [
                  BoxShadow(
                    color: const Color(0xFF000000)
                        .withValues(alpha: theme.isDark ? .32 : .12),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
                child: OneUiTheme(
                  data: theme.copyWith(
                    colorScheme: colors.copyWith(
                      containerBackground: const Color(0x00000000),
                    ),
                  ),
                  child: OneUiSearchBar(
                    hintText: '검색',
                    textStyle: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                    focusNode: _searchFocus,
                    showLeadingIcon: true,
                    showVoiceIcon: false,
                    onChanged: _search,
                    onSubmitted: (_) => _searchFocus.unfocus(),
                  ),
                ),
              ),
            ),
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: CustomScrollView(
              controller: _scroll,
              physics: _query.isEmpty
                  ? OneUiHeaderScrollPhysics(
                      collapseExtent: expandedHeight - 60,
                    )
                  : null,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                OneUiSliverAppBar(
                  title: '설정',
                  style: OneUiTopAppBarStyle.legacy,
                  controlsBelowHeader: true,
                  automaticallyImplyLeading: false,
                  expandedHeight: _query.isEmpty ? expandedHeight : 60,
                  collapsedHeight: 60,
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 98),
                  sliver: SliverList.list(
                    children: [
                      if (_query.isEmpty) ...[
                        OneUiCard(
                          padding: EdgeInsets.zero,
                          child: OneUiListTile(
                            standalone: false,
                            titleWidget: Text(
                              '갤럭시 사용자',
                              style: OneUiTheme.withDeviceContrast(
                                context,
                                theme.textTheme.subheadingEmphasised.copyWith(
                                  fontSize: 17,
                                ),
                              ),
                            ),
                            subtitleWidget: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                '삼성 계정',
                                style: theme.textTheme.caption,
                              ),
                            ),
                            minHeight: 85,
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              20,
                              10,
                              10,
                              10,
                            ),
                            trailing: const SizedBox.square(
                              dimension: 65,
                              child: CustomPaint(painter: _AccountAvatar()),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                      if (groups.isEmpty)
                        const GalaxyEmpty(
                          text: '검색 결과가 없어요.',
                          style: TextStyle(fontSize: 17),
                        ),
                      for (final group in groups) ...[
                        OneUiCardGroup(
                          dividerIndent: 58,
                          dividerEndIndent: 18,
                          dividerThickness: OneUiSpacing.listDividerThicknessOf(
                            context,
                            settings: true,
                          ),
                          children: [
                            for (final setting in group)
                              OneUiListTile(
                                title: setting.label,
                                titleStyle: const TextStyle(fontSize: 17),
                                minHeight: 51,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 12,
                                ),
                                leadingGap: 14,
                                leading: _DashboardGlyph(
                                  icon: setting.icon,
                                  color: setting.color,
                                ),
                                onTap: switch (setting.label) {
                                  '연결' => () => _open(
                                    const GalaxyConnectionsPage(),
                                  ),
                                  '모드 및 루틴' => () => _open(
                                    const GalaxyModesDemo(),
                                  ),
                                  '소리 및 진동' => () => _open(
                                    GalaxySoundDemo(settings: _sound),
                                  ),
                                  '디스플레이' => () => _open(
                                    GalaxyDisplayDemo(
                                      settings: _display,
                                      onMode: widget.onMode,
                                    ),
                                  ),
                                  _ => null,
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// sec_top_level_settings → sec_ic_settings_* foreground vectors.
const _warranty = OneUiIconData(
  name: 'ic_warranty_and_care_heartshape',
  viewBoxWidth: 18.0,
  viewBoxHeight: 18.0,
  paths: [
    'M10.507,5.206C11.696,3.93 13.695,3.861 14.971,5.05C16.246,6.24 16.316,8.238 15.126,9.514L15.106,9.537L15.105,9.539C15.104,9.541 15.101,9.542 15.099,9.545C15.094,9.551 15.087,9.56 15.077,9.572C15.057,9.595 15.028,9.629 14.99,9.673C14.913,9.763 14.802,9.894 14.66,10.057C14.476,10.27 14.239,10.536 13.967,10.839C13.864,10.37 13.637,9.921 13.283,9.546L9.847,5.912L10.507,5.206Z',
    'M3.024,5.086C4.306,3.875 6.328,3.931 7.541,5.212L12.414,10.367C12.998,10.984 12.971,11.958 12.353,12.542L9.947,14.818C9.329,15.402 8.355,15.374 7.771,14.757L2.898,9.603C1.686,8.321 1.743,6.299 3.024,5.086Z',
  ],
);
const _devices = OneUiIconData(
  name: 'ic_general_device_rectangle_and_phone',
  viewBoxWidth: 18.0,
  viewBoxHeight: 18.0,
  paths: [
    'M14.4,6.557C15.146,6.557 15.75,7.162 15.75,7.907V13.898C15.75,14.644 15.146,15.248 14.4,15.248H11.109C10.364,15.248 9.76,14.644 9.76,13.898V7.907C9.76,7.162 10.364,6.557 11.109,6.557H14.4ZM11.869,2.76C12.614,2.76 13.219,3.365 13.219,4.11V5.375H11.109C9.714,5.375 8.578,6.511 8.578,7.906V10.86H3.6C2.854,10.859 2.25,10.256 2.25,9.51V4.11C2.25,3.365 2.854,2.76 3.6,2.76H11.869ZM12.75,7.83C12.377,7.83 12.075,8.132 12.075,8.505C12.075,8.878 12.377,9.18 12.75,9.18C13.123,9.18 13.425,8.878 13.425,8.505C13.425,8.132 13.123,7.83 12.75,7.83Z',
  ],
);
const _intelligence = OneUiIconData(
  name: 'intelligence_service',
  viewBoxWidth: 24.0,
  viewBoxHeight: 26.0,
  paths: [
    'M17.965,17.625C18.03,17.492 18.216,17.492 18.282,17.625L18.827,19.043L19.902,19.601C20.032,19.668 20.032,19.858 19.902,19.925L18.827,20.483L18.282,21.9C18.216,22.033 18.03,22.033 17.965,21.9L17.42,20.483L16.345,19.925C16.215,19.858 16.215,19.668 16.345,19.601L17.42,19.043L17.965,17.625ZM7.807,9.819C7.953,9.518 8.364,9.518 8.51,9.819L9.007,11.146L8.609,11.354C7.228,12.101 7.491,13.492 8.578,13.984L8.609,14.001L11.281,15.398L11.307,15.468L9.718,16.313L8.51,19.536C8.364,19.838 7.953,19.838 7.807,19.536L6.599,16.313L4.216,15.046C3.928,14.893 3.928,14.462 4.216,14.31L6.599,13.041L7.807,9.819ZM13.599,6.233C13.796,5.832 14.352,5.832 14.55,6.233L16.184,10.519L19.412,12.205C19.801,12.409 19.801,12.982 19.412,13.186L16.184,14.871L14.55,19.156C14.352,19.558 13.796,19.558 13.599,19.156L11.964,14.871L8.736,13.186C8.347,12.982 8.347,12.409 8.736,12.205L11.964,10.519L13.599,6.233ZM8.483,4.1C8.549,3.967 8.735,3.967 8.801,4.1L9.346,5.518L10.421,6.075C10.551,6.142 10.551,6.332 10.421,6.399L9.346,6.957L8.801,8.375C8.735,8.508 8.549,8.508 8.483,8.375L7.938,6.957L6.863,6.399C6.733,6.332 6.733,6.142 6.863,6.075L7.938,5.518L8.483,4.1Z',
  ],
);
const _routines = OneUiIconData(
  name: 'ic_routines_checkmark_dashed_arrow_trianglehead_clockwise',
  viewBoxWidth: 18.0,
  viewBoxHeight: 18.0,
  paths: [
    'M9.528,2.449C9.603,2.042 9.993,1.773 10.401,1.848C13.76,2.466 16.305,5.408 16.305,8.946C16.305,12.933 13.073,16.165 9.086,16.165C5.587,16.165 2.672,13.676 2.01,10.371H1.495C1.258,10.371 1.065,10.178 1.065,9.94C1.065,9.84 1.101,9.741 1.165,9.664L2.394,8.195C2.547,8.013 2.818,7.989 3,8.142C3.019,8.157 3.036,8.175 3.052,8.193L4.299,9.661C4.453,9.842 4.432,10.114 4.25,10.269C4.173,10.335 4.073,10.371 3.971,10.371H3.548C4.181,12.84 6.42,14.665 9.086,14.665C12.245,14.665 14.805,12.105 14.805,8.946C14.805,6.145 12.79,3.812 10.129,3.322C9.722,3.247 9.453,2.856 9.528,2.449ZM11.959,6.533C12.252,6.24 12.727,6.241 13.02,6.533C13.313,6.826 13.313,7.301 13.02,7.594L8.887,11.727C8.594,12.02 8.119,12.02 7.827,11.727L5.32,9.221C5.027,8.928 5.027,8.453 5.32,8.16C5.613,7.867 6.087,7.867 6.38,8.16L8.357,10.137L11.959,6.533ZM2.624,5.737C2.8,5.386 3.243,5.232 3.62,5.396C4.003,5.564 4.164,5.993 3.987,6.349C3.916,6.489 3.853,6.634 3.795,6.78C3.652,7.146 3.222,7.333 2.833,7.2C2.438,7.064 2.238,6.65 2.383,6.28C2.455,6.097 2.535,5.915 2.624,5.737ZM4.66,3.24C4.984,2.989 5.47,3.015 5.753,3.315C6.049,3.63 5.996,4.104 5.66,4.365C5.534,4.462 5.413,4.565 5.297,4.672C4.994,4.95 4.507,4.956 4.2,4.683C3.879,4.396 3.882,3.919 4.197,3.63C4.344,3.494 4.499,3.364 4.66,3.24ZM7.733,1.852C8.14,1.777 8.531,2.046 8.606,2.453C8.681,2.861 8.411,3.252 8.003,3.327C7.841,3.357 7.679,3.395 7.52,3.438C7.12,3.548 6.708,3.312 6.598,2.913C6.489,2.514 6.724,2.101 7.123,1.991C7.324,1.936 7.528,1.889 7.733,1.852Z',
  ],
);
const _wallpaper = OneUiIconData(
  name: 'ic_image_photo',
  viewBoxWidth: 18.0,
  viewBoxHeight: 18.0,
  paths: [
    'M13.5,3C14.328,3 15,3.672 15,4.5V13.5C15,14.291 14.388,14.939 13.612,14.996L13.5,15H4.5C3.672,15 3,14.328 3,13.5V4.5C3,3.672 3.672,3 4.5,3H13.5ZM11.498,8.962L8.975,11.434C8.828,11.578 8.587,11.578 8.439,11.434L7.412,10.429C7.124,10.147 6.666,10.143 6.372,10.419L4.125,12.417V13.5C4.125,13.707 4.293,13.875 4.5,13.875H13.5C13.707,13.875 13.875,13.707 13.875,13.5V10.312L12.56,8.973C12.27,8.677 11.794,8.671 11.498,8.962ZM6.412,5.25C5.771,5.25 5.25,5.771 5.25,6.412C5.25,7.054 5.771,7.575 6.412,7.575C7.054,7.575 7.575,7.054 7.575,6.412C7.575,5.771 7.054,5.25 6.412,5.25Z',
  ],
);
const _location = OneUiIconData(
  name: 'sec_ic_location',
  viewBoxWidth: 18.0,
  viewBoxHeight: 18.0,
  paths: [
    'M9,2.1C12.091,2.1 14.605,4.613 14.605,7.702C14.605,9.842 12.977,11.644 12.907,11.719L9.56,15.631C9.233,15.99 8.807,15.99 8.5,15.632L5.088,11.712C5.025,11.644 3.397,9.842 3.397,7.702C3.397,4.613 5.911,2.1 9,2.1ZM9,5.527C7.799,5.527 6.825,6.501 6.825,7.701C6.825,8.904 7.799,9.877 9,9.877C10.201,9.877 11.175,8.904 11.175,7.701C11.175,6.501 10.201,5.527 9,5.527Z',
  ],
);
const _about = OneUiIconData(
  name: 'ic_about_phone_info',
  viewBoxWidth: 20.0,
  viewBoxHeight: 20.0,
  fillEvenOdd: true,
  paths: [
    'M11.25,4.583C11.25,5.274 10.69,5.833 10,5.833C9.31,5.833 8.75,5.274 8.75,4.583C8.75,3.893 9.31,3.333 10,3.333C10.69,3.333 11.25,3.893 11.25,4.583ZM11.332,8.333C11.332,7.827 10.922,7.417 10.415,7.417H8.749C8.242,7.417 7.832,7.827 7.832,8.333L7.837,8.433C7.887,8.893 8.276,9.25 8.749,9.25H9.498L9.499,15.833C9.499,16.34 9.909,16.75 10.415,16.75C10.922,16.75 11.332,16.34 11.332,15.833V8.333Z',
  ],
);

class _DashboardGlyph extends StatelessWidget {
  const _DashboardGlyph({required this.icon, required this.color});
  final OneUiIconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ai = icon == _intelligence;
    final size = ai
        ? 26 * 26 / 28
        : icon == OneUiIcons.wifi || icon == OneUiIcons.lock || icon == _about
        ? 20.0
        : 18.0;
    return ExcludeSemantics(
      child: Container(
        width: 26,
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: ai ? null : color,
          // oval's two gradients share a 28×28 viewport, fit into 26dp.
          gradient: ai
              ? const LinearGradient(
                  begin: Alignment(-20.573 / 14 - 1, 15.379 / 14 - 1),
                  end: Alignment(15.144 / 14 - 1, 52.71 / 14 - 1),
                  colors: [
                    Color(0xFF7634FF),
                    Color(0xFF1CA7FF),
                    Color(0xFF43F2A9),
                  ],
                  stops: [0, .639, .999],
                )
              : null,
        ),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: ai
                ? const RadialGradient(
                    center: Alignment(-8.456 / 14 - 1, 38.768 / 14 - 1),
                    radius: 20 / 28,
                    colors: [Color(0xFF6CFF00), Color(0x02B7FF81)],
                  )
                : null,
          ),
          child: OneUiIcon(
            icon,
            size: size,
            color: icon == _warranty
                ? const Color(0xFFFAFAFA)
                : const Color(0xFFFCFCFF),
          ),
        ),
      ),
    );
  }
}

// sec_ic_samsung_account_default, 60dp background plus centered 36dp layer.
class _AccountAvatar extends CustomPainter {
  const _AccountAvatar();
  static final _shade = parseOneUiSvgPath(
    'M60,30C60.01,21.9 56.732,14.142 50.917,8.5C41.932,13.083 42.6,28.532 27.4,38.425C19.3,43.7 11.2,45.443 4.392,45.635C9.292,53.65 17.86,59.185 27.75,59.917L32.25,59.917C47.765,58.768 60,45.807 60,30Z',
  );
  static final _profile = parseOneUiSvgPath(
    'M17.999,6C21.038,6 23.502,8.463 23.502,11.503C23.502,14.542 21.038,17.005 17.999,17.005C14.961,17.005 12.497,14.542 12.497,11.503C12.497,8.463 14.961,6 17.999,6ZM7.688,28.5V27.356C7.688,23.208 12.304,19.361 17.999,19.361C23.694,19.361 28.313,23.208 28.313,27.356V28.5C28.313,29.329 27.641,30 26.813,30H9.188C8.359,30 7.688,29.329 7.688,28.5Z',
  );
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 60, size.height / 60);
    canvas.drawCircle(
      const Offset(30, 30),
      30,
      Paint()..color = const Color(0xFF94B4F2),
    );
    canvas.drawPath(
      _shade,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(59.109, -1.222),
          const Offset(19.156, 58.129),
          const [Color(0xFF7B99DC), Color(0xFF94B4F2), Color(0xFF8AA9E9)],
          const [0, .5, 1],
        ),
    );
    canvas.translate(12, 12);
    canvas.drawPath(_profile, Paint()..color = const Color(0xFFFFFFFF));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AccountAvatar oldDelegate) => false;
}

class _RoundGlyph extends StatelessWidget {
  const _RoundGlyph({
    required this.icon,
    required this.color,
    this.background,
    required this.diameter,
    required this.size,
  });

  final OneUiIconData icon;
  final Color color;
  final Color? background;
  final double diameter;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: diameter,
      height: diameter,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: background == null ? color : null,
        gradient: background == null
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [background!, color],
              ),
      ),
      child: OneUiIcon(icon, size: size, color: OneUiColors.white),
    ),
  );
}

class GalaxyHealthDemo extends StatefulWidget {
  const GalaxyHealthDemo({super.key});

  @override
  State<GalaxyHealthDemo> createState() => _GalaxyHealthDemoState();
}

Color _metricSurface(OneUiThemeData theme) =>
    theme.isDark ? const Color(0xCC17171A) : const Color(0xCCFCFCFF);

class _GalaxyHealthDemoState extends State<GalaxyHealthDemo>
    with SingleTickerProviderStateMixin {
  Set<String> _hiddenTiles = {};
  void _saveHiddenTiles(Set<String> hidden) =>
      setState(() => _hiddenTiles = hidden);

  static const _green = Color(0xFF16805F);
  static const _blue = Color(0xFF326EC9);

  static const _steps = OneUiIconData(
    name: 'Walking shoe',
    paths: [
      'M14.3 1.5C14.8 1.1 15.4 1.4 15.9 2L21.6 8.5Q23.6 11 21.4 13.3'
          'L13 21.7Q11.8 23 9.3 23H3Q.5 23 1.1 20.5C1.4 18 3.6 16 6.3 15.8'
          'L9.8 14.8L7.1 12.2Q6.1 10.6 7.8 10.1L11.6 13L13.1 11.3'
          'L8.9 8.2Q8 6.8 9.6 6.4C13.4 7.4 14.2 4.9 14.3 1.5Z',
    ],
  );
  static const _energy = OneUiIconData(
    name: 'Active calories',
    paths: [
      'M10.8 1.2Q11.7.4 12.8 1.4C15 4.4 16.3 7 16.6 9.4L18.6 7.2'
          'C23 12.8 22 20.5 15.4 22.7C18.8 19 14.8 14.5 12.6 11.3'
          'Q12 10.4 11.4 11.3C9 14.8 5.6 18.7 8.6 22.7C.4 20 2.3 10.4 10.8 1.2Z',
    ],
  );
  static const _activity = OneUiActivityRings(
    steps: 6420 / 8000,
    activeTime: 42 / 60,
    calories: 171 / 300,
    semanticsLabel: '걸음 수 목표 80%, 활동 시간 목표 70%, 활동 칼로리 목표 57%',
  );
  static const _water = OneUiIconData(
    name: 'Water',
    paths: ['M5 4 H19 L17 20 H7 Z M6 10 Q9 8.5 12 10 Q15 11.5 18 10'],
    strokePathIndices: [0],
  );

  static const _categories = [
    OneUiNavigationDestination(
      label: '즐겨찾기',
      icon: OneUiAppTabIcons.healthFavorites,
      selectedIcon: OneUiAppTabIcons.healthFavoritesSelected,
    ),
    OneUiNavigationDestination(
      label: '활동',
      icon: OneUiAppTabIcons.healthActivity,
      selectedIcon: OneUiAppTabIcons.healthActivitySelected,
    ),
    OneUiNavigationDestination(
      label: '수면',
      icon: OneUiAppTabIcons.healthSleep,
      selectedIcon: OneUiAppTabIcons.healthSleepSelected,
    ),
    OneUiNavigationDestination(
      label: '생체 징후',
      icon: OneUiAppTabIcons.healthVitals,
      selectedIcon: OneUiAppTabIcons.healthVitalsSelected,
    ),
    OneUiNavigationDestination(
      label: '마음챙김',
      icon: OneUiAppTabIcons.healthMindfulness,
      selectedIcon: OneUiAppTabIcons.healthMindfulnessSelected,
    ),
    OneUiNavigationDestination(
      label: '식이 관리',
      icon: OneUiAppTabIcons.healthDiet,
      selectedIcon: OneUiAppTabIcons.healthDietSelected,
    ),
  ];

  int _tab = 0;
  int _category = 0;
  int _recordedWater = 2;
  DateTime? _lastRefresh;

  String get _sampleCaption {
    final time = _lastRefresh;
    if (time == null) return '예시 데이터';
    return '예시 데이터 · ${galaxyDigits(time.hour)}:${galaxyDigits(time.minute)} 업데이트';
  }

  Future<void> _refreshDashboard() async {
    // Demonstrate a local refresh without accessing any health provider.
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (mounted) {
      setState(
        () => _lastRefresh = WidgetsBinding.instance.samplingClock
            .now()
            .toLocal(),
      );
    }
  }

  final _visited = <int>{0};
  final _feed = ScrollController();
  final _services = ScrollController();
  final _programs = ScrollController();

  ScrollController? get _activeFeed => switch (_tab) {
    0 => _feed,
    2 => _services,
    3 => _programs,
    _ => null,
  };

  final _menuBackdrop = BackdropKey();

  // On the S25 the selected icon changes one frame before the Activity
  // summary disappears. The remaining tiles fade out before Favorites enters.
  // Keep the category strip mounted and swap the lists only at zero opacity.
  static const _returnMs = 330;
  static const _swapAt = 130 / _returnMs;
  bool _leavingActivity = false;
  late final AnimationController _returnToFavorites =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: _returnMs),
        value: 1,
      )..addListener(() {
        if (_leavingActivity && _returnToFavorites.value >= _swapAt) {
          setState(() => _leavingActivity = false);
        }
      });
  Animation<double> _fadeOut(int startMs, int endMs) =>
      _returnToFavorites.drive(
        Tween<double>(begin: 1, end: 0).chain(
          CurveTween(
            curve: Interval(
              startMs / _returnMs,
              endMs / _returnMs,
              curve: Curves.easeInOut,
            ),
          ),
        ),
      );
  late final _summaryOpacity = _fadeOut(0, 8);
  late final _activityOpacity = _fadeOut(20, 124);
  late final _favoritesOpacity = _returnToFavorites.drive(
    CurveTween(curve: const Interval(_swapAt, 1, curve: Curves.easeInOut)),
  );

  void _finishReturn() {
    _leavingActivity = false;
    _returnToFavorites.value = 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (OneUiMotion.reduceMotionOf(context)) _finishReturn();
  }

  @override
  void dispose() {
    _returnToFavorites.dispose();
    _feed.dispose();
    _services.dispose();
    _programs.dispose();
    super.dispose();
  }

  void _rewind() {
    final feed = _activeFeed;
    if (feed == null || !feed.hasClients) return;
    if (OneUiMotion.reduceMotionOf(context)) {
      feed.jumpTo(0);
    } else {
      feed.animateTo(
        0,
        duration: OneUiMotion.medium,
        curve: OneUiMotion.standard,
      );
    }
  }

  void _openCategory(int index) {
    if (_category == index) {
      _rewind();
      return;
    }
    // A tile might open another category from far down the dashboard.
    // Keep the fixed header and reveal the target category's heading.
    if (_feed.hasClients) _feed.jumpTo(0);
    final returning =
        _category == 1 && index == 0 && !OneUiMotion.reduceMotionOf(context);
    setState(() {
      _category = index;
      if (returning) {
        _leavingActivity = true;
        _returnToFavorites.forward(from: 0);
      } else {
        _finishReturn();
      }
    });
  }

  void _openTab(int index) {
    if (index == _tab) {
      _rewind();
      return;
    }
    setState(() {
      _finishReturn();
      _tab = index;
      _visited.add(index);
    });
  }

  Future<void> _addRecord() async {
    final water = await showOneUiBottomSheet<bool>(
      context: context,
      builder: (sheetContext) => OneUiBottomSheet(
        title: '활동 기록 추가',
        child: OneUiCardGroup(
          children: [
            OneUiListTile(
              title: '물 한 잔 추가',
              titleStyle: const TextStyle(fontSize: 14),
              subtitle: '250mL',
              leading: const GalaxyGlyph(icon: OneUiIcons.add, accent: _blue),
              onTap: () => Navigator.pop(sheetContext, true),
            ),
          ],
        ),
      ),
    );
    if (mounted && water == true) setState(() => _recordedWater++);
  }

  void _wearable() => _showInfo('연결된 기기', '연결된 웨어러블이 없어요.');

  void _about() =>
      _showInfo('Samsung Health 예제', '이 화면의 건강 지표와 활동 기록은 샘플 데이터입니다.');

  void _showInfo(String title, String description) => showOneUiDialog<void>(
    context: context,
    builder: (context) => OneUiDialog(
      title: title,
      description: description,
      actions: [
        OneUiDialogAction(
          label: '확인',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );

  Future<void> _profile() =>
      pushGalaxyScreen<void>(context, Builder(builder: _profilePage));

  Widget _profilePage(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return GalaxyScreen(
      title: '내 페이지',
      // Samsung Health selects baseui_actionbar_height independently of
      // the standard Settings toolbar height.
      toolbarHeight: landscape ? (size.width >= 580 ? 64 : 56) : 60,
      titleStyle: TextStyle(
        fontSize: landscape ? (size.width >= 580 ? 21 : 19) : 20,
        fontWeight: FontWeight.w600,
      ),
      body: _section(
        title: '내 건강 목표',
        icon: OneUiIcons.profile,
        tiles: [
          const _HealthMetric(
            title: '걸음 수',
            value: Text('8,000걸음'),
            detail: '하루 목표',
            icon: OneUiIcons.flag,
            accent: _green,
          ),
          const SizedBox(height: 12),
          OneUiCard(
            padding: EdgeInsets.zero,
            child: OneUiListTile(
              standalone: false,
              title: '앱 안내',
              titleStyle: const TextStyle(fontSize: 17),
              trailing: const OneUiChevron(),
              onTap: _about,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _menu() async {
    final canGoBack = Navigator.canPop(context);
    final action = await showOneUiSelectionMenu<String>(
      context: context,
      options: [
        const OneUiSelectionOption(value: 'device', label: '연결된 기기'),
        const OneUiSelectionOption(value: 'about', label: '앱 안내'),
        if (canGoBack) const OneUiSelectionOption(value: 'back', label: '뒤로'),
      ],
    );
    if (!mounted) return;
    if (action == 'device') _wearable();
    if (action == 'about') _about();
    if (action == 'back') Navigator.maybePop(context);
  }

  Future<void> _filterFitness() async {
    final result = await showOneUiSelectionMenu<int>(
      context: context,
      title: '필터',
      options: const [
        OneUiSelectionOption(value: 0, label: '운동 프로그램'),
        OneUiSelectionOption(value: 1, label: '운동 클래스'),
      ],
    );
    if (!mounted || result == null) return;
    if (result == 0) {
      _allWorkouts('운동 프로그램', _walks);
    } else {
      _allWorkouts('운동 클래스', _classes);
    }
  }

  @override
  Widget build(BuildContext context) {
    final home = _tab == 0;
    final insets = MediaQuery.paddingOf(context);
    Widget scaffold(Color top, Color bottom) => OneUiScaffold(
      extendBody: true,
      useSafeArea: false,
      extendBodyBehindAppBar: _activeFeed != null,
      backgroundColor: home ? const Color(0x00000000) : null,
      appBar: _toolbar(insets.top, top),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: SizedBox.expand(
                  child: _tab < 2
                      ? (_tab == 0 ? _home(insets) : _together())
                      : ScrollConfiguration(
                          // Large artwork under two floating controls makes
                          // a second full-screen distortion pass expensive.
                          behavior: const OneUiScrollBehavior(
                            useTransformStretch: true,
                          ),
                          child: _tab == 2
                              ? _discover(insets)
                              : _fitness(insets),
                        ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: insets.bottom,
              // 56 dp dock, 8 dp app-tab margins and the 30/6 dp outer padding.
              height: 108,
              child: IgnorePointer(child: _bottomFade(bottom)),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(top: false, child: _bottomBar()),
    );
    return _HealthBackdrop(builder: scaffold);
  }

  // The toolbar and dock sample the same backdrop. Paint the lower fade
  // before either filter so both see the same scrolling content.
  Widget _bottomFade(Color bottom) {
    final theme = OneUiTheme.of(context);
    final shadow = _tab == 0 ? bottom : theme.colorScheme.background;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, .2, .6, 1],
          colors: [
            for (final alpha in const [0.0, .15, .63, 1.0])
              shadow.withValues(alpha: alpha),
          ],
        ),
      ),
    );
  }

  Widget _bottomBar() {
    final theme = OneUiTheme.of(context);
    final dark = theme.isDark;
    const badge = OneUiBadge.navigation(semanticLabel: '새 소식');
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 30, 8, 6),
      child: OneUiNavigationBar(
        style: OneUiNavigationBarStyle.appTabs,
        backdropGroupKey: _menuBackdrop,
        unselectedColor: dark ? OneUiColors.lightContainerBackground : null,
        backgroundTint: Color(dark ? 0xFF010101 : 0xFFF1F1F3),
        showGradientOverflow: false,
        destinations: [
          const OneUiNavigationDestination(
            label: '홈',
            icon: OneUiAppTabIcons.healthHome,
            selectedIcon: OneUiAppTabIcons.healthHomeSelected,
          ),
          const OneUiNavigationDestination(
            label: '투게더',
            icon: OneUiAppTabIcons.healthTogether,
            selectedIcon: OneUiAppTabIcons.healthTogetherSelected,
          ),
          OneUiNavigationDestination(
            label: '발견',
            icon: OneUiAppTabIcons.healthDiscover,
            selectedIcon: OneUiAppTabIcons.healthDiscoverSelected,
            badge: _visited.contains(2) ? null : badge,
          ),
          OneUiNavigationDestination(
            label: '피트니스',
            icon: OneUiAppTabIcons.healthFitness,
            selectedIcon: OneUiAppTabIcons.healthFitnessSelected,
            badge: _visited.contains(3) ? null : badge,
          ),
        ],
        selectedIndex: _tab,
        onDestinationSelected: _openTab,
        fabIcon: OneUiAppTabIcons.healthQuickAdd,
        onFabPressed: _quickAdd,
        fabSemanticLabel: '빠른 추가',
      ),
    );
  }

  Widget _toolbar(double top, Color shade) {
    final theme = OneUiTheme.of(context);
    final home = _tab == 0;
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (home)
          OneUiIconButton(
            iconWidget: const _RoundGlyph(
              icon: OneUiIcons.profile,
              color: Color(0xFF38866E),
              background: Color(0xFF82D5B3),
              diameter: 24,
              size: 16,
            ),
            tooltip: '프로필',
            size: 40,
            onPressed: _profile,
          ),
        if (_tab == 3) ...[
          OneUiIconButton(
            icon: OneUiIcons.heartOutline,
            tooltip: '즐겨찾기',
            size: 48,
            onPressed: () =>
                _allWorkouts('즐겨찾기', [_walks.first, _classes.first]),
          ),
          OneUiIconButton(
            icon: OneUiIcons.filter,
            tooltip: '필터',
            size: 40,
            onPressed: _filterFitness,
          ),
        ],
        OneUiIconButton(
          iconWidget: Transform.translate(
            offset: const Offset(-4.5, 0),
            child: const OneUiBadge(
              offset: Offset(3.5, -1.5),
              backgroundColor: OneUiColors.badgeBackground,
              child: OneUiIcon(OneUiIcons.moreVert, size: 24),
            ),
          ),
          tooltip: '더보기',
          size: 40,
          onPressed: _menu,
        ),
      ],
    );
    final title = Semantics(
      header: true,
      label: home ? '삼성 헬스' : null,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: home
            ? CustomPaint(
                size: const Size(146, 20),
                painter: _HealthWordmark(
                  theme.isDark
                      ? const Color(0xfffcfcff)
                      : theme.colorScheme.onSurface,
                ),
              )
            : Text(
                const ['투게더', '발견', '피트니스'][_tab - 1],
                maxLines: 1,
                style: theme.textTheme.subheadingEmphasised.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0,
                ),
              ),
      ),
    );
    return _HealthToolbar(
      title: title,
      shade: home ? shade : theme.colorScheme.background,
      overSky: home,
      controls: controls,
      scrollController: _activeFeed,
      backdropGroupKey: _menuBackdrop,
      topInset: top,
      titleInset: _tab == 1 ? 28 : 24,
    );
  }

  Widget _section({
    required String title,
    required OneUiIconData icon,
    required List<Widget> tiles,
  }) => GalaxyList(
    key: PageStorageKey(title),
    reserveFab: true,
    children: [
      Row(
        children: [
          GalaxyGlyph(icon: icon, accent: _green),
          const SizedBox(width: 8),
          Expanded(child: OneUiSectionHeader(title: title)),
        ],
      ),
      const SizedBox(height: 12),
      ...tiles,
    ],
  );

  Widget _home(EdgeInsets insets) => OneUiRefreshIndicator(
    onRefresh: _refreshDashboard,
    semanticsLabel: '새로고침 중',
    refreshActionLabel: '새로고침',
    displacement: insets.top + 64 + 40,
    child: ListView(
      key: const PageStorageKey('health-dashboard'),
      controller: _feed,
      padding: EdgeInsets.fromLTRB(
        12,
        insets.top + 74,
        12,
        insets.bottom + 104,
      ),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: OneUiIconTabBar(
              destinations: _categories,
              selectedIndex: _category,
              onDestinationSelected: _openCategory,
            ),
          ),
        ),
        const SizedBox(height: 20),
        if (_leavingActivity)
          for (final tile in _pillarContents(
            1,
            summaryOpacity: _summaryOpacity,
          ))
            ExcludeSemantics(
              child: IgnorePointer(
                child: FadeTransition(opacity: _activityOpacity, child: tile),
              ),
            )
        else if (_category == 0)
          for (final tile in _favorites())
            FadeTransition(opacity: _favoritesOpacity, child: tile)
        else
          ..._pillarContents(_category),
      ],
    ),
  );
}

// The logo and category row leave the screen independently. Only the actions
// stay pinned, with the same bounds and hit targets throughout the transition.
class _HealthToolbar extends StatefulWidget {
  const _HealthToolbar({
    required this.title,
    required this.shade,
    required this.overSky,
    required this.controls,
    required this.scrollController,
    required this.backdropGroupKey,
    required this.titleInset,
    required this.topInset,
  });

  final Widget title;
  final Color shade;
  final bool overSky;
  final Widget controls;
  final ScrollController? scrollController;
  final BackdropKey backdropGroupKey;
  final double titleInset;
  final double topInset;

  @override
  State<_HealthToolbar> createState() => _HealthToolbarState();
}

class _HealthToolbarState extends State<_HealthToolbar> {
  bool _floating = false;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  void _listen() {
    widget.scrollController?.addListener(_sync);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sync();
    });
  }

  @override
  void didUpdateWidget(_HealthToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.scrollController != oldWidget.scrollController) {
      oldWidget.scrollController?.removeListener(_sync);
      _floating = false;
      _listen();
    }
  }

  void _sync() {
    final raised =
        widget.scrollController?.positions.any(
          (position) => position.hasPixels && position.pixels > 0,
        ) ??
        false;
    if (_floating != raised) setState(() => _floating = raised);
  }

  @override
  void dispose() {
    widget.scrollController?.removeListener(_sync);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final shade = widget.shade;
    // Animate just the tint over the dock's shared blur. No additional
    // opacity layer or isolated filter pass is needed when dragging.
    final filtered =
        widget.scrollController != null &&
        theme.blurEnabled &&
        !MediaQuery.highContrastOf(context);
    final tint = switch ((theme.isDark, widget.overSky)) {
      (false, _) => const Color(0xD9FCFCFF),
      (true, true) => const Color(0xB919161F),
      (true, false) => const Color(0xE4202021),
    };
    return SizedBox(
      height: widget.topInset + 64,
      child: TweenAnimationBuilder<double>(
        duration: OneUiMotion.resolveDuration(
          context,
          const Duration(milliseconds: 100),
        ),
        tween: Tween(end: _floating ? 1.0 : 0.0),
        curve: OneUiMotion.standard,
        builder: (context, progress, _) => Stack(
          fit: StackFit.expand,
          children: [
            if (progress > 0)
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        shade.withValues(alpha: progress),
                        shade.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            SafeArea(
              top: false,
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      widget.titleInset,
                      widget.topInset + 4,
                      12,
                      0,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Opacity(
                              opacity: 1 - progress,
                              child: widget.title,
                            ),
                          ),
                        ),
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            if (progress > 0 || (filtered && !widget.overSky))
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: Opacity(
                                    opacity: filtered ? 1 : progress,
                                    child: OneUiBlurSurface(
                                      enableBlur: filtered,
                                      shape: const StadiumBorder(),
                                      color: filtered
                                          ? tint.withValues(
                                              alpha: tint.a * progress,
                                            )
                                          : tint,
                                      backdropGroupKey: widget.backdropGroupKey,
                                      sigma: OneUiBlur.navigationSigma,
                                      child: progress == 0
                                          ? ColoredBox(color: shade)
                                          : const SizedBox.expand(),
                                    ),
                                  ),
                                ),
                              ),
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: 8,
                              ),
                              child: SizedBox(
                                height: 48,
                                child: widget.controls,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HealthValue extends StatelessWidget {
  const _HealthValue(
    this.value,
    this.unit, {
    required this.size,
    this.unitSize = 14,
    this.weight = FontWeight.w600,
    this.unitWeight,
    this.color,
    this.unitColor,
  });

  final String value;
  final String unit;
  final double size;
  final double unitSize;
  final FontWeight weight;
  final FontWeight? unitWeight;
  final Color? color;
  final Color? unitColor;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: value,
      children: [
        TextSpan(
          text: unit,
          style: TextStyle(
            fontSize: unitSize,
            fontWeight: unitWeight,
            color: unitColor,
          ),
        ),
      ],
    ),
    style: OneUiTheme.of(context).textTheme.subheadingEmphasised
        .copyWith(fontSize: size, fontWeight: weight, color: color),
  );
}

class _EnergyMetricCard extends StatelessWidget {
  const _EnergyMetricCard();

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final readout = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '82점',
          style: theme.textTheme.title.copyWith(
            fontSize: 44,
            fontWeight: FontWeight.w600,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 6),
        Text('지난 7일 평균 79점', style: theme.textTheme.caption),
      ],
    );
    return OneUiContainer(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(22)),
      ),
      padding: const EdgeInsets.all(18),
      color: _metricSurface(theme),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 126),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 230 ||
                MediaQuery.textScalerOf(context).scale(16) > 24) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  readout,
                  const SizedBox(height: 14),
                  const _EnergyWeekChart(),
                ],
              );
            }
            return Align(
              alignment: AlignmentDirectional.bottomStart,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: readout),
                  const SizedBox(width: 12),
                  const _EnergyWeekChart(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _EnergyWeekChart extends StatelessWidget {
  const _EnergyWeekChart();

  static const _scores = [69, 77, 85, 73, 81, 86, 82];

  // VitalityTileWeeklyChartView (mz90) and its observer (ty90).
  static Color _level(int score, bool dark) => Color(switch (score) {
    < 60 => dark ? 0xffff7419 : 0xffff783c,
    < 75 => dark ? 0xffffec16 : 0xfff7b500,
    < 85 => dark ? 0xff46cd12 : 0xff3cb50d,
    _ => dark ? 0xff049fff : 0xff3fa2ff,
  });

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final track = Color(theme.isDark ? 0xff4d4d52 : 0xffededf0);
    return Semantics(
      label: '지난 7일 에너지 점수',
      value: _scores.map((score) => '$score점').join(', '),
      excludeSemantics: true,
      child: SizedBox(
        width: 132,
        height: 77,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final (day, score) in _scores.indexed)
              SizedBox(
                width: 14,
                child: Column(
                  children: [
                    Container(
                      width: 12,
                      height: 58,
                      alignment: Alignment(0, 1 - 2 * score / 100),
                      decoration: BoxDecoration(
                        color: track,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _level(score, theme.isDark),
                        ),
                        child: const SizedBox.square(dimension: 12),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${day + 1}',
                          style: theme.textTheme.caption.copyWith(fontSize: 10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SleepDuration extends StatelessWidget {
  const _SleepDuration({required this.wide});

  final bool wide;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const duration = '7시간 20분';
      final style = DefaultTextStyle.of(context).style;
      // Match the XML presets at baseline scale. Let larger accessibility text
      // wrap instead of undoing the user's scaling in the fitting calculation.
      final painter = TextPainter(
        textDirection: Directionality.of(context),
        locale: Localizations.maybeLocaleOf(context),
      );
      var size = 11.0;
      for (final candidate in [if (wide) 28.0, 24.0, 20.0, 18.0, 14.0]) {
        painter.text = TextSpan(
          text: duration,
          style: style.copyWith(fontSize: candidate),
        );
        painter.layout();
        if (painter.width <= constraints.maxWidth) {
          size = candidate;
          break;
        }
      }
      painter.dispose();
      return Text(duration, style: style.copyWith(fontSize: size));
    },
  );
}

class _HealthMetric extends StatelessWidget {
  const _HealthMetric({
    this.title,
    this.titleStyle,
    required this.value,
    required this.detail,
    this.detailStyle,
    required this.icon,
    required this.accent,
    this.progress,
  });

  final String? title;
  final TextStyle? titleStyle;
  final Widget value;
  final String detail;
  final TextStyle? detailStyle;
  final OneUiIconData icon;
  final Color accent;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 124),
      child: OneUiCard(
        color: _metricSurface(theme),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GalaxyGlyph(icon: icon, accent: accent, size: 30),
                if (title case final title?) ...[
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      title,
                      style: theme.textTheme.labelLarge.merge(titleStyle),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 9),
            DefaultTextStyle(
              style: theme.textTheme.subheadingEmphasised,
              child: value,
            ),
            const SizedBox(height: 3),
            Text(detail, style: theme.textTheme.caption.merge(detailStyle)),
            if (progress case final value?) ...[
              const SizedBox(height: 9),
              OneUiLinearProgressIndicator(value: value, color: accent),
            ],
          ],
        ),
      ),
    );
  }
}
