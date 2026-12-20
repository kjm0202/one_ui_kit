import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../gallery_l10n.dart';

enum GalaxyApp {
  settings(
    'settings',
    en: 'Settings',
    ko: '설정',
    subtitleEn: 'Connections · Display · Modes and routines',
    subtitleKo: '연결 · 디스플레이 · 모드 및 루틴',
  ),
  phone(
    'phone',
    en: 'Phone',
    ko: '전화',
    subtitleEn: 'Keypad · Recents · Contacts',
    subtitleKo: '키패드 · 최근기록 · 연락처',
  ),
  messages(
    'messages',
    en: 'Messages',
    ko: '메시지',
    subtitleEn: 'Conversations and message composer',
    subtitleKo: '대화 목록과 메시지 작성',
  ),
  health(
    'health',
    en: 'Samsung Health',
    ko: '삼성 헬스',
    subtitleEn: 'Activity · Energy score · Sleep',
    subtitleKo: '활동 · 에너지 점수 · 수면',
  ),
  notes(
    'notes',
    en: 'Samsung Notes',
    ko: '삼성 노트',
    subtitleEn: 'Browse and edit notes',
    subtitleKo: '노트 모아보기와 편집',
  ),
  gallery(
    'gallery',
    en: 'Gallery',
    ko: '갤러리',
    subtitleEn: 'Albums and photo viewer',
    subtitleKo: '앨범과 사진 보기',
  ),
  files(
    'my-files',
    en: 'My Files',
    ko: '내 파일',
    subtitleEn: 'Categories and file search',
    subtitleKo: '카테고리와 파일 검색',
  ),
  contacts(
    'contacts',
    en: 'Contacts',
    ko: '연락처',
    subtitleEn: 'Contact list and details',
    subtitleKo: '연락처 목록과 상세 정보',
  ),
  clock(
    'clock',
    en: 'Clock',
    ko: '시계',
    subtitleEn: 'Alarm · World clock · Stopwatch · Timer',
    subtitleKo: '알람 · 세계시각 · 스톱워치 · 타이머',
  );

  const GalaxyApp(
    this.slug, {
    required this.en,
    required this.ko,
    required this.subtitleEn,
    required this.subtitleKo,
  });

  final String slug;
  final String en;
  final String ko;
  final String subtitleEn;
  final String subtitleKo;
  AssetImage get icon => AssetImage('assets/app_icons/$slug.png');
  Widget get leadingIcon =>
      SizedBox.square(dimension: 32, child: OneUiAppIcon.image(image: icon));

  String title(GalleryL10n l) => l.t(en, ko);
  String subtitle(GalleryL10n l) => l.t(subtitleEn, subtitleKo);
  String get route => '/apps/$slug';
  String get launchRoute => '$galaxyDemoIndexRoute/$slug';
  // Lead with the components that best identify an app, then show shared ones.
  Iterable<Sample> get samples {
    final first = switch (this) {
      settings => const [Sample.toggle, Sample.slider, Sample.radio],
      phone => const [Sample.dial, Sample.navigation, Sample.dialog],
      messages => const [Sample.conversation, Sample.message, Sample.text],
      health => const [Sample.rings, Sample.progress, Sample.refresh],
      notes => const [Sample.note, Sample.color, Sample.fab],
      gallery => const [Sample.album, Sample.popout, Sample.dialog],
      files => const [Sample.search, Sample.chip, Sample.progress],
      contacts => const [Sample.form, Sample.actions, Sample.list],
      clock => const [Sample.time, Sample.worldClock, Sample.date],
    };
    return {...first, ...Sample.values}.where((s) => s.apps.contains(this));
  }
}

const galaxyDemoIndexRoute = '/galaxy-clones';

enum Category {
  actions('Buttons & actions', '버튼과 액션'),
  inputs('Input & selection', '입력과 선택'),
  overlays('Dialogs & menus', '대화상자와 메뉴'),
  navigation('Navigation', '탐색'),
  cards('Lists & cards', '리스트와 카드'),
  feedback('Feedback', '피드백');

  const Category(this.en, this.ko);
  final String en;
  final String ko;
  String title(GalleryL10n l) => l.t(en, ko);
  String get route => '/groups/$name';
  Iterable<Sample> get samples => Sample.values.where((s) => s.group == this);
}

