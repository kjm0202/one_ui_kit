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
  static const _blue = Color(0xFF326EC9);
  static const _green = Color(0xFF287659);
  static const _purple = Color(0xFF6554AC);
  static const _orange = Color(0xFFAE5F26);

  static const _groups = <List<_SettingRow>>[
    [
      (
        label: '보증 및 케어',
        keywords: '기기 지원 보증',
        icon: OneUiIcons.heart,
        color: _green,
      ),
    ],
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
        icon: OneUiIcons.link,
        color: _blue,
      ),
    ],
    [
      (
        label: 'Galaxy AI',
        keywords: '갤럭시 인공지능',
        icon: OneUiIcons.ai,
        color: _blue,
      ),
      (
        label: '모드 및 루틴',
        keywords: '일상 자동화',
        icon: OneUiIcons.time,
        color: _purple,
      ),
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
        color: _green,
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
        icon: OneUiIcons.palette,
        color: _purple,
      ),
      (label: '홈 화면', keywords: '앱스 화면', icon: OneUiIcons.apps, color: _blue),
      (
        label: '잠금화면 및 AOD',
        keywords: '시계 화면 잠금',
        icon: OneUiIcons.lockOutline,
        color: _purple,
      ),
      (
        label: '보안 및 개인정보 보호',
        keywords: '권한 개인정보',
        icon: OneUiIcons.privacy,
        color: _blue,
      ),
      (
        label: '위치',
        keywords: '위치 서비스',
        icon: OneUiIcons.locationOutline,
        color: _green,
      ),
    ],
    [
      (
        label: '애플리케이션',
        keywords: '앱 관리',
        icon: OneUiIcons.appsOutline,
        color: _blue,
      ),
      (
        label: '일반',
        keywords: '언어 날짜 및 시간',
        icon: OneUiIcons.tune,
        color: _purple,
      ),
      (
        label: '접근성',
        keywords: '시각 청각 보조',
        icon: OneUiIcons.accessibility,
        color: _blue,
      ),
      (
        label: '휴대전화 정보',
        keywords: '기기 이름 모델',
        icon: OneUiIcons.infoOutline,
        color: _green,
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
                            trailing: const _RoundGlyph(
                              icon: OneUiIcons.profile,
                              color: Color(0xFF7797CA),
                              background: Color(0xFF9BB7E5),
                              diameter: 65,
                              size: 38,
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
                          dividerThickness:
                              1 / MediaQuery.devicePixelRatioOf(context),
                          children: [
                            for (final setting in group)
                              OneUiListTile(
                                title: setting.label,
                                titleStyle: const TextStyle(fontSize: 17),
                                minHeight:
                                    52 -
                                    1 / MediaQuery.devicePixelRatioOf(context),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 8,
                                ),
                                leadingGap: 14,
                                leading: _RoundGlyph(
                                  icon: setting.icon,
                                  color: setting.color,
                                  diameter: 26,
                                  size: 19,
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
            final chartWidth = (constraints.maxWidth * .43).clamp(0.0, 164.0);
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
            return Row(
              children: [
                Expanded(child: readout),
                const SizedBox(width: 12),
                SizedBox(width: chartWidth, child: const _EnergyWeekChart()),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EnergyWeekChart extends StatelessWidget {
  const _EnergyWeekChart();

  static const _scores = [
    (69, Color(0xFFEE853B)),
    (77, Color(0xFF9BBF26)),
    (85, Color(0xFF38A9EB)),
    (73, Color(0xFFE5B936)),
    (81, Color(0xFF68B432)),
    (86, Color(0xFF38A9EB)),
    (82, Color(0xFF68B432)),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final track = theme.colorScheme.onSurface.withValues(
      alpha: theme.isDark ? .12 : .065,
    );
    return Semantics(
      label: '지난 7일 에너지 점수',
      value: _scores.map((sample) => '${sample.$1}점').join(', '),
      excludeSemantics: true,
      child: Row(
        children: [
          for (final (day, (score, color)) in _scores.indexed)
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 11,
                    height: 62,
                    alignment: Alignment(0, 1 - 2 * (score - 60) / 30),
                    decoration: BoxDecoration(
                      color: track,
                      borderRadius: OneUiRadius.pillBorder,
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                      ),
                      child: const SizedBox.square(dimension: 11),
                    ),
                  ),
                  const SizedBox(height: 5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${day + 1}',
                      style: theme.textTheme.caption.copyWith(fontSize: 10),
                    ),
                  ),
                ],
              ),
            ),
        ],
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
