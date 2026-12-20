import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import 'galaxy_screen.dart';

class GalaxyModesDemo extends StatefulWidget {
  const GalaxyModesDemo({super.key});

  @override
  State<GalaxyModesDemo> createState() => _GalaxyModesDemoState();
}

class _Preset {
  const _Preset(
    this.title,
    this.icon,
    this.color,
    this.action, {
    this.condition,
  });

  final String title;
  final OneUiIconData icon;
  final Color color;
  final String action;
  final String? condition;
}

const _bed = OneUiIconData(
  name: 'modeBed',
  paths: [
    'M2 7h2v8h16v-1c0-2-1-4-4-4h-5v4H5V8H2z M2 16h20v4h-2v-2H4v2H2z',
    'M7.5 9c2.7 0 2.7 4 0 4s-2.7-4 0-4z',
  ],
);
const _cinema = OneUiIconData(
  name: 'modeCinema',
  paths: [
    'M3 6.4l3.8-.7 2.7 3.5-5.7 1z M8.5 5.4l4.4-.8 2.7 3.5-4.4.8z '
        'M14.7 4.3l5.4-1 .8 4-3.5.6z M4 11h17v8q0 2-2 2H6q-2 0-2-2z',
  ],
);
const _car = OneUiIconData(
  name: 'modeCar',
  paths: [
    'M6 5h12l3 7v7h-2v2h-3v-2H8v2H5v-2H3v-7z M7 7l-2 5h14l-2-5z '
        'M6 14c1.9 0 1.9 2.8 0 2.8s-1.9-2.8 0-2.8z '
        'M18 14c1.9 0 1.9 2.8 0 2.8s-1.9-2.8 0-2.8z',
  ],
  fillEvenOdd: true,
);
const _runner = OneUiIconData(
  name: 'modeExercise',
  paths: [
    'M15 2c3 0 3 4.4 0 4.4S12 2 15 2z',
    'M4 11l4-4 5 1 3 5 4 1m-7-6-4 7 5 2 3 5m-8-7-2 4H2',
  ],
  strokePathIndices: [1],
  strokeWidth: 2.7,
);
const _work = OneUiIconData(
  name: 'modeWork',
  paths: [
    'M8 6V4q0-2 2-2h4q2 0 2 2v2h4q2 0 2 2v4H2V8q0-2 2-2z '
        'M10 6h4V4h-4z M2 14h9v1h2v-1h9v5q0 2-2 2H4q-2 0-2-2z',
  ],
  fillEvenOdd: true,
);

const _modes = [
  _Preset('수면', _bed, Color(0xFF486EC6), '방해 금지 및 흑백 화면'),
  _Preset('영화관', _cinema, Color(0xFFC05349), '무음 및 방해 금지'),
  _Preset('운전', _car, Color(0xFF409FD1), '알림 소리 끄기'),
  _Preset('운동', _runner, Color(0xFF60AD70), '미디어 음량 높이기'),
  _Preset('휴식', OneUiIcons.heart, Color(0xFFAB75B5), '편안하게 화면 보기'),
  _Preset('업무', _work, Color(0xFF3A9399), '방해 금지 켜기'),
];
const _routines = [
  _Preset(
    '잠들기 전',
    _bed,
    Color(0xFF486EC6),
    '화면 밝기 낮추기',
    condition: '매일 오후 10시',
  ),
  _Preset(
    '출근',
    _work,
    Color(0xFFCD9046),
    '소리 모드를 진동으로 변경',
    condition: '평일 오전 8시',
  ),
];
const _compass = OneUiIconData(
  name: 'recommendations',
  paths: [
    'M12 3c5 0 9 4 9 9s-4 9-9 9-9-4-9-9 4-9 9-9z',
    'M16.7 7.3l-3 6.4-6.4 3 3-6.4z',
  ],
  strokePathIndices: [0],
);
const _compassSelected = OneUiIconData(
  name: 'recommendationsSelected',
  paths: [
    'M12 3c5 0 9 4 9 9s-4 9-9 9-9-4-9-9 4-9 9-9z '
        'M16.7 7.3l-3 6.4-6.4 3 3-6.4z',
  ],
  fillEvenOdd: true,
);
const _tabs = [
  OneUiNavigationDestination(label: '모드', icon: OneUiIcons.time),
  OneUiNavigationDestination(
    label: '루틴',
    icon: OneUiIcons.checkCircle,
    selectedIcon: OneUiIcons.checkCircleFilled,
  ),
  OneUiNavigationDestination(
    label: '추천',
    icon: _compass,
    selectedIcon: _compassSelected,
  ),
];