/// One destination per example, shared by browse, search and app references.
enum Sample {
  button(
    Category.actions,
    'Button',
    '버튼',
    'OneUiButton',
    apps: [
      GalaxyApp.contacts,
      GalaxyApp.notes,
      GalaxyApp.gallery,
      GalaxyApp.health,
      GalaxyApp.settings,
      GalaxyApp.files,
      GalaxyApp.messages,
    ],
    keywords: 'OneUiButtonVariant size loading disabled 비활성화 로딩',
  ),
  iconButton(
    Category.actions,
    'Icon button',
    '아이콘 버튼',
    'OneUiIconButton',
    apps: [
      GalaxyApp.phone,
      GalaxyApp.contacts,
      GalaxyApp.messages,
      GalaxyApp.clock,
      GalaxyApp.gallery,
      GalaxyApp.health,
      GalaxyApp.notes,
      GalaxyApp.settings,
    ],
    keywords: 'OneUiIconButtonStyle',
  ),
  fab(
    Category.actions,
    'Floating action button',
    '플로팅 액션 버튼',
    'OneUiFloatingActionButton',
    apps: [GalaxyApp.messages, GalaxyApp.notes],
    keywords: 'FAB OneUiFabStyle',
  ),
  chip(
    Category.actions,
    'Chips',
    '칩',
    'OneUiChip',
    apps: [GalaxyApp.files],
    keywords: 'filter 필터',
  ),
  actions(
    Category.actions,
    'Action bar',
    '액션 바',
    'OneUiActionBar',
    apps: [GalaxyApp.clock, GalaxyApp.contacts],
    keywords: 'OneUiToolbarAction',
  ),
  toolbar(
    Category.actions,
    'Floating toolbar',
    '플로팅 툴바',
    'OneUiFloatingToolbar',
    keywords: '도구모음',
  ),
  lowerBar(
    Category.actions,
    'Bottom actions',
    '하단 액션 바',
    'OneUiSimpleLowerBar',
    keywords: 'OneUiButtonGrid quick actions 버튼그리드',
  ),
  bottomBar(
    Category.actions,
    'Bottom bar & dock',
    '하단 바와 앱 독',
    'OneUiBottomBar',
    keywords: '툴바',
  ),

  toggle(
    Category.inputs,
    'Switch',
    '스위치',
    'OneUiSwitch',
    apps: [GalaxyApp.settings, GalaxyApp.clock, GalaxyApp.health],
    keywords: 'toggle 토글',
  ),
  check(
    Category.inputs,
    'Checkbox',
    '체크박스',
    'OneUiCheckbox',
    keywords: 'tristate 혼합',
  ),
  radio(
    Category.inputs,
    'Radio button',
    '라디오 버튼',
    'OneUiRadio',
    apps: [GalaxyApp.settings],
  ),
  text(
    Category.inputs,
    'Text field',
    '텍스트 입력',
    'OneUiTextField',
    apps: [GalaxyApp.clock, GalaxyApp.messages],
    keywords: 'input 비밀번호',
  ),
  search(
    Category.inputs,
    'Search bar',
    '검색 바',
    'OneUiSearchBar',
    apps: [
      GalaxyApp.files,
      GalaxyApp.messages,
      GalaxyApp.contacts,
      GalaxyApp.gallery,
      GalaxyApp.notes,
      GalaxyApp.clock,
      GalaxyApp.settings,
    ],
  ),
  form(
    Category.inputs,
    'Form fields',
    '폼 입력',
    'OneUiTextFormField',
    apps: [GalaxyApp.contacts],
    keywords: 'validation',
  ),
  slider(
    Category.inputs,
    'Slider',
    '슬라이더',
    'OneUiSlider',
    apps: [GalaxyApp.settings, GalaxyApp.clock],
    keywords: 'OneUiSliderStyle vibration volume 진동 볼륨',
  ),
  range(
    Category.inputs,
    'Range slider',
    '범위 슬라이더',
    'OneUiRangeSlider',
    keywords: 'OneUiRangeValues',
  ),
  date(
    Category.inputs,
    'Date picker',
    '날짜 선택',
    'showOneUiDatePicker',
    apps: [GalaxyApp.clock],
    keywords: 'calendar 달력',
  ),
  time(
    Category.inputs,
    'Time picker',
    '시간 선택',
    'OneUiTimePicker',
    apps: [GalaxyApp.clock],
    keywords: 'showOneUiTimePicker 시계',
  ),
  color(
    Category.inputs,
    'Color picker',
    '색상 선택',
    'showOneUiColorPicker',
    apps: [GalaxyApp.notes],
    keywords: '색상표',
  ),
  dial(
    Category.inputs,
    'Dial pad',
    '키패드',
    'OneUiDialPad',
    apps: [GalaxyApp.phone],
    keywords: '전화 다이얼',
  ),

