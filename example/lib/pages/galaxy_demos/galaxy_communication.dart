import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import 'galaxy_screen.dart';

const _teal = Color(0xFF23745F);
const _blue = Color(0xFF2B629D);
const _violet = Color(0xFF78539E);

typedef _Contact = ({
  String name,
  String group,
  String phone,
  Color accent,
  bool favorite,
});

const List<_Contact> _contacts = [
  (
    name: '가람',
    group: 'ㄱ',
    phone: '010-••••-0101',
    accent: _teal,
    favorite: true,
  ),
  (
    name: '나래',
    group: 'ㄴ',
    phone: '010-••••-0102',
    accent: _blue,
    favorite: false,
  ),
  (
    name: '다온',
    group: 'ㄷ',
    phone: '010-••••-0103',
    accent: _violet,
    favorite: false,
  ),
  (
    name: '한결',
    group: 'ㅎ',
    phone: '010-••••-0104',
    accent: _teal,
    favorite: false,
  ),
];

/// Only the demo's sample contacts and display preferences live here.
class GalaxyPhoneSession {
  final _speedDial = <int, _Contact>{};
  int _lastTab = 0;
  bool _startOnKeypad = false;
  bool _showHangul = true;
}

enum _PhoneAction { speedDial, initialTab, settings }

class GalaxyPhoneDemo extends StatefulWidget {
  const GalaxyPhoneDemo({super.key, this.session});

  final GalaxyPhoneSession? session;

  @override
  State<GalaxyPhoneDemo> createState() => _GalaxyPhoneDemoState();
}

class _GalaxyPhoneDemoState extends State<GalaxyPhoneDemo> {
  // dialpad_button_single_normal/dialButtonImage uses fitCenter at 44dp.
  static const _callIcon = OneUiIconData(
    name: 'phone_keypad_ic_call',
    viewBoxWidth: 40,
    viewBoxHeight: 40,
    paths: [
      'M12.9173,6.5871L16.185,11.9951L16.185,11.9951C16.5284,12.5634 16.5279,13.2531 16.1837,13.7668L14.2727,16.0899C13.9018,16.6439 13.9331,17.3973 14.3507,17.9812C15.2239,19.1964 16.4087,20.5842 17.9052,22.1446C19.4684,23.6394 20.8581,24.8223 22.075,25.6941C22.6597,26.1111 23.4143,26.1424 23.9691,25.772L26.2956,23.8638C26.8101,23.5202 27.5008,23.5197 28.0699,23.8625L33.3736,27.0572C34.2442,27.5826 34.7238,28.5714 34.5974,29.5804C34.4779,30.529 34.0662,31.4344 33.362,32.2965C31.6343,34.412 27.9966,34.8109 25.2391,33.4854C23.9817,32.8366 23.1453,32.3871 22.7299,32.1368C20.0177,30.5026 16.916,28.0223 14.4411,25.533C11.9726,23.0746 9.5198,20.0101 7.8985,17.3273C7.6478,16.9125 7.1976,16.0773 6.548,14.8218C5.2204,12.0683 5.5042,8.6974 7.7385,6.7108C8.5939,5.9503 9.462,5.5048 10.3428,5.3745L10.3427,5.3737C11.367,5.2233 12.3816,5.7013 12.9178,6.5868Z',
    ],
  );

  late final _session = widget.session ?? GalaxyPhoneSession();
  late int _tab = _session._startOnKeypad ? 0 : _session._lastTab;
  final _contactSearch = TextEditingController();
  bool _focusSearch = false;
  bool _missedOnly = false;
  String _number = '';
  static const _tabs = [
    OneUiNavigationDestination(
      label: '키패드',
      icon: OneUiAppTabIcons.keypad,
      selectedIcon: OneUiAppTabIcons.keypadSelected,
    ),
    OneUiNavigationDestination(
      label: '최근기록',
      icon: OneUiAppTabIcons.recents,
      selectedIcon: OneUiAppTabIcons.recentsSelected,
    ),
    OneUiNavigationDestination(
      label: '연락처',
      icon: OneUiAppTabIcons.contacts,
      selectedIcon: OneUiAppTabIcons.contactsSelected,
    ),
  ];

  void _addDigit(String digit) {
    if (_number.length < 24) setState(() => _number += digit);
  }

  @override
  void dispose() {
    _contactSearch.dispose();
    super.dispose();
  }