class _GalaxyModesDemoState extends State<GalaxyModesDemo> {
  int _tab = 0;
  _Preset? _activeMode;
  final _configured = {_modes.first};
  final _saved = {_routines.first: true};
  final _moreKey = GlobalKey();

  Future<void> _preview(_Preset item) async {
    final condition = item.condition;
    final mode = condition == null;
    final saved = _saved.containsKey(item);
    final active = mode ? item == _activeMode : _saved[item] == true;
    final action = !mode && !saved
        ? '루틴 저장'
        : active
        ? '끄기'
        : '켜기';
    final apply = await showOneUiDialog<bool>(
      context: context,
      builder: (context) => OneUiDialog(
        title: mode ? '${item.title} 모드' : item.title,
        description: mode ? item.action : '$condition\n${item.action}',
        actions: [
          OneUiDialogAction(
            label: '취소',
            onPressed: () => Navigator.pop(context, false),
          ),
          OneUiDialogAction(
            label: action,
            isPrimary: true,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (!mounted || apply != true) return;
    setState(() {
      if (mode) {
        _configured.add(item);
        _activeMode = active ? null : item;
      } else {
        _saved[item] = !active;
      }
    });
  }

  Future<void> _search() async {
    var query = '';
    final result = await pushGalaxyScreen<_Preset>(
      context,
      StatefulBuilder(
        builder: (context, update) {
          final matches = [
            ..._modes,
            ..._routines,
          ].where((p) => p.title.contains(query));
          return GalaxyScreen(
            title: '모드 및 루틴 검색',
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: OneUiSearchBar(
                    textStyle: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w400,
                    ),
                    hintText: '검색',
                    autofocus: true,
                    showVoiceIcon: false,
                    onChanged: (value) => update(() => query = value.trim()),
                  ),
                ),
                Expanded(
                  child: GalaxyList(
                    children: [
                      for (final item in matches)
                        OneUiListTile(
                          title: item.title,
                          titleStyle: TextStyle(
                            fontSize: item.condition == null ? 19 : 17,
                            fontWeight: FontWeight.w600,
                          ),
                          subtitleStyle: TextStyle(
                            fontSize: item.condition == null ? 13 : 12,
                          ),
                          subtitle: item.condition == null ? '모드' : '루틴',
                          onTap: () => Navigator.pop(context, item),
                        ),
                      if (matches.isEmpty)
                        const GalaxyEmpty(
                          text: '검색 결과가 없어요.',
                          style: TextStyle(fontSize: 17),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (mounted && result != null) await _preview(result);
  }

  Future<void> _more() async {
    final about = await showOneUiDropdownMenuFromKey<bool>(
      context: context,
      anchorKey: _moreKey,
      compact: true,
      barrierLabel: '더보기 닫기',
      items: const [OneUiMenuItem(value: true, label: '모드 및 루틴 정보')],
    );
    if (!mounted || about != true) return;
    await showOneUiDialog<void>(
      context: context,
      builder: (context) => OneUiDialog(
        title: '모드 및 루틴 정보',
        description: '이 예제에서는 모드와 루틴의 설정을 미리 볼 수 있어요. 변경 사항은 이 화면에만 적용됩니다.',
        actions: [
          OneUiDialogAction(
            label: '확인',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _row(_Preset item) {
    final theme = OneUiTheme.of(context);
    final String? status;
    if (item.condition == null) {
      status = item == _activeMode
          ? '켜짐'
          : _configured.contains(item)
          ? null
          : '설정 안 됨';
    } else if (_tab == 1) {
      status = _saved[item] == true ? '사용 중' : '사용 안 함';
    } else {
      status = _saved.containsKey(item) ? '저장됨' : item.condition;
    }
    final icon = DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: theme.colorScheme.background,
      ),
      child: SizedBox.square(
        dimension: 40,
        child: Center(
          child: OneUiIcon(
            item.icon,
            size: 24,
            color: theme.isDark
                ? Color.lerp(item.color, OneUiColors.white, .23)
                : item.color,
          ),
        ),
      ),
    );
    final title = Text(
      item.title,
      style: theme.textTheme.subheadingEmphasised.copyWith(
        fontSize: switch (_tab) {
          0 => 19,
          1 => 13,
          _ => 20,
        },
      ),
    );
    final detail = status == null
        ? null
        : Text(
            status,
            style: theme.textTheme.labelMedium.copyWith(
              fontSize: item == _activeMode ? 10 : 13,
              fontWeight: item == _activeMode || _tab == 1
                  ? FontWeight.w600
                  : FontWeight.w400,
              color: item == _activeMode
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
            ),
          );
    if (_tab == 2) {
      // routine_settings_recommend_card_layout fixes the outer height at
      // 124 dp. Allow the content to grow with accessibility text scaling.
      return Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: OneUiCard(
          onTap: () => _preview(item),
          padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 24, 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 92),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    icon,
                    Expanded(child: title),
                  ],
                ),
                if (detail != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 12,
                      top: 5,
                    ),
                    child: detail,
                  ),
              ],
            ),
          ),
        ),
      );
    }
    final mode = _tab == 0;
    return Padding(
      padding: mode
          ? const EdgeInsets.only(bottom: 12)
          : const EdgeInsets.symmetric(vertical: 5),
      child: OneUiCard(
        onTap: () => _preview(item),
        borderRadius: BorderRadius.circular(mode ? 26 : 22),
        padding: EdgeInsetsDirectional.fromSTEB(mode ? 20 : 12, 0, 16, 0),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Row(
            children: [
              icon,
              const SizedBox(width: 20),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [title, ?detail],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    return GalaxyScreen(
      title: '모드 및 루틴',
      showAppBar: false,
      extendBody: true,
      body: OneUiCollapsingList(
        key: PageStorageKey(_tab),
        adaptiveHeader: true,
        title: '모드 및 루틴',
        startCollapsed: true,
        showBack: true,
        bottomPadding: 88,
        actions: [
          OneUiIconButton(
            icon: OneUiIcons.search,
            tooltip: '모드 및 루틴 검색',
            size: 40,
            onPressed: _search,
          ),
          OneUiIconButton(
            key: _moreKey,
            icon: OneUiIcons.moreVert,
            tooltip: '더보기',
            size: 40,
            onPressed: _more,
          ),
        ],
        children: [
          if (_tab == 0) ...[
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 172 / 3),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    '현재 활동이나 위치에 따라 모드를 선택하세요. 상황에 맞게 휴대전화 설정이 변경됩니다.',
                    style: theme.textTheme.body.copyWith(height: 1.35),
                  ),
                ),
              ),
            ),
            for (final item in _modes) _row(item),
          ] else ...[
            OneUiSectionHeader(title: _tab == 1 ? '내 루틴' : '추천 루틴'),
            for (final item in _tab == 1 ? _saved.keys : _routines) _row(item),
          ],
        ],
      ),
      bottom: OneUiNavigationBar(
        style: OneUiNavigationBarStyle.appTabs,
        destinations: _tabs,
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
      ),
    );
  }
}