  dialog(
    Category.overlays,
    'Dialog',
    '다이얼로그',
    'showOneUiDialog',
    apps: [
      GalaxyApp.gallery,
      GalaxyApp.settings,
      GalaxyApp.phone,
      GalaxyApp.messages,
      GalaxyApp.files,
      GalaxyApp.clock,
      GalaxyApp.contacts,
      GalaxyApp.health,
    ],
    keywords: '대화상자 확인 alert',
  ),
  popout(
    Category.overlays,
    'Pop-out menu',
    '팝업 메뉴',
    'showOneUiPopoutMenu',
    apps: [GalaxyApp.gallery],
    keywords: 'popup 팝아웃 OneUiMenuItem.iconImage',
  ),
  dropdown(
    Category.overlays,
    'Dropdown menu',
    '드롭다운 메뉴',
    'showOneUiDropdownMenu',
    apps: [
      GalaxyApp.files,
      GalaxyApp.phone,
      GalaxyApp.messages,
      GalaxyApp.gallery,
      GalaxyApp.contacts,
      GalaxyApp.notes,
      GalaxyApp.clock,
      GalaxyApp.settings,
    ],
    keywords: 'showOneUiDropdownMenuFromKey OneUiMenuItem',
  ),
  sheet(
    Category.overlays,
    'Bottom sheet',
    '바텀 시트',
    'showOneUiBottomSheet',
    apps: [GalaxyApp.gallery, GalaxyApp.notes, GalaxyApp.health],
    keywords: '하단 시트',
  ),

  navigation(
    Category.navigation,
    'Bottom navigation',
    '하단 탐색 바',
    'OneUiNavigationBar',
    apps: [
      GalaxyApp.phone,
      GalaxyApp.gallery,
      GalaxyApp.clock,
      GalaxyApp.health,
      GalaxyApp.settings,
    ],
    keywords: 'OneUiNavigationDestination OneUiAppTabIcons',
  ),
  tabs(
    Category.navigation,
    'Connected tabs',
    '탭',
    'OneUiConnectedTab',
    keywords: '세그먼트',
  ),
  topNavigation(
    Category.navigation,
    'Top navigation',
    '상단 탐색 바',
    'OneUiTopNavBar',
    apps: [GalaxyApp.messages],
    keywords: 'OneUiTabView 탭',
  ),
  slide(
    Category.navigation,
    'Sliding navigation',
    '슬라이드 탐색',
    'OneUiSlideNav',
    keywords: 'OneUiSlideNavItem',
  ),
  rail(
    Category.navigation,
    'Navigation rail',
    '내비게이션 레일',
    'OneUiNavigationRail',
    keywords: 'OneUiNavigationRailLayout 탐색 레일',
  ),
  carousel(
    Category.navigation,
    'Carousel',
    '캐러셀',
    'OneUiCarouselNav',
    keywords: 'OneUiPageIndicator 페이지 표시',
  ),
  drawer(
    Category.navigation,
    'Navigation drawer',
    '탐색 서랍',
    'OneUiNavigationDrawer',
    keywords: 'OneUiDrawer drawer 드로어',
  ),