  void _selectTab(int index, {bool search = false}) {
    if (index == _tab) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _focusSearch = search;
      _session._lastTab = _tab = index;
    });
  }

  Future<void> _overflow() async {
    final action = await showOneUiDropdownMenu<_PhoneAction>(
      context: context,
      compact: true,
      minWidth: 677 / 3,
      barrierLabel: '메뉴 닫기',
      items: [
        const OneUiMenuItem(value: _PhoneAction.speedDial, label: '단축번호'),
        OneUiMenuItem(
          value: _PhoneAction.initialTab,
          label: _session._startOnKeypad
              ? '마지막 화면을 기본으로 사용'
              : '키패드 화면을 기본으로 사용',
        ),
        const OneUiMenuItem(value: _PhoneAction.settings, label: '설정'),
      ],
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _PhoneAction.speedDial:
        final slot = await showOneUiSelectionDialog<int>(
          context: context,
          title: '단축번호',
          showRadioIndicators: false,
          cancelLabel: '닫기',
          options: [
            for (var i = 1; i <= 9; i++)
              OneUiSelectionOption(
                value: i,
                leading: Text(
                  '$i',
                  style: OneUiTheme.of(context).textTheme.body
                      .copyWith(fontSize: 17),
                ),
                label: _session._speedDial[i]?.name ?? '지정 안 함',
              ),
          ],
        );
        if (mounted && slot != null) await _assign(slot);
      case _PhoneAction.initialTab:
        _session._startOnKeypad = !_session._startOnKeypad;
        showOneUiToast(
          context: context,
          message: _session._startOnKeypad
              ? '전화 앱을 열면 키패드가 표시됩니다.'
              : '전화 앱을 열면 마지막으로 사용한 화면이 표시됩니다.',
        );
      case _PhoneAction.settings:
        final showHangul = await showOneUiSelectionDialog<bool>(
          context: context,
          title: '키패드 문자',
          selectedValue: _session._showHangul,
          cancelLabel: '취소',
          confirmLabel: '확인',
          options: const [
            OneUiSelectionOption(value: true, label: '한글 및 영문'),
            OneUiSelectionOption(value: false, label: '영문'),
          ],
        );
        if (mounted && showHangul != null) {
          setState(() => _session._showHangul = showHangul);
        }
    }
  }

  Future<void> _assign(int slot) async {
    final selected = _session._speedDial[slot];
    final choice = await showOneUiSelectionDialog<int>(
      context: context,
      title: '단축번호 $slot 지정',
      cancelLabel: '취소',
      selectedValue: selected == null ? null : _contacts.indexOf(selected),
      options: [
        for (final (index, contact) in _contacts.indexed)
          OneUiSelectionOption(
            value: index,
            label: contact.name,
            subtitle: contact.phone,
          ),
        if (selected != null)
          const OneUiSelectionOption(value: -1, label: '단축번호 해제'),
      ],
    );
    if (!mounted || choice == null) return;
    if (choice < 0) {
      _session._speedDial.remove(slot);
    } else {
      _session._speedDial[slot] = _contacts[choice];
    }
  }

  void _longPress(int slot) {
    final contact = _session._speedDial[slot];
    if (contact == null) {
      _assign(slot);
    } else {
      setState(() => _number = contact.phone);
    }
  }

  Future<void> _filter() async {
    final result = await showOneUiSelectionDialog<bool>(
      context: context,
      title: '최근기록 필터',
      options: const [
        OneUiSelectionOption(value: false, label: '전체 통화'),
        OneUiSelectionOption(value: true, label: '부재중 전화'),
      ],
      selectedValue: _missedOnly,
      cancelLabel: '취소',
      confirmLabel: '확인',
    );
    if (mounted && result != null) setState(() => _missedOnly = result);
  }

  Widget _keypad(BuildContext context) {
    final theme = OneUiTheme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(27, 0, 27, 4),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - 4).clamp(0.0, double.infinity),
          ),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 92),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 48),
                          child: Center(
                            child: Text(
                              _number,
                              key: const ValueKey('galaxy-dial-number'),
                              style: theme.textTheme.title.copyWith(
                                fontSize: 43,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if (_number.isNotEmpty)
                          PositionedDirectional(
                            end: 0,
                            child: OneUiIconButton(
                              icon: OneUiIcons.arrowLeft,
                              tooltip: '번호 지우기',
                              onPressed: () => setState(
                                () => _number = _number.substring(
                                  0,
                                  _number.length - 1,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  OneUiDialPad(
                    onPressed: _addDigit,
                    showHangul: _session._showHangul,
                    longPressActions: {
                      '0': () => _addDigit('+'),
                      if (_number.isEmpty)
                        for (var slot = 1; slot <= 9; slot++)
                          '$slot': () => _longPress(slot),
                    },
                  ),
                  SizedBox(
                    height: 92,
                    child: Center(
                      child: OneUiTappable(
                        shape: const CircleBorder(),
                        pressedOverlay: OneUiTheme.of(context).isDark
                            ? const Color(0x29FFFFFF)
                            : const Color(0x1A000000),
                        semanticsLabel: '통화 미리보기',
                        onTap: () => showOneUiToast(
                          context: context,
                          message: _number.isEmpty
                              ? '번호를 입력하세요.'
                              : '샘플 번호 $_number',
                        ),
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            color: Color(0xFF11A85F),
                            shape: BoxShape.circle,
                          ),
                          child: SizedBox.square(
                            dimension: 65,
                            child: Center(
                              child: OneUiIcon(
                                _callIcon,
                                color: Color(0xFFFCFCFF),
                                size: 44,
                              ),
                            ),
                          ),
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

  _Contact? _expandedCall;
  bool _searching = false;

  void _openSearch() {
    if (_tab != 2) _selectTab(2, search: true);
    setState(() => _searching = true);
  }

  void _closeSearch() {
    _contactSearch.clear();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _searching = false);
  }

  Widget _recents() => OneUiCollapsingList(
    adaptiveHeader: true,
    title: '전화',
    subtitle: _missedOnly ? '부재중 전화' : '부재중 전화 1통',
    bottomPadding: 88,
    actions: [
      OneUiIconButton(
        icon: OneUiIcons.filter,
        tooltip: '최근기록 필터',
        size: 40,
        color: _missedOnly ? OneUiTheme.of(context).colorScheme.primary : null,
        onPressed: _filter,
      ),
      OneUiIconButton(
        icon: OneUiIcons.search,
        tooltip: '연락처 검색',
        size: 40,
        onPressed: _openSearch,
      ),
      OneUiIconButton(
        icon: OneUiIcons.moreVert,
        tooltip: '더보기',
        size: 40,
        onPressed: _overflow,
      ),
    ],
    children: [
      const OneUiSectionHeader(
        title: '오늘',
        padding: EdgeInsets.fromLTRB(18, 13.61, 18, 5.39),
      ),
      OneUiCardGroup(
        dividerIndent: 50,
        dividerEndIndent: 18,
        children: [
          if (!_missedOnly) _callLog(_contacts[0], '발신', '오전 10:42'),
          _callLog(_contacts[2], '부재중', '오전 8:35'),
        ],
      ),
      if (!_missedOnly) ...[
        const OneUiSectionHeader(
          title: '어제',
          padding: EdgeInsets.fromLTRB(18, 13.61, 18, 5.39),
        ),
        OneUiCardGroup(children: [_callLog(_contacts[1], '수신', '오후 4:12')]),
      ],
    ],
  );

  Widget _callLog(_Contact contact, String type, String time) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final selected = _expandedCall == contact;
    final color = switch (type) {
      '발신' => theme.isDark ? const Color(0xFF60DC9A) : const Color(0xFF159958),
      '부재중' => colors.error,
      _ => colors.onSurfaceVariant,
    };
    final duration = OneUiMotion.resolveDuration(context, OneUiMotion.normal);
    void details() => pushGalaxyScreen<void>(context, _ContactDetails(contact));
    return Semantics(
      key: ValueKey(contact.phone),
      expanded: selected,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          OneUiListTile(
            standalone: false,
            minHeight: 56,
            padding: const EdgeInsetsDirectional.fromSTEB(18, 14.5, 18, 14.5),
            leadingGap: 15,
            leading: Transform.rotate(
              angle: type == '부재중' ? 0 : .785398,
              child: OneUiIcon(
                type == '부재중'
                    ? OneUiIcons.callLog
                    : type == '발신'
                    ? OneUiIcons.arrowUp
                    : OneUiIcons.arrowDown,
                size: 17,
                color: color,
              ),
            ),
            titleWidget: SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(
                    contact.name,
                    style: theme.textTheme.subheading.copyWith(fontSize: 17),
                  ),
                  Text(
                    time,
                    semanticsLabel: '$type · $time',
                    style: theme.textTheme.caption.copyWith(
                      fontSize: 13,
                      color: type == '부재중'
                          ? colors.error
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            onTap: () =>
                setState(() => _expandedCall = selected ? null : contact),
          ),
          AnimatedSize(
            alignment: Alignment.topCenter,
            duration: duration,
            curve: OneUiMotion.standard,
            child: selected
                ? Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      18,
                      0,
                      18,
                      12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '휴대전화  ${contact.phone}',
                          style: theme.textTheme.labelMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$type · $time',
                          style: theme.textTheme.caption.copyWith(
                            fontSize: 13,
                            color: color,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            OneUiIconButton(
                              icon: OneUiIcons.call,
                              tooltip: '키패드에 번호 입력',
                              color: const Color(0xFF17A55C),
                              style: OneUiIconButtonStyle.tonal,
                              onPressed: () {
                                _number = contact.phone;
                                _selectTab(0);
                              },
                            ),
                            OneUiIconButton(
                              icon: OneUiIcons.message,
                              tooltip: '메시지 작성',
                              color: colors.primary,
                              style: OneUiIconButtonStyle.tonal,
                              onPressed: () => _composeFor(context, contact),
                            ),
                            OneUiIconButton(
                              icon: OneUiIcons.infoOutline,
                              tooltip: '연락처 상세',
                              style: OneUiIconButtonStyle.tonal,
                              onPressed: details,
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GalaxyScreen(
    title: '전화',
    showBack: false,
    showAppBar: _tab == 0,
    extendBody: _tab != 0 && !(_tab == 2 && _searching),
    showTitle: false,
    surfaceColor: _tab == 0
        ? OneUiTheme.of(context).colorScheme.containerBackground
        : null,
    actions: [
      OneUiIconButton(
        icon: OneUiIcons.search,
        tooltip: '연락처 검색',
        onPressed: _openSearch,
      ),
      OneUiIconButton(
        icon: OneUiIcons.moreVert,
        tooltip: '더보기',
        onPressed: _overflow,
      ),
    ],
    body: IndexedStack(
      index: _tab,
      sizing: StackFit.expand,
      children: [
        TickerMode(enabled: _tab == 0, child: _keypad(context)),
        TickerMode(enabled: _tab == 1, child: _recents()),
        TickerMode(
          enabled: _tab == 2,
          child: GalaxyContactsDemo._inPhone(
            onSearch: _openSearch,
            onClose: _closeSearch,
            controller: _searching ? _contactSearch : null,
            autofocus: _focusSearch,
          ),
        ),
      ],
    ),
    bottom: OneUiNavigationBar(
      style: OneUiNavigationBarStyle.appTabs,
      destinations: _tabs,
      selectedIndex: _tab,
      onDestinationSelected: _selectTab,
    ),
  );
}

const _contactNameStyle = TextStyle(fontSize: 17);
const _contactPhotoSize = 36.0;
const _contactPhotoGap = 14.0;
const _contactInset = 18.0;
const _contactNameInset = _contactInset + _contactPhotoSize + _contactPhotoGap;
const _contactRowPadding = EdgeInsetsDirectional.fromSTEB(
  _contactInset,
  0,
  24,
  0,
);

class GalaxyContactsDemo extends StatefulWidget {
  const GalaxyContactsDemo({super.key})
    : _onSearch = null,
      _onClose = null,
      _controller = null,
      _autofocus = false;

  const GalaxyContactsDemo._inPhone({
    required VoidCallback this._onSearch,
    required VoidCallback this._onClose,
    required this._controller,
    required this._autofocus,
  });

  final VoidCallback? _onSearch, _onClose;
  final TextEditingController? _controller;
  final bool _autofocus;

  @override
  State<GalaxyContactsDemo> createState() => _GalaxyContactsDemoState();
}

enum _ContactsMenu { favoriteLayout, storage }

class _GalaxyContactsDemoState extends State<GalaxyContactsDemo> {
  final _entries = [..._contacts];
  final _favorites = {
    for (final contact in _contacts)
      if (contact.favorite) contact,
  };
  final _menuAnchor = GlobalKey();
  bool _phoneStorageOnly = false;
  bool _favoriteCards = true;
  final _groupsByName = {
    '가족': [_contacts[0], _contacts[3]],
    '친구': [_contacts[1], _contacts[2]],
  };

  static const _profile = (
    name: '내 프로필',
    group: '',
    phone: '010-••••-0100',
    accent: _violet,
    favorite: false,
  );

  void _open(_Contact contact) {
    final group = _groupsByName.entries
        .where((entry) => entry.value.contains(contact))
        .firstOrNull;
    pushGalaxyScreen<void>(
      context,
      _ContactDetails(
        contact,
        favorite: _favorites.contains(contact),
        groupName: group?.key,
        onOpenGroup: group == null ? null : () => _showMembers(group),
        onFavoriteChanged: contact == _profile
            ? null
            : (selected) => setState(() {
                if (selected) {
                  _favorites.add(contact);
                } else {
                  _favorites.remove(contact);
                }
              }),
      ),
    );
  }

  Future<void> _add() async {
    final result = await pushGalaxyScreen<_Contact>(
      context,
      const _ContactEditor(),
    );
    if (!mounted || result == null) return;
    setState(() {
      _entries.add(result);
      _entries.sort((a, b) => a.name.compareTo(b.name));
    });
  }

  Future<void> _more() async {
    final selected = await showOneUiDropdownMenuFromKey<_ContactsMenu>(
      context: context,
      anchorKey: _menuAnchor,
      compact: true,
      barrierLabel: '메뉴 닫기',
      items: [
        if (_favorites.isNotEmpty)
          OneUiMenuItem(
            value: _ContactsMenu.favoriteLayout,
            label: _favoriteCards ? '즐겨찾기 목록으로 보기' : '즐겨찾기 카드로 보기',
          ),
        const OneUiMenuItem(value: _ContactsMenu.storage, label: '저장위치별 보기'),
      ],
    );
    if (!mounted || selected == null) return;
    if (selected == _ContactsMenu.favoriteLayout) {
      setState(() => _favoriteCards = !_favoriteCards);
      return;
    }
    final phone = await showOneUiSelectionDialog<bool>(
      context: context,
      title: '저장위치별 보기',
      selectedValue: _phoneStorageOnly,
      cancelLabel: '취소',
      options: const [
        OneUiSelectionOption(value: false, label: '모든 연락처'),
        OneUiSelectionOption(value: true, label: '휴대전화'),
      ],
    );
    if (mounted && phone != null) setState(() => _phoneStorageOnly = phone);
  }

  void _showGroupList(String title, List<Widget> rows) {
    pushGalaxyScreen<void>(
      context,
      GalaxyScreen(
        title: title,
        body: GalaxyList(
          children: [
            OneUiCardGroup(dividerIndent: _contactNameInset, children: rows),
          ],
        ),
      ),
    );
  }

  void _showMembers(MapEntry<String, List<_Contact>> group) => _showGroupList(
    group.key,
    [for (final member in group.value) _ContactTile(member, onOpen: _open)],
  );

  void _groups() {
    _showGroupList('그룹', [
      for (final group in _groupsByName.entries)
        OneUiListTile(
          title: group.key,
          titleStyle: _contactNameStyle,
          leading: const OneUiIcon(OneUiIcons.group),
          trailing: Text(
            '${group.value.length}',
            style: OneUiTheme.of(context).textTheme.labelMedium,
          ),
          onTap: () => _showMembers(group),
        ),
    ]);
  }

  Future<void> _addFavorite() async {
    final contact = await showOneUiSelectionDialog<_Contact>(
      context: context,
      title: '즐겨찾는 연락처 추가',
      cancelLabel: '취소',
      options: [
        for (final entry in _entries)
          OneUiSelectionOption(value: entry, label: entry.name),
      ],
    );
    if (mounted && contact != null) setState(() => _favorites.add(contact));
  }

  @override
  Widget build(BuildContext context) {
    final sections = <String, List<_Contact>>{};
    for (final contact in _entries) {
      (sections[contact.group] ??= []).add(contact);
    }
    final embedded = widget._onSearch != null;
    final actions = <Widget>[
      OneUiIconButton(
        icon: OneUiIcons.add,
        tooltip: '연락처 추가',
        size: 40,
        onPressed: _add,
      ),
      OneUiIconButton(
        icon: OneUiIcons.search,
        tooltip: '연락처 검색',
        size: 40,
        onPressed:
            widget._onSearch ??
            () => pushGalaxyScreen<void>(
              context,
              GalaxyScreen(
                title: '연락처 검색',
                showAppBar: false,
                body: _ContactList(
                  contacts: _entries,
                  onOpen: _open,
                  autofocus: true,
                ),
              ),
            ),
      ),
      OneUiIconButton(
        key: _menuAnchor,
        icon: OneUiIcons.moreVert,
        tooltip: '더보기',
        size: 40,
        onPressed: _more,
      ),
    ];
    final rows = <Widget>[
      if (!embedded) _ContactTile(_profile, onOpen: _open),
      if (_favorites.isNotEmpty) ...[
        const OneUiSectionHeader(
          title: '즐겨찾기',
          padding: EdgeInsets.fromLTRB(18, 14, 18, 7),
        ),
        if (_favoriteCards)
          LayoutBuilder(
            builder: (context, constraints) {
              final width = ((constraints.maxWidth - 20) / 3).clamp(0.0, 106.0);
              return Wrap(
                key: const ValueKey('galaxy-contact-favorites'),
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final contact in _favorites)
                    SizedBox(
                      width: width,
                      child: _FavoriteContactCard(
                        contact: contact,
                        onTap: () => _open(contact),
                      ),
                    ),
                ],
              );
            },
          )
        else
          OneUiCardGroup(
            dividerIndent: _contactNameInset,
            children: [
              for (final contact in _favorites)
                _ContactTile(contact, onOpen: _open),
            ],
          ),
      ] else ...[
        const SizedBox(height: 16),
        OneUiListTile(
          title: '즐겨찾는 연락처 추가',
          titleStyle: _contactNameStyle,
          minHeight: 53,
          padding: _contactRowPadding,
          leadingGap: _contactPhotoGap,
          leading: const _ContactShortcut(favorite: true),
          onTap: _addFavorite,
        ),
      ],
      if (embedded) ...[
        const OneUiSectionHeader(
          title: '내 프로필',
          padding: EdgeInsets.fromLTRB(18, 12, 18, 5),
        ),
        _ContactTile(_profile, onOpen: _open),
      ],
      const SizedBox(height: 16),
      OneUiListTile(
        title: '그룹',
        titleStyle: _contactNameStyle,
        minHeight: 53,
        padding: _contactRowPadding,
        leadingGap: _contactPhotoGap,
        leading: const _ContactShortcut(favorite: false),
        onTap: _groups,
      ),
      for (final section in sections.entries) ...[
        OneUiSectionHeader(
          title: section.key,
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 5),
        ),
        OneUiCardGroup(
          dividerIndent: _contactNameInset,
          children: [
            for (final contact in section.value)
              _ContactTile(contact, onOpen: _open),
          ],
        ),
      ],
    ];
    if (embedded) {
      final input = widget._controller;
      return IndexedStack(
        sizing: StackFit.expand,
        index: input == null ? 0 : 1,
        children: [
          OneUiCollapsingList(
            adaptiveHeader: true,
            title: '전화',
            subtitle: _phoneStorageOnly
                ? '휴대전화'
                : '전화번호가 있는 연락처 ${_entries.length}개',
            actions: actions,
            bottomPadding: 88,
            children: rows,
          ),
          if (input != null)
            _ContactList(
              controller: input,
              autofocus: widget._autofocus,
              contacts: _entries,
              onOpen: _open,
              onClose: widget._onClose,
            ),
        ],
      );
    }
    return GalaxyScreen.viewing(
      title: '연락처',
      headingSubtitle: _phoneStorageOnly ? '휴대전화' : null,
      surfaceColor: OneUiTheme.of(context).isDark
          ? null
          : const Color(0xFFF3F3F5),
      actions: actions,
      children: rows,
    );
  }
}

class _FavoriteContactCard extends StatelessWidget {
  const _FavoriteContactCard({required this.contact, required this.onTap});

  final _Contact contact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    return OneUiTappable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: PhysicalModel(
        elevation: 4,
        color: contact.accent,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(
                  contact.accent,
                  theme.colorScheme.containerBackground,
                  .28,
                )!,
                contact.accent,
              ],
            ),
          ),
          // favorite_card_list_item.xml: H,1:1.18, top guideline .1269,
          // photo height .476, bottom guideline .936. The width includes 8 dp
          // horizontal padding on both sides.
          child: LayoutBuilder(
            builder: (context, constraints) {
              final height = (constraints.maxWidth + 16) * 1.18;
              return SizedBox(
                height: height,
                child: Column(
                  children: [
                    SizedBox(height: height * .1269),
                    _ContactAvatar(
                      accent: contact.accent,
                      initial: contact.name.characters.first,
                      initialSize: 28,
                      size: height * .476,
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          contact.name,
                          style: OneUiTheme.withDeviceContrast(
                            context,
                            theme.textTheme.labelMedium.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFFFFFFFF),
                            ),
                            text: contact.name,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    SizedBox(height: height * (1 - .936)),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

String _contactInitials(String name) {
  // Unicode assigns 21 vowel × 28 final-consonant slots to each initial.
  const initials = 'ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ';
  return name.runes
      .map(
        (rune) => rune >= 0xAC00 && rune <= 0xD7A3
            ? initials[(rune - 0xAC00) ~/ 588]
            : String.fromCharCode(rune),
      )
      .join();
}

class _ContactEditor extends StatefulWidget {
  const _ContactEditor();

  @override
  State<_ContactEditor> createState() => _ContactEditorState();
}

class _ContactEditorState extends State<_ContactEditor> {
  String _name = '', _phone = '';

  @override
  Widget build(BuildContext context) => GalaxyScreen(
    title: '연락처 추가',
    body: GalaxyList(
      children: [
        const Center(child: _ContactAvatar(accent: _blue, size: 80)),
        const SizedBox(height: 20),
        OneUiTextFormField(
          label: '이름',
          prefixIcon: OneUiIcons.person,
          textInputAction: TextInputAction.next,
          onChanged: (value) => setState(() => _name = value.trim()),
        ),
        const SizedBox(height: 12),
        OneUiTextFormField(
          label: '전화번호',
          prefixIcon: OneUiIcons.phone,
          keyboardType: TextInputType.phone,
          onChanged: (value) => setState(() => _phone = value.trim()),
        ),
      ],
    ),
    bottom: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: OneUiActionBar(
        compact: true,
        actions: [
          OneUiToolbarAction(
            icon: OneUiIcons.close,
            label: '취소',
            onPressed: () => Navigator.of(context).pop(),
          ),
          OneUiToolbarAction(
            icon: OneUiIcons.check,
            label: '저장',
            onPressed: _name.isEmpty || _phone.isEmpty
                ? null
                : () => Navigator.of(context).pop<_Contact>((
                    name: _name,
                    phone: _phone,
                    group: String.fromCharCode(
                      _contactInitials(_name).runes.first,
                    ).toUpperCase(),
                    accent: _blue,
                    favorite: false,
                  )),
          ),
        ],
      ),
    ),
  );
}

class _ContactList extends StatefulWidget {
  const _ContactList({
    this.controller,
    this.autofocus = false,
    this.onClose,
    this.contacts = _contacts,
    this.onOpen,
  });

  final TextEditingController? controller;
  final bool autofocus;
  final VoidCallback? onClose;
  final List<_Contact> contacts;
  final ValueChanged<_Contact>? onOpen;

  @override
  State<_ContactList> createState() => _ContactListState();
}

class _ContactListState extends State<_ContactList> {
  late String _query = widget.controller?.text ?? '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final separators = RegExp(r'[\s()-]');
    final phoneQuery = query.replaceAll(separators, '');
    final isPhone = RegExp(r'^\+?[0-9]+$').hasMatch(phoneQuery);
    final contacts = widget.contacts
        .where(
          (contact) =>
              contact.name.toLowerCase().contains(query) ||
              _contactInitials(contact.name).toLowerCase().contains(query) ||
              contact.phone.contains(query) ||
              (isPhone &&
                  contact.phone
                      .replaceAll(separators, '')
                      .contains(phoneQuery)),
        )
        .toList();
    final input = OneUiSearchBar(
      actionStyle: OneUiSearchActionStyle.contacts,
      hintText: '연락처 검색',
      textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      controller: widget.controller,
      autofocus: widget.autofocus,
      showLeadingIcon: false,
      showVoiceIcon: false,
      onChanged: (value) => setState(() => _query = value),
    );
    final rows = [
      if (contacts.isEmpty)
        const GalaxyEmpty(
          text: '일치하는 연락처가 없어요.',
          style: TextStyle(fontSize: 17),
        )
      else ...[
        OneUiSectionHeader(
          title: query.isEmpty ? '연락처' : '검색 결과',
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 7),
        ),
        // On web, tapping outside an EditableText clears its focus before
        // navigation. Keep search results in the field's tap region so the
        // route restores focus when returning from contact details.
        TextFieldTapRegion(
          child: OneUiCardGroup(
            dividerIndent: _contactNameInset,
            children: [
              for (final contact in contacts)
                _ContactTile(contact, onOpen: widget.onOpen),
            ],
          ),
        ),
      ],
    ];
    return Column(
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 6, top: 4),
            child: OneUiIconButton(
              icon: OneUiIcons.back,
              tooltip: '검색 닫기',
              onPressed: widget.onClose ?? () => Navigator.of(context).pop(),
            ),
          ),
        ),
        Expanded(
          child: GalaxyList(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 24),
            children: rows,
          ),
        ),
        // bottom_search_view centers a 52dp plate in a 70dp frame.
        // The 10dp outer margin and 2dp padding precede the painted plate.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: input,
        ),
      ],
    );
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile(this.contact, {this.onOpen});

  final _Contact contact;
  final ValueChanged<_Contact>? onOpen;

  @override
  Widget build(BuildContext context) => OneUiListTile(
    title: contact.name,
    titleWidget: LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(
            text: contact.name,
            style: DefaultTextStyle.of(context).style,
          ),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout(maxWidth: constraints.maxWidth);
        final vertical = painter.didExceedMaxLines ? 12.0 : 14.5;
        painter.dispose();
        return Padding(
          padding: EdgeInsets.symmetric(vertical: vertical),
          child: Text(contact.name),
        );
      },
    ),
    titleStyle: _contactNameStyle,
    borderRadius: BorderRadius.circular(8),
    padding: _contactRowPadding,
    minHeight: 53,
    leadingGap: _contactPhotoGap,
    leading: _ContactAvatar(
      size: _contactPhotoSize,
      accent: contact.accent,
      initial: contact.group.isEmpty ? null : contact.name.characters.first,
    ),
    onTap: () {
      if (onOpen case final open?) {
        open(contact);
      } else {
        pushGalaxyScreen<void>(context, _ContactDetails(contact));
      }
    },
  );
}

// ContactPhoto loads a 6dp inset drawable into a bitmap at intrinsic size,
// then fits that bitmap inside round_photo (36dp). The circle is independent.
class _ContactShortcut extends StatelessWidget {
  const _ContactShortcut({required this.favorite});
  final bool favorite;
  static const _group = OneUiIconData(
    name: 'ic_group_person',
    viewBoxWidth: 22.0,
    viewBoxHeight: 22.0,
    fillEvenOdd: false,
    paths: [
      'M14.458,10.628C15.701,10.628 16.709,9.622 16.709,8.379C16.709,7.135 15.701,6.128 14.458,6.128C13.216,6.128 12.209,7.135 12.209,8.379C12.209,9.622 13.216,10.628 14.458,10.628ZM14.214,11.804C13.811,11.804 13.42,11.859 13.048,11.951C13.928,12.931 14.46,14.164 14.46,15.486V16.979C14.46,17.476 14.864,17.879 15.36,17.879H17.764C18.261,17.879 18.663,17.476 18.663,16.979V15.649C18.663,13.655 16.671,11.804 14.214,11.804ZM8.111,11.36C5.474,11.36 3.336,13.346 3.336,15.486V16.979C3.336,17.476 3.74,17.879 4.236,17.879H11.985C12.482,17.879 12.885,17.476 12.885,16.979V15.486C12.885,13.346 10.748,11.36 8.111,11.36ZM8.111,9.859C9.696,9.859 10.98,8.575 10.98,6.99C10.98,5.405 9.696,4.121 8.111,4.121C6.526,4.121 5.242,5.405 5.242,6.99C5.242,8.575 6.526,9.859 8.111,9.859Z',
    ],
  );
  static const _star = OneUiIconData(
    name: 'ic_add_to_favorite_star_plus',
    viewBoxWidth: 24.0,
    viewBoxHeight: 24.0,
    fillEvenOdd: true,
    paths: [
      'M12.221,3.526C12.32,3.575 12.4,3.655 12.448,3.753L14.928,8.77L20.471,9.575C20.744,9.614 20.934,9.868 20.894,10.141C20.878,10.25 20.827,10.351 20.748,10.427L16.737,14.333L17.684,19.846C17.731,20.119 17.548,20.377 17.275,20.424C17.167,20.442 17.055,20.425 16.958,20.374L12,17.77L7.041,20.374C6.797,20.502 6.494,20.408 6.365,20.164C6.314,20.066 6.296,19.955 6.315,19.846L7.262,14.333L3.251,10.427C3.053,10.235 3.049,9.918 3.242,9.72C3.319,9.642 3.419,9.59 3.528,9.575L9.072,8.77L11.551,3.753C11.673,3.506 11.973,3.404 12.221,3.526ZM12.013,9.214C11.682,9.214 11.413,9.483 11.413,9.814L11.413,11.714L9.508,11.715C9.176,11.715 8.907,11.984 8.907,12.315C8.907,12.646 9.176,12.915 9.508,12.915L11.413,12.914L11.413,14.816C11.413,15.147 11.682,15.416 12.013,15.416C12.345,15.416 12.614,15.147 12.614,14.816L12.614,12.914L14.516,12.915C14.848,12.915 15.117,12.646 15.117,12.315C15.117,11.984 14.848,11.715 14.516,11.715L12.614,11.714L12.614,9.814C12.614,9.483 12.345,9.214 12.013,9.214Z',
    ],
  );

  @override
  Widget build(BuildContext context) {
    final glyph = favorite ? _star : _group;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: favorite ? const Color(0xFFFFB64C) : const Color(0xFFBCBCBC),
      ),
      child: SizedBox.square(
        dimension: _contactPhotoSize,
        child: Center(
          child: OneUiIcon(
            glyph,
            size:
                _contactPhotoSize *
                glyph.viewBoxWidth /
                (glyph.viewBoxWidth + 12),
            color: favorite ? const Color(0xFFFFFFFF) : const Color(0xCCFFFFFF),
          ),
        ),
      ),
    );
  }
}

class _ContactAvatar extends StatelessWidget {
  const _ContactAvatar({
    required this.accent,
    this.initial,
    this.initialSize,
    this.size = 34,
  });

  final Color accent;
  final String? initial;
  final double? initialSize;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color.alphaBlend(
          accent.withValues(alpha: theme.isDark ? .55 : .23),
          theme.colorScheme.containerBackground,
        ),
      ),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: ExcludeSemantics(
            child: initial == null
                ? OneUiIcon(
                    OneUiIcons.person,
                    size: size * .56,
                    color: theme.isDark ? OneUiColors.white : accent,
                  )
                : Text(
                    initial!,
                    textScaler: TextScaler.noScaling,
                    style: theme.textTheme.body.copyWith(
                      fontSize: initialSize ?? size * .45,
                      color: theme.isDark ? OneUiColors.white : accent,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _ContactDetails extends StatefulWidget {
  const _ContactDetails(
    this.contact, {
    this.favorite,
    this.onFavoriteChanged,
    this.groupName,
    this.onOpenGroup,
  });

  final _Contact contact;
  final bool? favorite;
  final ValueChanged<bool>? onFavoriteChanged;
  final String? groupName;
  final VoidCallback? onOpenGroup;

  @override
  State<_ContactDetails> createState() => _ContactDetailsState();
}

Future<void> _composeFor(BuildContext context, _Contact contact) async {
  final draft = await pushGalaxyScreen<_Draft>(
    context,
    _ComposeMessage(recipient: contact.name),
  );
  if (!context.mounted || draft == null) return;
  await pushGalaxyScreen<void>(
    context,
    _Conversation(
      thread: (
        name: draft.recipient,
        sim: draft.sim,
        unread: false,
        messages: [_Message.reply(draft.text)],
      ),
    ),
  );
}

class _ContactDetailsState extends State<_ContactDetails> {
  late bool _favorite = widget.favorite ?? widget.contact.favorite;

  Future<void> _message() => _composeFor(context, widget.contact);

  @override
  Widget build(BuildContext context) {
    final contact = widget.contact;
    final theme = OneUiTheme.of(context);
    return GalaxyScreen(
      title: '연락처 상세',
      showTitle: false,
      body: GalaxyList(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
        children: [
          OneUiCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              contact.name,
                              style: theme.textTheme.heading.copyWith(
                                fontSize: 29,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                '휴대전화',
                                style: theme.textTheme.bodyEmphasised.copyWith(
                                  fontSize: 16,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                contact.phone,
                                style: theme.textTheme.bodyEmphasised.copyWith(
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _ContactAvatar(
                      accent: contact.accent,
                      initial: contact.group.isEmpty
                          ? null
                          : contact.name.characters.first,
                      size: 46,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 16,
                  children: [
                    OneUiIconButton(
                      icon: OneUiIcons.call,
                      tooltip: '통화 미리보기',
                      style: OneUiIconButtonStyle.tonal,
                      color: theme.colorScheme.primary,
                      onPressed: () => showOneUiToast(
                        context: context,
                        message: '샘플 번호 ${contact.phone}',
                      ),
                    ),
                    OneUiIconButton(
                      icon: OneUiIcons.message,
                      tooltip: '메시지 작성',
                      style: OneUiIconButtonStyle.tonal,
                      color: theme.colorScheme.primary,
                      onPressed: _message,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (widget.groupName case final group?) ...[
            OneUiListTile(
              title: '그룹',
              titleStyle: theme.textTheme.caption.copyWith(
                fontSize: 13,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              subtitle: group,
              subtitleStyle: theme.textTheme.body.copyWith(fontSize: 17),
              onTap: widget.onOpenGroup,
            ),
            const SizedBox(height: 12),
          ],
          Center(
            child: OneUiButton(
              variant: OneUiButtonVariant.tonal,
              onPressed: () => showOneUiSelectionDialog<bool>(
                context: context,
                title: '저장 위치',
                cancelLabel: '닫기',
                selectedValue: true,
                options: const [
                  OneUiSelectionOption(value: true, label: '휴대전화'),
                ],
              ),
              child: const Text(
                '저장 위치',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17),
              ),
            ),
          ),
        ],
      ),
      bottom: widget.onFavoriteChanged == null
          ? null
          : Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: OneUiActionBar(
                compact: true,
                showIcons: true,
                actions: [
                  OneUiToolbarAction(
                    icon: _favorite ? OneUiIcons.star : OneUiIcons.starOutline,
                    label: '즐겨찾기',
                    semanticsLabel: _favorite ? '즐겨찾기 해제' : '즐겨찾기 추가',
                    selected: _favorite,
                    onPressed: () {
                      setState(() => _favorite = !_favorite);
                      widget.onFavoriteChanged!(_favorite);
                    },
                  ),
                ],
              ),
            ),
    );
  }
}

class _Message {
  const _Message(this.text, this.sentAt, {this.outgoing = false});

  _Message.reply(String text)
    : this(text, WidgetsBinding.instance.samplingClock.now(), outgoing: true);

  final String text;
  final DateTime sentAt;
  final bool outgoing;

  String get minute => sentAt.minute.toString().padLeft(2, '0');
  String get time => '${sentAt.hour.toString().padLeft(2, '0')}:$minute';
  String get date => '${sentAt.month}월 ${sentAt.day}일';
  String get dayLabel => '$date ${'월화수목금토일'[sentAt.weekday - 1]}요일';

  bool sameDate(DateTime other) =>
      sentAt.year == other.year &&
      sentAt.month == other.month &&
      sentAt.day == other.day;

  bool groupsWith(_Message other) =>
      outgoing == other.outgoing &&
      sameDate(other.sentAt) &&
      sentAt.hour == other.sentAt.hour &&
      sentAt.minute == other.sentAt.minute;

  String previewTime(DateTime now) {
    if (sameDate(now)) {
      if (now.difference(sentAt).inMinutes == 0) return '방금';
      final hour = (sentAt.hour + 11) % 12 + 1;
      return '${sentAt.hour < 12 ? '오전' : '오후'} $hour:$minute';
    }
    return sameDate(DateTime(now.year, now.month, now.day - 1)) ? '어제' : date;
  }
}

typedef _Thread = ({
  int sim,
  String name,
  bool unread,
  List<_Message> messages,
});
typedef _Draft = ({String recipient, String text, int sim});

enum _InboxTab {
  all('전체'),
  unread('미확인'),
  notices('안내 문자'),
  friends('친구'),
  group('모임');

  const _InboxTab(this.label);
  final String label;
}

enum _MessagesMenu {
  delete('삭제'),
  category('카테고리 편집'),
  stars('별표 메시지'),
  blocked('차단된 메시지'),
  trash('휴지통'),
  settings('설정');

  const _MessagesMenu(this.label);
  final String label;
}

// Chat+ uses a 79 by 39 dp graphic, independent of system text scale.
// Draw the rounded strokes at the native proportions and retain the
// localized accessible name separately from the route title.
class _InboxHeading extends StatelessWidget {
  const _InboxHeading();

  @override
  Widget build(BuildContext context) {
    final dark = OneUiTheme.of(context).isDark;
    return Semantics(
      label: '채팅 플러스',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 10),
        child: Transform.translate(
          offset: const Offset(-1 / 6, -1),
          child: CustomPaint(
            size: const Size(79, 39),
            painter: _ChatPlusPainter(dark),
          ),
        ),
      ),
    );
  }
}

class _ChatPlusPainter extends CustomPainter {
  const _ChatPlusPainter(this.dark);

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = Color(dark ? 0xfffafaff : 0xff010102);
    void bar(double x, double y, double w, double h) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          const Radius.circular(2.5),
        ),
        ink,
      );
    }

    canvas.save();
    canvas.scale(size.width / 237, size.height / 117);
    // 채
    bar(19, 18, 13.5, 44);
    bar(2.5, 30, 45.5, 12);
    canvas.drawPath(
      Path()
        ..moveTo(19, 57)
        ..lineTo(32.5, 57)
        ..lineTo(32.5, 59)
        ..lineTo(49.5, 77)
        ..quadraticBezierTo(51, 79, 49, 81)
        ..lineTo(44.5, 85.5)
        ..quadraticBezierTo(43, 87, 41, 85)
        ..lineTo(26, 69.5)
        ..lineTo(9, 86)
        ..quadraticBezierTo(7, 88, 5, 86)
        ..lineTo(.8, 81.8)
        ..quadraticBezierTo(-.8, 80, 1, 78)
        ..lineTo(19, 60)
        ..close(),
      ink,
    );
    bar(56, 19.5, 13, 86);
    bar(78.5, 18, 12.5, 90.5);
    bar(66, 51.5, 14, 11.5);

    // 팅
    bar(101.7, 18, 50, 11.5);
    bar(101.7, 18, 13, 51);
    bar(112, 37.5, 36.6, 11);
    canvas.drawPath(
      Path()
        ..moveTo(103, 58)
        ..quadraticBezierTo(133, 58, 154, 56)
        ..quadraticBezierTo(157, 55.5, 157, 59)
        ..lineTo(157.5, 64.5)
        ..quadraticBezierTo(157.5, 67, 155, 67)
        ..quadraticBezierTo(138, 69, 105, 69)
        ..quadraticBezierTo(102, 69, 102, 66)
        ..close(),
      ink,
    );
    bar(165.8, 18, 13, 53.5);
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addOval(const Rect.fromLTWH(125.7, 71.3, 50.5, 42.7))
        ..addOval(const Rect.fromLTWH(138.5, 82.8, 25, 19.6)),
      ink,
    );
    ink.color = Color(dark ? 0xff0087f8 : 0xff006ed7);
    bar(190, 16.8, 47, 10.8);
    bar(207.8, 0, 11.4, 44.5);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ChatPlusPainter oldDelegate) => dark != oldDelegate.dark;
}

class GalaxyMessagesDemo extends StatefulWidget {
  const GalaxyMessagesDemo({super.key});

  @override
  State<GalaxyMessagesDemo> createState() => _GalaxyMessagesDemoState();
}

// Local examples only. A full inbox lets the list travel past the point
// where the category strip detaches from the expanded heading.
const _sampleNotices = [
  ('시립 도서관', '신청한 책을 찾으실 수 있어요. 대출 기한은 토요일까지입니다.'),
  ('푸른길 배송', '배송이 완료되었습니다. 문 앞 보관함을 확인해 주세요.'),
  ('동네 극장', '예매하신 영화가 내일 오후 7시에 시작됩니다.'),
  ('한강 문화센터', '토요일 드로잉 강좌가 2층으로 변경됐습니다.'),
  ('소리 우체국', '보내신 등기가 도착했습니다.'),
  ('햇살 세탁소', '맡기신 옷의 세탁이 끝났습니다.'),
  ('달빛 서점', '작가와의 만남 참가 신청이 완료되었어요.'),
  ('초록 자전거', '자전거 반납이 완료됐어요. 오늘도 안전한 하루 보내세요.'),
  ('다온 마켓', '주문하신 상품이 준비됐습니다.'),
  ('봄날 사진관', '요청하신 사진이 준비됐어요. 편하신 시간에 방문해 주세요.'),
  ('바다 기차', '승차권 예매가 완료되었습니다.'),
  ('도시 박물관', '특별전 관람 예약 하루 전입니다.'),
];

List<_Thread> _sampleThreads(DateTime now) {
  // Keep the newest sample earlier than any reply, even before 10:30.
  final offset = now.isBefore(DateTime(now.year, now.month, now.day, 10, 30))
      ? 1
      : 0;
  DateTime at(int daysAgo, int hour, int minute) =>
      DateTime(now.year, now.month, now.day - offset - daysAgo, hour, minute);

  return [
    (
      name: '디자인 팀',
      sim: 1,
      unread: true,
      messages: [
        _Message('새 시안을 공유했어요.', at(0, 10, 28)),
        _Message('고마워요! 오늘 오후에 확인할게요.', at(0, 10, 29), outgoing: true),
        _Message('화면을 살펴본 뒤 의견을 부탁해요. 다음 회의에서 함께 이야기해요.', at(0, 10, 30)),
      ],
    ),
    (
      name: '가람',
      sim: 2,
      unread: false,
      messages: [
        _Message('날씨가 많이 풀렸네.\n이번 주말에 같이 걸을까?', at(9, 19, 8)),
        _Message('산책 코스 찾아봤어.\n호수 옆으로 길이 있대.', at(8, 13, 25)),
        _Message('한 바퀴 다 돌면\n한 시간 정도 걸린대.', at(8, 13, 26)),
        _Message('중간에 카페도 있어.\n잠깐 쉬었다 가기 좋겠어.', at(8, 13, 46)),
        _Message('토요일 산책은 10시야.\n편한 운동화를 챙겨 줘.', at(1, 19, 32)),
        _Message('나 이제 출발해.\n공원 입구에서 만나자!', at(0, 9, 12)),
        _Message('응!', at(0, 9, 15), outgoing: true),
      ],
    ),
    (
      name: '독서 모임',
      sim: 1,
      unread: false,
      messages: [_Message('이번 달 책은 다음 모임에서 골라요.', at(1, 17, 30))],
    ),
    (
      name: '동네 공방',
      sim: 2,
      unread: false,
      messages: [_Message('수업 준비물은 공방에 있어요.', at(1, 10, 30))],
    ),
    (
      name: '귤빛 책방',
      sim: 2,
      unread: true,
      messages: [_Message('예약한 책이 도착했어요. 토요일까지 방문하실 수 있습니다.', at(7, 11, 10))],
    ),
    (
      name: '윤슬 모임',
      sim: 2,
      unread: false,
      messages: [_Message('이번 주 사진을 정리해 두었습니다.', at(8, 15, 20))],
    ),
    (
      name: '나래',
      sim: 1,
      unread: false,
      messages: [_Message('덕분에 위치를 찾았어. 고마워!', at(9, 10, 30))],
    ),
    for (final (index, (name, text)) in _sampleNotices.indexed)
      (
        name: name,
        sim: 1 + index % 2,
        unread: index == 0 || index == 3,
        messages: [_Message(text, at(10 + index, 15, 24))],
      ),
  ];
}

class _GalaxyMessagesDemoState extends State<GalaxyMessagesDemo> {
  final _threads = _sampleThreads(WidgetsBinding.instance.samplingClock.now());
  final _menuAnchor = GlobalKey();
  final _trash = <String>{};
  final _blocked = <String>{};
  final _stars = <(String, int)>{};
  Set<String> _group = {};
  _InboxTab _tab = _InboxTab.all;
  int _sim = 0;
  bool _showPreview = true;
  bool _searching = false;
  final _search = TextEditingController();
  static const _threadColors = [_blue, _violet, _teal, Color(0xFFAA526B)];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _inbox(_Thread thread) =>
      !_trash.contains(thread.name) && !_blocked.contains(thread.name);

  bool _matches(_InboxTab tab, _Thread thread) => switch (tab) {
    _InboxTab.all => true,
    _InboxTab.unread => thread.unread,
    _InboxTab.notices => _sampleNotices.any(
      (sample) => sample.$1 == thread.name,
    ),
    _InboxTab.friends => thread.name == '가람' || thread.name == '나래',
    _InboxTab.group => _group.contains(thread.name),
  };

  bool _visible(_Thread thread) {
    final query = _search.text.trim();
    return _inbox(thread) &&
        (_sim == 0 || thread.sim == _sim) &&
        _matches(_tab, thread) &&
        (thread.name.contains(query) ||
            thread.messages.any((message) => message.text.contains(query)));
  }

  Future<void> _filter() async {
    final result = await showOneUiSelectionDialog<int>(
      context: context,
      title: '전체 탭에 표시할 항목 선택',
      options: const [
        OneUiSelectionOption(value: 0, label: '모든 SIM'),
        OneUiSelectionOption(value: 1, label: 'SIM 1'),
        OneUiSelectionOption(value: 2, label: 'SIM 2'),
      ],
      selectedValue: _sim,
      cancelLabel: '취소',
      confirmLabel: '확인',
    );
    if (mounted && result != null) setState(() => _sim = result);
  }

  Future<void> _threadActions(_Thread thread) async {
    final last = (thread.name, thread.messages.length - 1);
    final starred = _stars.contains(last);
    final block = await showOneUiSelectionMenu<bool>(
      context: context,
      title: thread.name,
      options: [
        OneUiSelectionOption(
          value: false,
          label: starred ? '최근 메시지 별표 해제' : '최근 메시지에 별표 추가',
        ),
        const OneUiSelectionOption(value: true, label: '대화 차단'),
      ],
    );
    if (!mounted || block == null) return;
    setState(() {
      if (block) {
        _blocked.add(thread.name);
      } else if (starred) {
        _stars.remove(last);
      } else {
        _stars.add(last);
      }
    });
  }

  Future<void> _starredMessages() async {
    final options = [
      for (final (i, thread) in _threads.indexed)
        if (_inbox(thread))
          for (final (j, message) in thread.messages.indexed)
            if (_stars.contains((thread.name, j)))
              OneUiSelectionOption(
                value: (i, j),
                label: thread.name,
                subtitle: message.text,
              ),
    ];
    if (options.isEmpty) {
      showOneUiToast(context: context, message: '대화를 길게 눌러 최근 메시지에 별표를 추가하세요.');
      return;
    }
    final selected = await showOneUiSelectionDialog<(int, int)>(
      context: context,
      title: '별표 메시지',
      options: options,
      showRadioIndicators: false,
      cancelLabel: '닫기',
    );
    if (mounted && selected != null) _openThread(selected.$1);
  }

  Future<void> _more() async {
    final action = await showOneUiDropdownMenuFromKey<_MessagesMenu>(
      context: context,
      anchorKey: _menuAnchor,
      profile: OneUiDropdownMenuProfile.floatingToolbar,
      barrierLabel: '메뉴 닫기',
      items: [
        for (final item in _MessagesMenu.values)
          OneUiMenuItem(value: item, label: item.label),
      ],
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _MessagesMenu.stars:
        return _starredMessages();
      case _MessagesMenu.settings:
        final preview = await showOneUiSelectionDialog<bool>(
          context: context,
          title: '메시지 미리보기',
          options: const [
            OneUiSelectionOption(value: true, label: '내용 표시'),
            OneUiSelectionOption(value: false, label: '내용 숨기기'),
          ],
          selectedValue: _showPreview,
          cancelLabel: '취소',
        );
        if (mounted && preview != null) setState(() => _showPreview = preview);
      case _MessagesMenu.delete:
        await _chooseThreads(
          '삭제할 대화 선택',
          '삭제',
          _threads.where(_visible),
          _trash.addAll,
        );
      case _MessagesMenu.category:
        await _chooseThreads('모임 탭에 표시할 대화', '저장', _threads.where(_inbox), (
          names,
        ) {
          _group = names;
          if (_tab == _InboxTab.group && names.isEmpty) _tab = _InboxTab.all;
        }, initial: _group);
      case _MessagesMenu.blocked:
        await _chooseThreads(
          '차단된 메시지',
          '차단 해제',
          _threads.where((t) => _blocked.contains(t.name)),
          _blocked.removeAll,
        );
      case _MessagesMenu.trash:
        await _chooseThreads(
          '휴지통',
          '복원',
          _threads.where((t) => _trash.contains(t.name)),
          _trash.removeAll,
        );
    }
  }

  Future<void> _chooseThreads(
    String title,
    String confirm,
    Iterable<_Thread> threads,
    ValueChanged<Set<String>> apply, {
    Set<String> initial = const {},
  }) async {
    if (threads.isEmpty) {
      showOneUiToast(context: context, message: '선택할 대화가 없어요.');
      return;
    }
    final selected = await showOneUiMultiChoiceDialog<String>(
      context: context,
      title: title,
      options: [
        for (final thread in threads)
          OneUiSelectionOption(
            value: thread.name,
            label: thread.name,
            subtitle: 'SIM ${thread.sim}',
          ),
      ],
      initialValues: initial,
      confirmLabel: confirm,
      cancelLabel: '취소',
    );
    if (mounted && selected != null) setState(() => apply(selected));
  }

  void _openThread(int index) {
    final thread = _threads[index];
    setState(
      () => _threads[index] = (
        name: thread.name,
        sim: thread.sim,
        unread: false,
        messages: thread.messages,
      ),
    );
    pushGalaxyScreen<void>(
      context,
      _Conversation(
        thread: _threads[index],
        onReply: (message) => setState(() {
          final current = _threads[index];
          _threads[index] = (
            name: current.name,
            sim: current.sim,
            unread: false,
            messages: [...current.messages, message],
          );
        }),
      ),
    );
  }

  Future<void> _compose() async {
    final result = await pushGalaxyScreen<_Draft>(
      context,
      _ComposeMessage(initialSim: _sim == 0 ? 1 : _sim),
    );
    if (!mounted || result == null) return;
    final index = _threads.indexWhere(
      (thread) => thread.name == result.recipient,
    );
    final previous = index == -1 ? null : _threads[index];
    if (_blocked.contains(result.recipient)) {
      showOneUiToast(context: context, message: '차단을 해제한 후 대화에 추가하세요.');
      return;
    }
    setState(() {
      if (index != -1) _threads.removeAt(index);
      _tab = _InboxTab.all;
      _trash.remove(result.recipient);
      _threads.insert(0, (
        name: result.recipient,
        sim: result.sim,
        unread: false,
        messages: [...?previous?.messages, _Message.reply(result.text)],
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = WidgetsBinding.instance.samplingClock.now();
    final visible = _threads.asMap().entries.where(
      (entry) => _visible(entry.value),
    );
    final unread = _threads.where(
      (thread) =>
          thread.unread && _inbox(thread) && (_sim == 0 || thread.sim == _sim),
    );
    const marker = OneUiBadge(semanticLabel: '새 메시지');
    final tabs = [
      for (final tab in _InboxTab.values)
        if (tab != _InboxTab.group || _group.isNotEmpty) tab,
    ];
    return GalaxyScreen.viewing(
      title: '메시지',
      expandedTitle: const _InboxHeading(),
      surfaceColor: OneUiTheme.of(context).isDark
          ? null
          : const Color(0xFFF3F3F5),
      toolbarContent: OneUiTopNavBar(
        design: OneUiTopNavDesign.category,
        tabs: [for (final tab in tabs) tab.label],
        badges: [
          for (final tab in tabs)
            if (tab != _InboxTab.all &&
                unread.any((thread) => _matches(tab, thread)))
              marker
            else
              null,
        ],
        selectedIndex: tabs.indexOf(_tab),
        onSelected: (index) => setState(() => _tab = tabs[index]),
      ),
      actions: [
        OneUiIconButton(
          icon: OneUiIcons.conversationFilter,
          tooltip: '대화 필터',
          onPressed: _filter,
          size: 40,
        ),
        OneUiIconButton(
          icon: _searching ? OneUiIcons.close : OneUiIcons.toolbarSearch,
          tooltip: _searching ? '검색 닫기' : '대화 검색',
          size: 40,
          onPressed: () => setState(() {
            _searching = !_searching;
            if (!_searching) _search.clear();
          }),
        ),
        OneUiIconButton(
          key: _menuAnchor,
          iconWidget: const GalaxyToolbarIcon.more(),
          tooltip: '더보기',
          size: 40,
          onPressed: _more,
        ),
      ],
      fab: Padding(
        padding: const EdgeInsetsDirectional.only(end: 8, bottom: 8),
        child: GalaxyComposeButton.messages(onPressed: _compose),
      ),
      bottom: _searching
          ? Padding(
              padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
              child: OneUiSearchBar(
                actionStyle: OneUiSearchActionStyle.messages,
                hintText: '대화 검색',
                textStyle: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
                autofocus: true,
                showVoiceIcon: false,
                controller: _search,
                onChanged: (_) => setState(() {}),
              ),
            )
          : null,
      children: [
        if (visible.isEmpty)
          GalaxyEmpty(
            text: _search.text.trim().isEmpty && _tab == _InboxTab.unread
                ? '읽지 않은 대화가 없어요.'
                : '일치하는 대화가 없어요.',
            style: const TextStyle(fontSize: 17),
            icon: OneUiIcons.message,
          )
        else
          OneUiCardGroup(
            dividerIndent: 66,
            dividerEndIndent: 18,
            dividerThickness: 3 / MediaQuery.devicePixelRatioOf(context),
            children: [
              for (final entry in visible)
                OneUiConversationTile(
                  avatar: _ContactAvatar(
                    accent: _threadColors[entry.key % _threadColors.length],
                  ),
                  title: entry.value.name,
                  preview: _showPreview
                      ? entry.value.messages.last.text
                      : '내용 숨김',
                  onLongPress: () => _threadActions(entry.value),
                  timestamp: entry.value.messages.last.previewTime(now),
                  unread: entry.value.unread,
                  onTap: () => _openThread(entry.key),
                ),
            ],
          ),
      ],
    );
  }
}

class _Conversation extends StatefulWidget {
  const _Conversation({required this.thread, this.onReply});

  final _Thread thread;
  final ValueChanged<_Message>? onReply;

  @override
  State<_Conversation> createState() => _ConversationState();
}

class _ConversationState extends State<_Conversation> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();
  late final _messages = [...widget.thread.messages];
  bool _details = false;
  bool _muted = false;

  void _reply() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    final message = _Message.reply(text);
    setState(() => _messages.add(message));
    widget.onReply?.call(message);
    _input.clear();
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: OneUiMotion.fast,
        curve: OneUiMotion.standard,
      );
    }
  }

  Future<void> _more() async {
    final choice = await showOneUiSelectionDialog<int>(
      context: context,
      title: widget.thread.name,
      cancelLabel: '닫기',
      showRadioIndicators: false,
      options: [
        const OneUiSelectionOption(value: 0, label: '대화 정보'),
        OneUiSelectionOption(value: 1, label: _muted ? '알림 켜기' : '알림 끄기'),
      ],
    );
    if (!mounted || choice == null) return;
    setState(() {
      if (choice == 0) {
        _details = true;
      } else {
        _muted = !_muted;
      }
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final thread = widget.thread;
    return OneUiScaffold(
      useSafeArea: false,
      backgroundColor: theme.isDark
          ? const Color(0xff010102)
          : const Color(0xfffcfcff),
      appBar: OneUiConversationBar(
        title: thread.name,
        sim: OneUiMessageSimIcon(sim: thread.sim),
        expanded: _details,
        backLabel: '뒤로',
        moreLabel: '대화 더보기',
        onTitlePressed: () => setState(() => _details = !_details),
        onMore: _more,
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Column(
          children: [
            AnimatedSize(
              duration: OneUiMotion.resolveDuration(
                context,
                OneUiMotion.normal,
              ),
              curve: OneUiMotion.standard,
              child: _details
                  ? OneUiListTile(
                      title: thread.name,
                      subtitle:
                          'SIM ${thread.sim} · ${_muted ? "알림 꺼짐" : "알림 켜짐"}',
                    )
                  : const SizedBox(width: double.infinity),
            ),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _focus.unfocus,
                // Short conversations start below the toolbar. A full list
                // keeps its newest item above the composer when the IME opens.
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ListView.builder(
                    controller: _scroll,
                    reverse: true,
                    shrinkWrap: true,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.only(bottom: 20),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final i = _messages.length - 1 - index;
                      final message = _messages[i];
                      final previous = i == 0 ? null : _messages[i - 1];
                      final continues =
                          index > 0 && message.groupsWith(_messages[i + 1]);
                      final bubble = OneUiMessageBubble(
                        text: message.text,
                        outgoing: message.outgoing,
                        time: continues ? null : message.time,
                        continues: continues,
                        grouped:
                            previous != null && message.groupsWith(previous),
                      );
                      if (previous != null &&
                          message.sameDate(previous.sentAt)) {
                        return bubble;
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          OneUiMessageDateSeparator(
                            label: message.dayLabel,
                            first: i == 0,
                          ),
                          bubble,
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
            _SampleComposer(input: _input, focus: _focus, onSend: _reply),
          ],
        ),
      ),
    );
  }
}

/// All attachments and replies stay in the local demonstration.
class _SampleComposer extends StatelessWidget {
  const _SampleComposer({
    required this.input,
    required this.onSend,
    this.focus,
    this.sim,
    this.onSimPressed,
  });

  final TextEditingController input;
  final FocusNode? focus;
  final VoidCallback? onSend, onSimPressed;
  final int? sim;

  Future<void> _insert(
    BuildContext context,
    String title,
    List<String> choices,
  ) async {
    final value = await showOneUiSelectionDialog<String>(
      context: context,
      title: title,
      cancelLabel: '취소',
      showRadioIndicators: false,
      options: [
        for (final item in choices)
          OneUiSelectionOption(value: item, label: item),
      ],
    );
    if (value == null || !context.mounted) return;
    final selection = input.selection;
    final start = selection.isValid ? selection.start : input.text.length;
    final end = selection.isValid ? selection.end : start;
    input.value = TextEditingValue(
      text: input.text.replaceRange(start, end, value),
      selection: TextSelection.collapsed(offset: start + value.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom > 16 ? bottom : 0),
      child: ValueListenableBuilder(
        valueListenable: input,
        builder: (context, value, _) {
          final text = value.text;
          final capacity = text.codeUnits.any((c) => c > 127) ? 70 : 160;
          return OneUiMessageComposer(
            controller: input,
            focusNode: focus,
            hintText: '문자 메시지',
            sendLabel: '보내기',
            galleryLabel: '갤러리',
            cameraLabel: '카메라',
            attachLabel: '추가',
            stickerLabel: '스티커',
            voiceLabel: '음성 메시지',
            expandLabel: '첨부 도구 펼치기',
            simLabel: sim == null ? null : 'SIM $sim',
            simIcon: sim == null ? null : OneUiMessageSimIcon(sim: sim!),
            onSimPressed: onSimPressed,
            counterText: text.isEmpty
                ? null
                : text.length > capacity
                ? 'MMS'
                : '${capacity - text.length}/$capacity',
            onSend: onSend,
            onGallery: () => _insert(context, '샘플 사진', ['🏞️', '🌅', '🌷']),
            onCamera: () => _insert(context, '샘플 사진', ['📷', '🌄']),
            onVoice: () =>
                _insert(context, '샘플 음성 메시지', ['🎙️ 0:05', '🎙️ 0:12']),
            onSticker: () => _insert(context, '스티커', ['🙂', '❤️', '👍', '🎉']),
            onAttach: () =>
                _insert(context, '추가', ['📍 서울역', '📆 내일 오후 2시', '📎 회의 자료']),
          );
        },
      ),
    );
  }
}

class _ComposeMessage extends StatefulWidget {
  const _ComposeMessage({this.recipient, this.initialSim = 1});

  final int initialSim;

  final String? recipient;

  @override
  State<_ComposeMessage> createState() => _ComposeMessageState();
}

class _ComposeMessageState extends State<_ComposeMessage> {
  late final _recipient = TextEditingController(text: widget.recipient);
  final _message = TextEditingController();
  final _focus = FocusNode();
  late int _sim = widget.initialSim;

  @override
  void dispose() {
    _recipient.dispose();
    _message.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => OneUiScaffold(
    useSafeArea: false,
    appBar: const SafeArea(
      bottom: false,
      child: OneUiTopAppBar(
        title: '새 메시지',
        style: OneUiTopAppBarStyle.legacy,
        height: 60,
      ),
    ),
    body: SafeArea(
      top: false,
      bottom: false,
      child: Column(
        children: [
          Expanded(
            child: GalaxyList(
              children: [
                OneUiTextField(
                  label: '받는 사람',
                  hintText: '샘플 이름 입력',
                  controller: _recipient,
                ),
                const OneUiSectionHeader(title: '샘플 연락처'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final contact in _contacts)
                      OneUiButton(
                        label: contact.name,
                        size: OneUiButtonSize.small,
                        variant: OneUiButtonVariant.tonal,
                        onPressed: () {
                          _recipient.text = contact.name;
                          _focus.requestFocus();
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          ValueListenableBuilder(
            valueListenable: _recipient,
            builder: (context, recipient, _) => _SampleComposer(
              input: _message,
              focus: _focus,
              sim: _sim,
              onSimPressed: () => setState(() => _sim = 3 - _sim),
              onSend: recipient.text.trim().isEmpty
                  ? null
                  : () {
                      final text = _message.text.trim();
                      if (text.isNotEmpty) {
                        Navigator.of(context).pop((
                          recipient: recipient.text.trim(),
                          text: text,
                          sim: _sim,
                        ));
                      }
                    },
            ),
          ),
        ],
      ),
    ),
  );
}
