import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../gallery_page.dart';

class GalaxyControlsPage extends StatefulWidget {
  const GalaxyControlsPage({super.key});

  @override
  State<GalaxyControlsPage> createState() => _GalaxyControlsPageState();
}

class _GalaxyControlsPageState extends State<GalaxyControlsPage> {
  static const _tabs = ['프로필', '알림 및 범위'];
  static const _locations = ['서울', '세종', '수원', '부산', '제주', '춘천'];
  static const _noticeOptions = [
    OneUiSelectionOption(value: '일정', label: '일정'),
    OneUiSelectionOption(value: '공유', label: '공유'),
    OneUiSelectionOption(value: '업데이트', label: '업데이트'),
  ];
  final _pages = PageController();
  final _profileForm = GlobalKey<FormState>();
  final _nameController = TextEditingController(text: '내 프로필');
  var _page = 0;
  var _profileName = '내 프로필';
  var _profileType = '개인';
  var _location = '';
  var _notices = {'일정'};
  var _presetName = '기본 알림';
  var _bounds = const OneUiRangeValues(20, 80);
  var _clip = const OneUiRangeValues(.2, .8);
  OneUiDateRange? _dates;
  DateTime? _lastRefresh;

  @override
  void dispose() {
    _pages.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _selectPage(int index) => setState(() => _page = index);

  Future<void> _refresh() async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (mounted) setState(() => _lastRefresh = DateTime.now());
  }