  list(
    Category.cards,
    'List tile',
    '목록 항목',
    'OneUiListTile',
    apps: [
      GalaxyApp.settings,
      GalaxyApp.phone,
      GalaxyApp.files,
      GalaxyApp.contacts,
      GalaxyApp.clock,
      GalaxyApp.health,
      GalaxyApp.gallery,
      GalaxyApp.messages,
      GalaxyApp.notes,
    ],
    keywords: 'OneUiCard OneUiCardGroup OneUiSectionHeader 리스트 그룹',
  ),
  expansion(
    Category.cards,
    'Expansion tile',
    '펼치는 목록',
    'OneUiExpansionTile',
    keywords: 'expandable 확장',
  ),
  album(
    Category.cards,
    'Album card',
    '앨범 카드',
    'OneUiAlbumCard',
    apps: [GalaxyApp.gallery],
    keywords: 'OneUiAlbumCardSize 갤러리',
  ),
  note(
    Category.cards,
    'Note card',
    '노트 카드',
    'OneUiNoteCard',
    apps: [GalaxyApp.notes],
    keywords: '메모',
  ),
  conversation(
    Category.cards,
    'Conversation list',
    '대화 목록',
    'OneUiConversationTile',
    apps: [GalaxyApp.messages],
    keywords: 'message filter 메시지 필터 SIM',
  ),
  message(
    Category.cards,
    'Message bubble',
    '말풍선',
    'OneUiMessageBubble',
    apps: [GalaxyApp.messages],
    keywords: 'OneUiMessageComposer 채팅',
  ),
  panel(
    Category.cards,
    'Quick settings',
    '빠른 설정',
    'OneUiPanel',
    keywords: '퀵 패널',
  ),
  worldClock(
    Category.cards,
    'World clock',
    '세계시각',
    'OneUiWorldClockCard',
    apps: [GalaxyApp.clock],
    keywords: '세계 시계',
  ),

  toast(
    Category.feedback,
    'Toast',
    '토스트',
    'showOneUiToast',
    apps: [
      GalaxyApp.messages,
      GalaxyApp.phone,
      GalaxyApp.gallery,
      GalaxyApp.clock,
      GalaxyApp.contacts,
    ],
    keywords: 'OneUiToastStyle',
  ),
  snackbar(
    Category.feedback,
    'Snackbar',
    '스낵바',
    'showOneUiSnackbar',
    keywords: 'undo 실행취소',
  ),
  badge(
    Category.feedback,
    'Badge',
    '배지',
    'OneUiBadge',
    apps: [GalaxyApp.messages, GalaxyApp.health],
    keywords: '뱃지',
  ),
  progress(
    Category.feedback,
    'Progress',
    '진행 표시',
    'OneUiCircularProgressIndicator',
    apps: [GalaxyApp.files, GalaxyApp.health],
    keywords: 'spinner loading 프로그레스 로딩 원형',
  ),
  refresh(
    Category.feedback,
    'Pull to refresh',
    '당겨서 새로고침',
    'OneUiRefreshIndicator',
    apps: [GalaxyApp.health],
    keywords: 'refresh',
  ),
  rings(
    Category.feedback,
    'Activity rings',
    '활동 링',
    'OneUiActivityRings',
    apps: [GalaxyApp.health],
    keywords: '헬스',
  );

  const Sample(
    this.group,
    this.en,
    this.ko,
    this.api, {
    this.apps = const [],
    this.keywords = '',
  });

  final Category group;
  final String en;
  final String ko;
  final String api;
  final List<GalaxyApp> apps;
  final String keywords;
  String title(GalleryL10n l) => l.t(en, ko);
  String get route => '/components/$name';

  static final _separators = RegExp(r'<[^>]*>|[\s_\-.()]+');
  static String normalize(String value) =>
      value.toLowerCase().replaceAll(_separators, '');

  static final _index = {
    for (final item in values)
      item: (
        names: [item.api, item.ko, item.en].map(normalize).toSet(),
        aliases: {
          ...item.keywords.split(' ').map(normalize),
          for (final variant in SampleVariant.values)
            if (variant.sample == item) ...variant.terms.map(normalize),
        },
      ),
  };

  bool isExactMatch(String query) =>
      _index[this]!.names.contains(normalize(query));

  static List<Sample> find(String query) {
    final term = normalize(query);
    if (term.isEmpty) return const [];
    final matches = <Sample>[];
    final exact = <Sample>[];
    for (final entry in _index.entries) {
      final data = entry.value;
      if (data.names.contains(term)) {
        exact.add(entry.key);
      } else if (data.names.any((name) => name.contains(term)) ||
          data.aliases.any((word) => word.contains(term))) {
        matches.add(entry.key);
      }
    }
    return [...exact, ...matches];
  }
}