  Future<void> _chooseDates() async {
    final today = DateTime.now();
    final result = await showOneUiDateRangePicker(
      context: context,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 2, 12, 31),
      initialDateRange: _dates,
      currentDate: today,
      locale: const Locale('ko'),
      title: '기간 설정',
      cancelLabel: '취소',
      confirmLabel: '완료',
    );
    if (mounted && result != null) setState(() => _dates = result);
  }

  Future<void> _chooseNotices() async {
    final result = await showOneUiMultiChoiceDialog<String>(
      context: context,
      options: _noticeOptions,
      initialValues: _notices,
      title: '알림 항목',
      cancelLabel: '취소',
      confirmLabel: '완료',
    );
    if (mounted && result != null) setState(() => _notices = result);
  }

  Future<void> _renamePreset() async {
    final result = await showOneUiTextInputDialog(
      context: context,
      title: '알림 설정 이름',
      label: '이름',
      initialValue: _presetName,
      validator: (value) => value.trim().isEmpty ? '이름을 입력하세요.' : null,
      cancelLabel: '취소',
      confirmLabel: '저장',
    );
    if (mounted && result != null) setState(() => _presetName = result.trim());
  }

  void _saveProfile() {
    if (_profileForm.currentState?.validate() ?? false) {
      _profileForm.currentState!.save();
      FocusManager.instance.primaryFocus?.unfocus();
      showOneUiToast(context: context, message: '프로필을 저장했어요.');
    }
  }

  String _formatDate(DateTime date) =>
      '${date.year}. ${date.month}. ${date.day}.';

  Widget _refreshableList(String key, List<Widget> children) {
    final last = _lastRefresh;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: OneUiRefreshIndicator(
          onRefresh: _refresh,
          semanticsLabel: '새로고침 중',
          child: ListView(
            key: PageStorageKey(key),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 32),
            children: [
              ...children,
              if (last != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    '업데이트 ${last.hour.toString().padLeft(2, '0')}:${last.minute.toString().padLeft(2, '0')}',
                    style: OneUiTheme.of(context).textTheme.caption,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _profile() => _refreshableList('profile', [
    Form(
      key: _profileForm,
      child: OneUiCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OneUiTextFormField(
              controller: _nameController,
              label: '표시 이름',
              prefixIcon: OneUiIcons.person,
              validator: (value) =>
                  (value?.trim().length ?? 0) < 2 ? '이름을 두 글자 이상 입력하세요.' : null,
              onSaved: (value) => setState(() => _profileName = value!.trim()),
            ),
            const SizedBox(height: 14),
            OneUiDropdownFormField(
              label: '프로필 유형',
              initialValue: _profileType,
              items: const [
                OneUiMenuItem(value: '개인', label: '개인'),
                OneUiMenuItem(value: '업무', label: '업무'),
                OneUiMenuItem(value: '가족', label: '가족'),
              ],
              onChanged: (value) => setState(() => _profileType = value),
            ),
            const SizedBox(height: 14),
            OneUiAutocomplete(
              label: '지역',
              hintText: _location.isEmpty ? '도시 검색' : _location,
              prefixIcon: OneUiIcons.search,
              optionsBuilder: (value) {
                final query = value.text.trim();
                return query.isEmpty
                    ? const <String>[]
                    : _locations.where((city) => city.contains(query));
              },
              onSelected: (city) => setState(() => _location = city),
            ),
            const SizedBox(height: 16),
            OneUiButton(label: '저장', onPressed: _saveProfile),
          ],
        ),
      ),
    ),
    const SizedBox(height: 16),
    OneUiExpansionTile(
      title: const Text('프로필 정보'),
      subtitle: Text(_profileName),
      leading: const OneUiIcon(OneUiIcons.infoOutline),
      children: [
        OneUiListTile(title: '유형', subtitle: _profileType),
        OneUiListTile(
          title: '지역',
          subtitle: _location.isEmpty ? '미설정' : _location,
        ),
      ],
    ),
  ]);

  Widget _alerts() {
    final theme = OneUiTheme.of(context);
    final dates = _dates;
    return _refreshableList('alerts', [
      OneUiCardGroup(
        children: [
          OneUiListTile(
            title: '알림 항목',
            subtitle: _notices.isEmpty ? '선택 안 함' : _notices.join(', '),
            leading: const OneUiIcon(OneUiIcons.notifications),
            onTap: _chooseNotices,
          ),
          OneUiListTile(
            title: '기간',
            subtitle: dates == null
                ? '미설정'
                : '${_formatDate(dates.start)} – ${_formatDate(dates.end)}',
            leading: const OneUiIcon(OneUiIcons.calendar),
            onTap: _chooseDates,
          ),
          OneUiListTile(
            title: '알림 설정 이름',
            subtitle: _presetName,
            leading: const OneUiIcon(OneUiIcons.editOutline),
            onTap: _renamePreset,
          ),
        ],
      ),
      const SizedBox(height: 16),
      OneUiCardGroup(
        children: [
          GalleryCardBlock(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('허용 범위', style: theme.textTheme.subheading),
                Text(
                  '${_bounds.start.round()}–${_bounds.end.round()}%',
                  style: theme.textTheme.caption,
                ),
                OneUiRangeSlider(
                  values: _bounds,
                  min: 0,
                  max: 100,
                  divisions: 20,
                  startSemanticLabel: '허용 범위 최솟값',
                  endSemanticLabel: '허용 범위 최댓값',
                  onChanged: (values) => setState(() => _bounds = values),
                ),
              ],
            ),
          ),
          GalleryCardBlock(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('클립 구간', style: theme.textTheme.subheading),
                Text(
                  '${(_clip.start * 10).round()}–${(_clip.end * 10).round()}초',
                  style: theme.textTheme.caption,
                ),
                OneUiRangeSlider(
                  values: _clip,
                  style: OneUiRangeSliderStyle.trim,
                  activeColor: theme.colorScheme.onSurface,
                  semanticFormatterCallback: (value) =>
                      '${(value * 10).round()}초',
                  track: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var index = 0; index < 8; index++)
                        Expanded(
                          child: ColoredBox(
                            color: Color.lerp(
                              theme.colorScheme.secondary,
                              theme.colorScheme.primary,
                              index.isEven ? index / 9 : 1 - index / 9,
                            )!,
                          ),
                        ),
                    ],
                  ),
                  divisions: 10,
                  startSemanticLabel: '클립 시작점',
                  endSemanticLabel: '클립 끝점',
                  onChanged: (values) => setState(() => _clip = values),
                ),
              ],
            ),
          ),
        ],
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final metrics = OneUiAppBarMetrics.of(context);
    return OneUiDrawer(
      semanticLabel: '편집 도구 메뉴',
      barrierLabel: '메뉴 닫기',
      drawer: OneUiNavigationDrawer(
        selectedIndex: _page,
        onDestinationSelected: _selectPage,
        header: Padding(
          padding: const EdgeInsets.all(8),
          child: Text('편집 도구', style: theme.textTheme.heading),
        ),
        destinations: const [
          OneUiNavigationDestination(icon: OneUiIcons.person, label: '프로필'),
          OneUiNavigationDestination(
            icon: OneUiIcons.settingsOutline,
            label: '알림 및 범위',
          ),
        ],
      ),
      child: Builder(
        builder: (drawerContext) => OneUiScaffold(
          body: NestedScrollView(
            physics: OneUiHeaderScrollPhysics(
              collapseExtent: metrics.collapseExtent,
            ),
            headerSliverBuilder: (context, _) => [
              SliverOverlapAbsorber(
                handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                  context,
                ),
                sliver: OneUiSliverAppBar(
                  title: '편집 도구',
                  controlsBelowHeader: true,
                  hideTitleWhenScrolled: false,
                  expandedHeight: metrics.expandedHeight,
                  collapsedHeight: metrics.toolbarHeight,
                  topInset: metrics.topPadding,
                  actions: [
                    OneUiIconButton(
                      icon: OneUiIcons.menu,
                      tooltip: '메뉴 열기',
                      onPressed: OneUiDrawer.of(drawerContext).open,
                    ),
                  ],
                ),
              ),
            ],
            // The tabs stay below the pinned toolbar. Only the two lists
            // beneath them inherit the inner scroll controller.
            body: Padding(
              padding: EdgeInsets.only(
                top: metrics.toolbarHeight + metrics.topPadding,
              ),
              child: Column(
                children: [
                  OneUiTopNavBar(
                    tabs: _tabs,
                    selectedIndex: _page,
                    onSelected: _selectPage,
                    pageController: _pages,
                    scrollable: false,
                    design: OneUiTopNavDesign.underline,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  Expanded(
                    child: OneUiTabView(
                      controller: _pages,
                      selectedIndex: _page,
                      onSelected: _selectPage,
                      children: [_profile(), _alerts()],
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
}