/// Alternate constructors and APIs share a detail page with the main example.
/// Entering from search or an app preselects the corresponding options.
enum SampleVariant {
  selection(Sample.dialog, 'showOneUiSelectionDialog', [
    'OneUiSelectionOption',
    'selection',
    '선택',
  ]),
  input(Sample.dialog, 'showOneUiTextInputDialog', ['textinput', '입력']),
  multi(Sample.dialog, 'showOneUiMultiChoiceDialog', ['multichoice', '다중']),
  dock(Sample.bottomBar, 'OneUiBottomBar.dock', [
    'OneUiAppIcon',
    'OneUiAppIcon.image',
    '앱 아이콘',
    'app icon',
    'dock',
    '앱 독',
  ]),
  browser(Sample.bottomBar, 'OneUiBottomBar.browser', [
    'browser',
    'Samsung Internet',
    '인터넷',
    '브라우저',
  ]),
  modernSheet(Sample.sheet, 'OneUiBottomSheetStyle.modern', [
    'modern sheet',
    '모던 시트',
  ]),
  classicSheet(Sample.sheet, 'OneUiBottomSheetStyle.legacy', [
    'legacy sheet',
    '레거시 시트',
  ]),
  chips(Sample.chip, 'OneUiLargeChipGroup', ['OneUiLargeChip', '라지 칩']),
  collapsed(Sample.search, 'OneUiCollapsedSearch', ['확장형 검색창']),
  autocomplete(Sample.form, 'OneUiAutocomplete', ['자동 완성']),
  dropdown(Sample.form, 'OneUiDropdownFormField', ['dropdownform']),
  brightness(Sample.slider, 'OneUiSliderStyle.brightness', [
    'brightness',
    '밝기',
  ]),
  notched(Sample.slider, 'OneUiSliderStyle.notched', ['notched', '눈금']),
  stepped(Sample.slider, 'OneUiSliderStyle.stepped', ['stepped', '단계형']),
  time(Sample.time, 'OneUiTimePicker.alarm', ['alarm', '알람']),
  dateRange(Sample.date, 'showOneUiDateRangePicker', ['OneUiDateRange', '기간']),
  palette(Sample.color, 'OneUiSwatchPalette', ['palette', 'swatches', '팔레트']),
  swatch(Sample.color, 'OneUiSwatchPalette.calendar', [
    'calendar palette',
    '캘린더',
  ]),
  linear(Sample.progress, 'OneUiLinearProgressIndicator', [
    'linear progress',
    '선형',
    '선형 진행 표시기',
  ]);

  const SampleVariant(this.sample, this.api, this.aliases);
  final Sample sample;
  final String api;
  final List<String> aliases;
  Iterable<String> get terms => [api, ...aliases];

  static SampleVariant? resolve(
    Sample sample, {
    String query = '',
    GalaxyApp? app,
  }) {
    if (app != null) {
      return switch ((app, sample)) {
        (
          GalaxyApp.gallery ||
              GalaxyApp.phone ||
              GalaxyApp.contacts ||
              GalaxyApp.messages ||
              GalaxyApp.files ||
              GalaxyApp.clock,
          Sample.dialog,
        ) =>
          selection,
        (GalaxyApp.notes, Sample.color) => palette,
        (GalaxyApp.gallery, Sample.sheet) => modernSheet,
        (GalaxyApp.notes || GalaxyApp.health, Sample.sheet) => classicSheet,
        (GalaxyApp.files || GalaxyApp.health, Sample.progress) => linear,
        (GalaxyApp.clock, Sample.slider) => notched,
        (GalaxyApp.files, Sample.search) => collapsed,
        (GalaxyApp.clock, Sample.time) => time,
        (GalaxyApp.settings, Sample.slider) => brightness,
        _ => null,
      };
    }
    final term = Sample.normalize(query);
    if (term.isEmpty || sample.isExactMatch(query)) return null;
    final variants = values.where((v) => v.sample == sample);
    final exact = variants
        .where((v) => v.terms.map(Sample.normalize).contains(term))
        .firstOrNull;
    if (exact != null) return exact;
    if (term.length < 3 || Sample.normalize(sample.api).contains(term)) {
      return null;
    }
    final matching = variants.where(
      (v) => v.terms.any((t) => Sample.normalize(t).contains(term)),
    );
    return matching.length == 1 ? matching.first : null;
  }
}
