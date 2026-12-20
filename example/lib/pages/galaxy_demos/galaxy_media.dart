import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import 'galaxy_demo_navigation.dart';
import 'galaxy_screen.dart';

export 'galaxy_notes.dart';

typedef _Photo = ({String title, String asset, String date, Color tint});

// Precomputed mean colors of the four bundled photos tint the smart albums.
const _Photo _coast = (
  title: '제주 해안',
  asset: 'jeju',
  date: '12월 7일',
  tint: Color(0xFF5B7B8D),
);
const _Photo _coffee = (
  title: '오후의 커피',
  asset: 'coffee',
  date: '12월 7일',
  tint: Color(0xFF6F5A45),
);
const _Photo _forest = (
  title: '숲길',
  asset: 'forest',
  date: '12월 6일',
  tint: Color(0xFF795A37),
);
const _Photo _flowers = (
  title: '창가의 꽃',
  asset: 'flowers',
  date: '12월 5일',
  tint: Color(0xFF799262),
);
const _photos = [_coffee, _coast, _forest, _flowers];

class _Album {
  const _Album(this.title, this.items, {this.cover, this.stacked = false});
  final String title;
  final List<_Photo> items;
  final _Photo? cover;
  final bool stacked;

  _Photo? get preview => cover ?? items.firstOrNull;
}

const List<_Album> _sampleAlbums = [
  _Album('여행', [_coast, _forest], cover: _forest),
  _Album('일상', [_coffee, _flowers], cover: _flowers),
  _Album('계절', [_flowers]),
  _Album('산책', [_forest]),
];

class GalaxyPhotoDemo extends StatefulWidget {
  const GalaxyPhotoDemo({super.key});

  @override
  State<GalaxyPhotoDemo> createState() => _GalaxyPhotoDemoState();
}

class _GalaxyPhotoDemoState extends State<GalaxyPhotoDemo> {
  // menu_mx_albums selects a 72-unit vector, drawn at 24dp.
  static const _searchIcon = OneUiIconData(
    name: 'tw_ic_ab_search_mtrl',
    viewBoxWidth: 72,
    viewBoxHeight: 72,
    paths: [
      'M14.3629,31.2345C14.3629,21.9285 21.9319,14.3625 31.2379,14.3625C40.5439,14.3625 48.1129,21.9285 48.1129,31.2345C48.1129,40.5405 40.5439,48.1125 31.2379,48.1125C21.9319,48.1125 14.3629,40.5405 14.3629,31.2345M61.4779,58.2975L47.8519,44.6685C50.8249,40.9935 52.6129,36.3195 52.6129,31.2345C52.6129,19.4475 43.0249,9.8625 31.2379,9.8625C19.4509,9.8625 9.8629,19.4475 9.8629,31.2345C9.8629,43.0215 19.4509,52.6125 31.2379,52.6125C36.3199,52.6125 40.9969,50.8215 44.6689,47.8485L58.2979,61.4775C58.7359,61.9185 59.3119,62.1375 59.8879,62.1375C60.4639,62.1375 61.0399,61.9185 61.4779,61.4775C62.3569,60.5985 62.3569,59.1735 61.4779,58.2975',
    ],
  );
  Color get _menuColor => OneUiTheme.of(context).isDark
      ? const Color(0xFFFAFAFA)
      : const Color(0xFF252525);

  final _favorites = ValueNotifier<Set<String>>({'jeju'});
  final _localAlbums = [..._sampleAlbums];
  final _moreKey = GlobalKey();
  final _albumScroll = ScrollController();
  // The guide is shown only while the essential-album filter is enabled.
  late Set<String>? _essentialAlbums = _albums.map((a) => a.title).toSet();
  bool _showAlbumGuide = true;
  int _tab = 1;
  int _columns = 0;

  List<_Album> get _albums => [
    const _Album('최근 항목', _photos, stacked: true),
    _Album(
      '즐겨찾기',
      _photos.where((p) => _favorites.value.contains(p.asset)).toList(),
      stacked: true,
    ),
    ..._localAlbums,
  ];
  static const _tabs = [
    OneUiNavigationDestination(
      label: '사진',
      icon: OneUiIcons.imageOutline,
      selectedIcon: OneUiIcons.image,
    ),
    OneUiNavigationDestination(
      label: '앨범',
      icon: OneUiAppTabIcons.albums,
      selectedIcon: OneUiAppTabIcons.albumsSelected,
    ),
    OneUiNavigationDestination(
      label: '컬렉션',
      icon: OneUiAppTabIcons.collections,
      selectedIcon: OneUiAppTabIcons.collectionsSelected,
    ),
    OneUiNavigationDestination(label: '메뉴', icon: OneUiIcons.menu),
  ];

  @override
  void dispose() {
    _favorites.dispose();
    _albumScroll.dispose();
    super.dispose();
  }

  void _openPhoto(
    BuildContext context,
    _Photo photo, [
    Iterable<_Photo> source = _photos,
  ]) => pushGalaxyScreen<void>(
    context,
    _PhotoDetails(
      photos: source.toList(growable: false),
      initial: photo,
      favorites: _favorites,
    ),
  );

  void _openFavorites() => pushGalaxyScreen<void>(
    context,
    ValueListenableBuilder(
      valueListenable: _favorites,
      builder: (context, favorites, _) => GalaxyScreen(
        title: '즐겨찾기',
        body: _PhotoGrid(
          photos: _photos.where((photo) => favorites.contains(photo.asset)),
          onOpen: (photo) => _openPhoto(
            context,
            photo,
            _photos.where((photo) => favorites.contains(photo.asset)),
          ),
        ),
      ),
    ),
  );

  void _openAlbum(String title, Iterable<_Photo> photos) =>
      pushGalaxyScreen<void>(
        context,
        Builder(
          builder: (context) => GalaxyScreen(
            title: title,
            body: _PhotoGrid(
              photos: photos,
              onOpen: (photo) => _openPhoto(context, photo, photos),
            ),
          ),
        ),
      );

  void _showAlbum(_Album album) {
    if (album.title == '즐겨찾기') {
      _openFavorites();
    } else {
      _openAlbum(album.title, album.items);
    }
  }

  Future<void> _chooseEssential() async {
    final albums = _albums;
    final result = await showOneUiMultiChoiceDialog<String>(
      context: context,
      title: '주요 앨범 선택',
      options: [
        for (final album in albums)
          OneUiSelectionOption(value: album.title, label: album.title),
      ],
      initialValues: _essentialAlbums ?? albums.map((a) => a.title).toSet(),
      cancelLabel: '취소',
      confirmLabel: '완료',
    );
    if (!mounted || result == null) return;
    _displayAlbums(result);
  }

  void _displayAlbums(Set<String>? essential) {
    if (_albumScroll.hasClients) _albumScroll.jumpTo(0);
    setState(() {
      _essentialAlbums = essential;
      _showAlbumGuide = false;
    });
  }

  Future<void> _createAlbum() async {
    final name = await showOneUiTextInputDialog(
      context: context,
      title: '앨범 만들기',
      hintText: '앨범 이름',
      cancelLabel: '취소',
      confirmLabel: '만들기',
      validator: (value) {
        final title = value.trim().toLowerCase();
        if (title.isEmpty) return '앨범 이름을 입력하세요.';
        if (_albums.any((album) => album.title.toLowerCase() == title)) {
          return '같은 이름의 앨범이 있어요.';
        }
        return null;
      },
    );
    if (!mounted || name == null) return;
    final title = name.trim();
    setState(() {
      _localAlbums.insert(0, _Album(title, const []));
      if (_essentialAlbums case final selected?) {
        _essentialAlbums = {...selected, title};
      }
    });
  }

  void _allAlbums() => pushGalaxyScreen<void>(
    context,
    GalaxyScreen(
      title: '모든 앨범',
      body: ValueListenableBuilder(
        valueListenable: _favorites,
        builder: (_, _, _) => GalaxyList(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 24),
          children: [_albumGrid(_albums)],
        ),
      ),
    ),
  );

  void _searchGallery() {
    var query = '';
    pushGalaxyScreen<void>(
      context,
      StatefulBuilder(
        builder: (context, update) {
          final albums = _albums.where(
            (album) => album.title.toLowerCase().contains(query),
          );
          final photos = _photos.where(
            (photo) => photo.title.toLowerCase().contains(query),
          );
          return GalaxyScreen(
            title: '갤러리 검색',
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: OneUiSearchBar(
                    hintText: '검색',
                    textStyle: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                    autofocus: true,
                    showLeadingIcon: true,
                    showVoiceIcon: false,
                    onChanged: (text) =>
                        update(() => query = text.trim().toLowerCase()),
                  ),
                ),
                Expanded(
                  child: GalaxyList(
                    children: [
                      if (albums.isNotEmpty) ...[
                        const OneUiSectionHeader(
                          title: '앨범',
                          titleStyle: TextStyle(fontSize: 19),
                        ),
                        _searchThumbnails([
                          for (final album in albums)
                            (
                              album.title,
                              album.preview,
                              album.items.length,
                              () => _showAlbum(album),
                            ),
                        ]),
                      ],
                      if (photos.isNotEmpty) ...[
                        const OneUiSectionHeader(
                          title: '사진',
                          titleStyle: TextStyle(fontSize: 19),
                        ),
                        _searchThumbnails([
                          for (final photo in photos)
                            (
                              photo.title,
                              photo,
                              null,
                              () => _openPhoto(context, photo, photos),
                            ),
                        ]),
                      ],
                      if (albums.isEmpty && photos.isEmpty)
                        const GalaxyEmpty(
                          style: TextStyle(fontSize: 17),
                          text: '검색 결과가 없어요.',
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
  }

  // Gallery recycler_category_item_image_title_count_layout_v2.xml.
  Widget _searchThumbnails(List<(String, _Photo?, int?, VoidCallback)> items) =>
      LayoutBuilder(
        builder: (context, constraints) {
          final dark = OneUiTheme.of(context).isDark;
          final columns = constraints.maxWidth >= 600 ? 6 : 3;
          final width = constraints.maxWidth / columns;
          return Wrap(
            children: [
              for (final (label, photo, count, open) in items)
                SizedBox(
                  width: width,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(5, 14, 5, 8),
                    child: OneUiTappable(
                      onTap: open,
                      child: Column(
                        children: [
                          AspectRatio(
                            aspectRatio: 1,
                            child: ColoredBox(
                              color: dark
                                  ? const Color(0xFF1F1F1F)
                                  : const Color(0xFFEBEBEB),
                              child: photo == null
                                  ? null
                                  : _PhotoImage(photo: photo),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: dark
                                  ? const Color(0xFFFCFCFC)
                                  : const Color(0xFF252525),
                            ),
                          ),
                          if (count != null) ...[
                            const SizedBox(height: 1),
                            Text(
                              '$count',
                              style: TextStyle(
                                fontSize: 10,
                                color: dark
                                    ? const Color(0xFFA5A5A5)
                                    : const Color(0xFF848487),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      );

  void _selectTab(int index) {
    if (_tab != index) setState(() => _tab = index);
  }

  Future<void> _tools() async {
    // Use the two rows of shortcuts from Gallery, restricted to operations
    // that are meaningful for the bundled sample images.
    final action = await showOneUiPopoutMenu<String>(
      context: context,
      barrierLabel: '메뉴 닫기',
      skipExitFor: (action) => action == 'settings',
      barrierColor: const Color(0x28000000),
      showGridTileCircles: true,
      gridItems: const [
        OneUiMenuItem(
          value: 'photos',
          label: '사진',
          icon: OneUiIcons.imageOutline,
        ),
        OneUiMenuItem(
          value: 'favorites',
          label: '즐겨찾기',
          icon: OneUiIcons.heartOutline,
        ),
        OneUiMenuItem(
          value: 'recent',
          label: '최근 항목',
          icon: OneUiIcons.history,
        ),
        OneUiMenuItem(value: 'search', label: '검색', icon: OneUiIcons.search),
        OneUiMenuItem(value: 'create', label: '앨범 추가', icon: OneUiIcons.add),
        OneUiMenuItem(
          value: 'albums',
          label: '모든 앨범',
          icon: OneUiAppTabIcons.albums,
        ),
        OneUiMenuItem(
          value: 'settings',
          label: '설정',
          icon: OneUiIcons.settingsOutline,
        ),
        OneUiMenuItem(
          value: 'stories',
          label: '컬렉션',
          icon: OneUiAppTabIcons.collections,
        ),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case 'photos':
        _selectTab(0);
      case 'favorites':
        _openFavorites();
      case 'recent':
        _openAlbum('최근 항목', _photos);
      case 'search':
        _searchGallery();
      case 'create':
        _selectTab(1);
        await _createAlbum();
      case 'albums':
        _allAlbums();
      case 'settings':
        final columns = await showOneUiSelectionDialog<int>(
          context: context,
          title: '앨범 한 줄에 표시할 개수',
          options: const [
            OneUiSelectionOption(value: 0, label: '화면에 맞춤'),
            OneUiSelectionOption(value: 2, label: '2개'),
            OneUiSelectionOption(value: 3, label: '3개'),
          ],
          selectedValue: _columns,
          cancelLabel: '취소',
          confirmLabel: '확인',
        );
        if (mounted && columns != null) setState(() => _columns = columns);
      case 'stories':
        _selectTab(2);
    }
  }

  Widget _stories(BuildContext context) {
    final theme = OneUiTheme.of(context);
    Widget story(String title, List<_Photo> photos, _Photo cover, bool large) =>
        OneUiTappable(
          onTap: () => _openAlbum(title, photos),
          semanticsLabel: title,
          borderRadius: BorderRadius.circular(large ? 26 : 16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(large ? 26 : 16),
            child: AspectRatio(
              aspectRatio: large ? 1.4 : .88,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _PhotoImage(photo: cover),
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.center,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00000000), Color(0xC0000000)],
                      ),
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.bottomStart,
                      child: Padding(
                        padding: EdgeInsets.all(large ? 20 : 12),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.bottomStart,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                title,
                                style: theme.textTheme.labelLarge.copyWith(
                                  fontSize: large ? 20 : 13,
                                  fontWeight: large
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: OneUiColors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${cover.date} · 사진 ${photos.length}장',
                                style: theme.textTheme.body.copyWith(
                                  fontSize: large ? 13 : 10,
                                  color: OneUiColors.white,
                                ),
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
          ),
        );
    return GalaxyList(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 88),
      children: [
        const OneUiSectionHeader(
          title: '스토리',
          titleStyle: TextStyle(fontSize: 16),
          padding: EdgeInsets.fromLTRB(0, 10, 0, 10),
        ),
        story('12월 첫째 주', _photos, _coast, true),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: story('가을 산책', const [_forest, _flowers], _forest, false),
            ),
            const SizedBox(width: 10),
            Expanded(child: story('카페에서', const [_coffee], _coffee, false)),
          ],
        ),
        const OneUiSectionHeader(
          title: '이번 주의 추억',
          titleStyle: TextStyle(fontSize: 16),
          padding: EdgeInsets.fromLTRB(0, 24, 0, 10),
        ),
        OneUiListTile(
          title: '최근 항목',
          subtitle: '사진 ${_photos.length}장',
          leading: const OneUiIcon(OneUiIcons.history),
          trailing: const OneUiChevron(),
          onTap: () => _openAlbum('최근 항목', _photos),
        ),
      ],
    );
  }

  Future<void> _more() async {
    final action = await showOneUiDropdownMenuFromKey<String>(
      context: context,
      anchorKey: _moreKey,
      compact: true,
      barrierLabel: '더보기 닫기',
      items: [
        if (_tab == 1) ...[
          const OneUiMenuItem(value: 'choose', label: '주요 앨범 선택'),
          if (_essentialAlbums != null)
            const OneUiMenuItem(value: 'allAlbums', label: '모든 앨범 표시'),
        ],
        const OneUiMenuItem(value: 'photos', label: '모든 사진'),
        const OneUiMenuItem(value: 'favorites', label: '즐겨찾기'),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case 'choose':
        await _chooseEssential();
      case 'allAlbums':
        _displayAlbums(null);
      case 'photos':
        setState(() => _tab = 0);
      case 'favorites':
        _openFavorites();
    }
  }

  @override
  Widget build(BuildContext context) => GalaxyScreen(
    title: '갤러리',
    showBack: false,
    showTitle: false,
    extendBody: true,
    surfaceColor: OneUiTheme.of(context).isDark
        ? null
        : OneUiColors.lightContainerBackground,
    backdrop: _tab != 2
        ? null
        : DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.center,
                colors: OneUiTheme.of(context).isDark
                    ? const [Color(0xFF102529), Color(0xFF010101)]
                    : const [
                        Color(0xFFD4F8FF),
                        OneUiColors.lightContainerBackground,
                      ],
              ),
            ),
          ),
    actions: [
      if (_tab == 1)
        OneUiIconButton(
          icon: OneUiIcons.add,
          tooltip: '앨범 추가',
          color: _menuColor,
          size: 40,
          onPressed: _createAlbum,
        ),
      OneUiIconButton(
        icon: _searchIcon,
        tooltip: '갤러리 검색',
        color: _menuColor,
        size: 40,
        onPressed: _searchGallery,
      ),
      OneUiIconButton(
        key: _moreKey,
        icon: OneUiIcons.moreVert,
        tooltip: '갤러리 메뉴',
        size: 40,
        onPressed: _more,
      ),
    ],
    body: KeyedSubtree(
      key: PageStorageKey(_tab),
      child: switch (_tab) {
        0 => _PhotoGrid(
          bottomPadding: 88,
          photos: _photos,
          onOpen: (photo) => _openPhoto(context, photo),
        ),
        1 => ScrollConfiguration(
          behavior: const OneUiScrollBehavior(useTransformStretch: true),
          child: _albumView(context),
        ),
        _ => _stories(context),
      },
    ),
    bottom: OneUiNavigationBar(
      style: OneUiNavigationBarStyle.appTabs,
      destinations: _tabs,
      selectedIndex: _tab,
      onDestinationSelected: (index) {
        if (index == 3) {
          _tools();
        } else {
          _selectTab(index);
        }
      },
    ),
  );

  Widget _albumView(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final caption = highContrast
        ? theme.colorScheme.onSurface
        : theme.isDark
        ? const Color(0xFFFAFAFA)
        : const Color(0xFF252525);
    final actionStyle = OneUiTheme.withDeviceContrast(
      context,
      theme.textTheme.labelLarge.copyWith(color: caption, height: 21 / 15),
      opacity: .65,
    );
    final essential = _essentialAlbums;
    return ListView(
      controller: _albumScroll,
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 88),
      children: [
        if (_showAlbumGuide) ...[
          OneUiContainer(
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(26)),
            ),
            color: highContrast
                ? theme.colorScheme.containerBackground
                : theme.isDark
                ? const Color(0xFF252528)
                : const Color(0xFFF6F6F8),
            padding: const EdgeInsetsDirectional.fromSTEB(4, 16, 8, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 14, end: 10),
                  child: Text(
                    '앨범 탭을 원하는 대로',
                    style: OneUiTheme.withDeviceContrast(
                      context,
                      theme.textTheme.bodyEmphasised.copyWith(
                        fontSize: 16,
                        height: 22 / 16,
                        color: caption,
                      ),
                      opacity: .4,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 14, end: 10),
                  child: Text(
                    '직접 선택한 주요 앨범만 보거나 모든 앨범을 다 볼 수 있습니다.',
                    style: theme.textTheme.body.copyWith(
                      height: 19 / 14,
                      color: caption,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 4,
                  runSpacing: 8,
                  children: [
                    OneUiButton(
                      label: '나중에',
                      labelStyle: actionStyle,
                      variant: OneUiButtonVariant.text,
                      size: OneUiButtonSize.small,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minHeight: 33,
                      foregroundColor: caption,
                      onPressed: () => setState(() => _showAlbumGuide = false),
                    ),
                    OneUiButton(
                      label: '주요 앨범 선택',
                      labelStyle: actionStyle,
                      variant: OneUiButtonVariant.text,
                      size: OneUiButtonSize.small,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minHeight: 33,
                      foregroundColor: caption,
                      onPressed: _chooseEssential,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        OneUiSectionHeader(
          title: essential == null ? '모든 앨범' : '주요 앨범',
          titleStyle: OneUiTheme.withDeviceContrast(
            context,
            theme.textTheme.labelMedium.copyWith(fontSize: 14, color: caption),
            opacity: .45,
          ),
          padding: const EdgeInsetsDirectional.fromSTEB(4, 6, 0, 6),
          trailing: essential == null
              ? null
              : OneUiButton(
                  label: '모두 보기',
                  labelStyle: const TextStyle(
                    fontSize: 13,
                    height: 55 / 39,
                    fontWeight: FontWeight.w600,
                  ),
                  padding: const EdgeInsetsDirectional.fromSTEB(6, 6, 4, 6),
                  minHeight: 91 / 3,
                  foregroundColor: highContrast
                      ? theme.colorScheme.primary
                      : theme.isDark
                      ? const Color(0xFF658EF7)
                      : const Color(0xFF376FDE),
                  variant: OneUiButtonVariant.text,
                  size: OneUiButtonSize.small,
                  onPressed: _allAlbums,
                ),
        ),
        if (essential != null && essential.isEmpty)
          const GalaxyEmpty(
            style: TextStyle(fontSize: 17),
            text: '선택한 주요 앨범이 없어요.',
            icon: OneUiIcons.folderOutline,
          )
        else
          ValueListenableBuilder(
            valueListenable: _favorites,
            builder: (_, _, _) => _albumGrid(
              _albums.where(
                (a) => essential == null || essential.contains(a.title),
              ),
            ),
          ),
      ],
    );
  }

  Widget _albumGrid(Iterable<_Album> albums) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = _columns != 0
          ? _columns
          : constraints.maxWidth >= 500
          ? 3
          : 2;
      final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final album in albums)
            OneUiAlbumCard(
              style: album.stacked
                  ? OneUiAlbumCardStyle.galleryCollection
                  : OneUiAlbumCardStyle.gallery,
              title: album.title,
              subtitle: '${album.items.length}',
              semanticsLabel: '${album.title}, ${album.items.length}장',
              width: width,
              coverImage: !album.stacked && album.preview != null
                  ? AssetImage('assets/gallery/${album.preview!.asset}.jpg')
                  : null,
              cover: album.stacked
                  ? _StackedAlbumCover(photo: album.preview)
                  : null,
              emptyCover: !album.stacked && album.preview == null
                  ? FittedBox(
                      fit: BoxFit.contain,
                      child: OneUiIcon(
                        _emptyAlbumIcon,
                        size: 60,
                        color: OneUiTheme.of(context).isDark
                            ? const Color(0x33fcfcff)
                            : const Color(0x33010101),
                      ),
                    )
                  : null,
              onTap: () => _showAlbum(album),
            ),
        ],
      );
    },
  );
}

// empty_album_view_layout fills the space above the title with a fitCenter
// ImageView. The drawable keeps the original transparent optical margins.
const _emptyAlbumIcon = OneUiIconData(
  name: 'gallery_ic_album_no_pic',
  viewBoxWidth: 60,
  viewBoxHeight: 60,
  fillEvenOdd: true,
  paths: [
    'M30,34.9638C27.2616,34.9638 25.0409,32.7438 25.0409,30.0061'
        'C25.0409,27.267 27.2616,25.0463 30,25.0463C32.7384,25.0463 34.9591,27.267 34.9591,30.0061'
        'C34.9591,32.7438 32.7384,34.9638 30,34.9638M46.5646,32.3964L37.3285,30.0067'
        'L46.568,27.6319C47.9678,27.3464 49.2882,26.6084 50.2841,25.4355'
        'C52.1458,23.2438 52.3323,20.1882 50.9662,17.8363'
        'C49.6013,15.4817 46.8575,14.1256 44.0288,14.6555'
        'C42.5179,14.939 41.221,15.7187 40.2797,16.7913L33.7154,23.5488L36.2647,14.4797'
        'C36.7198,13.127 36.7441,11.6134 36.2303,10.1644'
        'C35.2675,7.4529 32.7196,5.7601 29.998,5.7601'
        'C27.2764,5.7608 24.7278,7.4535 23.7663,10.1657'
        'C23.2526,11.6147 23.2775,13.1284 23.7326,14.4811L26.2751,23.5205L19.7432,16.7731'
        'C18.8045,15.6991 17.5091,14.9181 15.9968,14.6319'
        'C13.1701,14.0973 10.4249,15.448 9.0547,17.7999'
        'C7.6852,20.1505 7.8649,23.2061 9.7247,25.4005'
        'C10.7185,26.5748 12.0382,27.3168 13.4354,27.6036L22.6708,29.9939L13.432,32.3688'
        'C12.0329,32.6536 10.7125,33.3929 9.7159,34.5652'
        'C7.8542,36.7562 7.6677,39.8118 9.0338,42.1651'
        'C10.3994,44.5183 13.1425,45.8751 15.9718,45.3445'
        'C17.4821,45.0617 18.779,44.2813 19.7203,43.2094L26.2846,36.4525L23.736,45.5209'
        'C23.2808,46.8737 23.2566,48.3873 23.7703,49.8363'
        'C24.7325,52.5478 27.2804,54.2406 30.002,54.2399'
        'C32.7236,54.2399 35.2722,52.5471 36.2344,49.835'
        'C36.7474,48.386 36.7232,46.873 36.2674,45.5196L33.7242,36.4788L40.2568,43.2269'
        'C41.1955,44.3009 42.4916,45.0826 44.0032,45.3688'
        'C46.8299,45.9034 49.5757,44.5534 50.9453,42.2007'
        'C52.3148,39.8495 52.1357,36.7946 50.276,34.5995'
        'C49.2822,33.4266 47.9624,32.6846 46.5646,32.3964',
  ],
);

class _StackedAlbumCover extends StatelessWidget {
  const _StackedAlbumCover({required this.photo});
  final _Photo? photo;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final scheme = theme.colorScheme;
    final background = theme.isDark
        ? scheme.background
        : scheme.containerBackground;
    final surface = Color.lerp(
      background,
      photo?.tint ?? scheme.component,
      .15,
    )!;
    final rear = Color.lerp(
      surface,
      scheme.onSurface,
      theme.isDark ? .17 : .2,
    )!;
    final middle = Color.lerp(
      surface,
      scheme.onSurface,
      theme.isDark ? .31 : .12,
    )!;
    final front = switch (photo) {
      final item? => _PhotoImage(photo: item),
      null => ColoredBox(
        color: surface,
        child: const Center(child: OneUiIcon(OneUiIcons.heartOutline)),
      ),
    };
    return ColoredBox(
      color: surface,
      child: Align(
        alignment: const Alignment(0, -.58),
        child: FractionallySizedBox(
          widthFactor: .62,
          child: AspectRatio(
            aspectRatio: 1,
            child: Stack(
              children: [
                _layer(Alignment.topRight, ColoredBox(color: rear)),
                _layer(Alignment.center, ColoredBox(color: middle)),
                _layer(Alignment.bottomLeft, front),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _layer(Alignment alignment, Widget child) => Align(
    alignment: alignment,
    child: FractionallySizedBox(
      widthFactor: .8,
      heightFactor: .8,
      child: Container(
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.all(Radius.circular(8)),
          boxShadow: [
            BoxShadow(
              color: Color(0x21000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    ),
  );
}

class _PhotoGrid extends StatelessWidget {
  const _PhotoGrid({
    required this.photos,
    required this.onOpen,
    this.bottomPadding = 24,
  });

  final Iterable<_Photo> photos;
  final ValueChanged<_Photo> onOpen;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      SliverPadding(
        padding: EdgeInsets.only(bottom: bottomPadding),
        sliver: SliverMainAxisGroup(
          slivers: [
            if (photos.isEmpty)
              const SliverToBoxAdapter(
                child: GalaxyEmpty(
                  style: TextStyle(fontSize: 17),
                  text: '표시할 사진이 없어요.',
                  icon: OneUiIcons.imageOutline,
                ),
              )
            else
              for (final date in photos.map((photo) => photo.date).toSet()) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
                    child: Text(
                      date,
                      style: OneUiTheme.of(context).textTheme.body
                          .copyWith(fontWeight: FontWeight.w700),
                      semanticsLabel: date,
                    ),
                  ),
                ),
                SliverGrid.count(
                  crossAxisCount: MediaQuery.sizeOf(context).width < 600
                      ? 4
                      : 6,
                  mainAxisSpacing: 1,
                  crossAxisSpacing: 1,
                  children: [
                    for (final photo in photos.where(
                      (photo) => photo.date == date,
                    ))
                      OneUiTappable(
                        semanticsLabel: photo.title,
                        onTap: () => onOpen(photo),
                        child: _PhotoImage(photo: photo),
                      ),
                  ],
                ),
              ],
          ],
        ),
      ),
    ],
  );
}

class _PhotoImage extends StatelessWidget {
  const _PhotoImage({required this.photo, this.fit = BoxFit.cover});

  final _Photo photo;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/gallery/${photo.asset}.jpg',
    fit: fit,
    semanticLabel: photo.title,
    excludeFromSemantics: fit == BoxFit.cover,
  );
}

class _PhotoDetails extends StatefulWidget {
  const _PhotoDetails({
    required this.photos,
    required this.initial,
    required this.favorites,
  });

  // Snapshot the album order so removing a favorite does not change the
  // picture under the user's fingers before the viewer is dismissed.
  final List<_Photo> photos;
  final _Photo initial;
  final ValueNotifier<Set<String>> favorites;

  @override
  State<_PhotoDetails> createState() => _PhotoDetailsState();
}

/// The viewer fills the screen, while the square photos are centered inside
/// it. Keep letterboxed axes centered even during the viewer's inertial pan.
class _PhotoTransform extends TransformationController {
  Size viewport = Size.zero;

  Matrix4 _fit(Matrix4 matrix, Size from) {
    final scale = matrix.getMaxScaleOnAxis();
    if (scale <= 1 || viewport.isEmpty || from.isEmpty) return matrix;
    final translation = matrix.getTranslation();
    final ratio = viewport.shortestSide / from.shortestSide;
    final side = viewport.shortestSide * scale;
    double position(double extent, double previous, double offset) {
      final center = extent * (1 - scale) / 2;
      final shift = (offset - previous * (1 - scale) / 2) * ratio;
      final limit = side > extent ? (side - extent) / 2 : 0.0;
      return center + shift.clamp(-limit, limit);
    }

    final x = position(viewport.width, from.width, translation.x);
    final y = position(viewport.height, from.height, translation.y);
    if (x == translation.x && y == translation.y) return matrix;
    return matrix.clone()..setTranslationRaw(x, y, 0);
  }

  @override
  set value(Matrix4 matrix) => super.value = _fit(matrix, viewport);

  void resize(Size next, Matrix4Tween? animation) {
    if (next.isEmpty || next == viewport) return;
    final previous = viewport;
    viewport = next;
    if (animation != null) {
      animation.begin = _fit(animation.begin!, previous);
      animation.end = _fit(animation.end!, previous);
    }
    super.value = _fit(value, previous);
  }
}

class _PhotoDetailsState extends State<_PhotoDetails>
    with SingleTickerProviderStateMixin {
  late int _index = widget.photos.indexOf(widget.initial);
  _Photo get _photo => widget.photos[_index];
  final _transform = _PhotoTransform();
  late final AnimationController _zoom =
      AnimationController(vsync: this, duration: OneUiMotion.normal)
        ..addListener(() {
          _transform.value = _zoomPath.transform(
            OneUiMotion.standard.transform(_zoom.value),
          );
        });
  late Matrix4Tween _zoomPath;
  Offset? _tapPosition;
  bool _zoomed = false;
  bool _hidden = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (OneUiMotion.reduceMotionOf(context) && _zoom.isAnimating) {
      _zoom.value = 1;
    }
  }

  @override
  void dispose() {
    _zoom.dispose();
    _transform.dispose();
    super.dispose();
  }

  void _select(int index) {
    if (_index == index) return;
    _zoom.stop();
    setState(() {
      _index = index;
      _transform.value = Matrix4.identity();
      _zoomed = false;
    });
  }

  void _toggleZoom([Offset? point]) {
    final bounds = _transform.viewport;
    if (bounds.isEmpty) return;
    final center = point ?? bounds.center(Offset.zero);
    final target = _zoomed
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(-center.dx, -center.dy, 0, 1)
            ..scaleByDouble(2, 2, 1, 1));
    _zoom.stop();
    setState(() => _zoomed = !_zoomed);
    if (OneUiMotion.reduceMotionOf(context)) {
      _transform.value = target;
    } else {
      _zoomPath = Matrix4Tween(begin: _transform.value, end: target);
      _zoom.forward(from: 0);
    }
  }

  void _interruptZoom(PointerDownEvent event) {
    if (!_zoom.isAnimating) return;
    _zoom.stop();
    final enlarged = _transform.value.getMaxScaleOnAxis() > 1.001;
    if (enlarged != _zoomed) setState(() => _zoomed = enlarged);
  }

  void _toggleFavorite() {
    final next = {...widget.favorites.value};
    if (!next.add(_photo.asset)) next.remove(_photo.asset);
    widget.favorites.value = next;
  }

  void _info() => showOneUiBottomSheet<void>(
    context: context,
    barrierLabel: '사진 정보 닫기',
    style: OneUiBottomSheetStyle.modern,
    builder: (context) => OneUiBottomSheet(
      title: '사진 정보',
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: OneUiListTile(
            standalone: false,
            title: _photo.title,
            titleStyle: const TextStyle(fontSize: 12),
            subtitleStyle: const TextStyle(fontSize: 12),
            subtitleWidget: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: _photo.date,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(text: ' · ${_photo.asset}.jpg'),
                ],
              ),
            ),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox.square(
                dimension: 60,
                child: _PhotoImage(photo: _photo),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _filmstrip(BuildContext context) {
    final colors = OneUiTheme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, photo) in widget.photos.indexed)
          OneUiTappable(
            semanticsLabel: '${photo.title} 보기',
            semanticsSelected: i == _index,
            onTap: () => _select(i),
            borderRadius: BorderRadius.circular(6),
            child: AnimatedContainer(
              duration: OneUiMotion.resolveDuration(context, OneUiMotion.fast),
              curve: OneUiMotion.standard,
              width: i == _index ? 48 : 38,
              height: 44,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  width: 1.5,
                  color: i == _index
                      ? colors.onSurface
                      : const Color(0x00000000),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: _PhotoImage(photo: photo),
              ),
            ),
          ),
      ],
    );
  }

  Widget _glass(Widget child) => OneUiBlurSurface(
    shape: const StadiumBorder(),
    sigma: 14,
    color: OneUiTheme.of(context).isDark
        ? const Color(0xC5353538)
        : const Color(0xE6FFFFFF),
    shadows: const [
      BoxShadow(color: Color(0x20000000), blurRadius: 8, offset: Offset(0, 2)),
    ],
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final duration = OneUiMotion.resolveDuration(context, OneUiMotion.fast);
    Widget chrome(Widget child) => IgnorePointer(
      ignoring: _hidden,
      child: AnimatedOpacity(
        duration: duration,
        opacity: _hidden ? 0 : 1,
        child: child,
      ),
    );
    final back = _glass(
      OneUiIconButton(
        key: const ValueKey('galaxy-demo-back'),
        icon: OneUiIcons.back,
        tooltip: '뒤로',
        onPressed: () => Navigator.maybePop(context),
      ),
    );
    return GalaxyScreen(
      title: _photo.title,
      showAppBar: false,
      surfaceColor: theme.isDark
          ? OneUiColors.black
          : OneUiColors.lightContainerBackground,
      body: Stack(
        fit: StackFit.expand,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              _transform.resize(
                constraints.biggest,
                _zoom.isAnimating ? _zoomPath : null,
              );
              return Listener(
                onPointerDown: _interruptZoom,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _hidden = !_hidden),
                  onDoubleTapDown: (details) =>
                      _tapPosition = details.localPosition,
                  onDoubleTap: () => _toggleZoom(_tapPosition),
                  child: OneUiTabView(
                    selectedIndex: _index,
                    onSelected: _select,
                    physics: _zoomed
                        ? const NeverScrollableScrollPhysics()
                        : null,
                    children: [
                      for (final (index, photo) in widget.photos.indexed)
                        InteractiveViewer(
                          key: ValueKey(photo.asset),
                          transformationController: index == _index
                              ? _transform
                              : null,
                          onInteractionUpdate: (_) {
                            final zoomed =
                                _transform.value.getMaxScaleOnAxis() > 1.001;
                            if (_zoomed != zoomed) {
                              setState(() => _zoomed = zoomed);
                            }
                          },
                          panEnabled: _zoomed,
                          child: Center(
                            child: _PhotoImage(
                              photo: photo,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          PositionedDirectional(
            top: 8,
            start: 12,
            end: 12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (showsGalleryReturn) back else chrome(back),
                Flexible(
                  child: chrome(
                    _glass(
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Text(
                          _photo.title,
                          style: theme.textTheme.labelMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: 12,
            child: chrome(
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.photos.length > 1 &&
                      MediaQuery.sizeOf(context).height > 460) ...[
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _filmstrip(context),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _glass(
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ValueListenableBuilder(
                            valueListenable: widget.favorites,
                            builder: (context, favorites, _) {
                              final saved = favorites.contains(_photo.asset);
                              return OneUiIconButton(
                                icon: saved
                                    ? OneUiIcons.heart
                                    : OneUiIcons.heartOutline,
                                tooltip: saved ? '즐겨찾기 해제' : '즐겨찾기 추가',
                                color: saved ? theme.colorScheme.error : null,
                                onPressed: _toggleFavorite,
                              );
                            },
                          ),
                          OneUiIconButton(
                            icon: _zoomed
                                ? OneUiIcons.zoomOut
                                : OneUiIcons.zoomIn,
                            tooltip: _zoomed ? '원래 크기' : '확대',
                            onPressed: _toggleZoom,
                          ),
                          OneUiIconButton(
                            icon: OneUiIcons.infoOutline,
                            tooltip: '사진 정보',
                            onPressed: _info,
                          ),
                          OneUiIconButton(
                            icon: OneUiIcons.copyOutline,
                            tooltip: '제목 복사',
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(text: _photo.title),
                              );
                              if (context.mounted) {
                                showOneUiToast(
                                  context: context,
                                  message: '사진 제목을 복사했습니다.',
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

typedef _FileEntry = ({String name, int category, String size, int day});

extension _FileMetadata on _FileEntry {
  String get date => '12월 $day일';
  DateTime get modifiedDay => DateTime.utc(2026, 12, day);

  // Downloads is a location. The downloaded .txt sample is also a document.
  int get type => category == 4 ? 1 : category;
}

// HomeCategoryAdapter binds UiItemType.getIconResId() before tinting the
// 44dp oval separately. Each source uses a non-mirrored 24×24 viewport.
class _HomeCategoryGlyph extends CustomPainter {
  const _HomeCategoryGlyph(this.index);
  final int index;
  static const _image = OneUiIconData(
    name: "category_image",
    paths: [
      'M20.571,7.543C20.571,6.103 20.571,5.383 20.291,4.833C20.045,4.349 19.651,3.956 19.167,3.709C18.617,3.429 17.897,3.429 16.457,3.429H7.543C6.103,3.429 5.383,3.429 4.832,3.709C4.349,3.956 3.955,4.349 3.709,4.833C3.428,5.383 3.428,6.103 3.428,7.543V16.457C3.428,17.897 3.428,18.618 3.709,19.167C3.955,19.651 4.349,20.045 4.832,20.291C5.383,20.572 6.103,20.572 7.543,20.572H16.457C17.897,20.572 18.617,20.572 19.167,20.291C19.651,20.045 20.045,19.651 20.291,19.167C20.571,18.618 20.571,17.897 20.571,16.457V7.543Z',
      'M11.093,21.25L11.098,15.517L8.706,12.978C8.245,12.489 7.468,12.489 7.008,12.978L3.331,16.881L3.338,21.25L11.093,21.25Z',
      'M21.047,22.75L21.151,15.623L16.4,10.579C15.939,10.09 15.162,10.09 14.701,10.579L3.235,22.75H21.047Z',
    ],
    fillEvenOdd: false,
  );
  static const _documents = OneUiIconData(
    name: "category_documents",
    paths: [
      'M20.572,9.363H14.637V3.429L20.572,9.363Z',
      'M18.623,20.572C19.699,20.572 20.571,19.7 20.571,18.624V9.364H16.585C15.509,9.364 14.637,8.492 14.637,7.416V3.43H5.377C4.301,3.43 3.429,4.303 3.429,5.379V18.624C3.429,19.7 4.301,20.572 5.377,20.572H18.623ZM6.546,9.079V7.131H12V9.079H6.546ZM6.546,12.975V11.027H17.454V12.975H6.546ZM6.546,16.871V14.923H17.454V16.871H6.546Z',
    ],
    fillEvenOdd: true,
  );
  static const _video = OneUiIconData(
    name: "category_video",
    paths: [
      'M18.428,3.429C19.612,3.429 20.571,4.388 20.571,5.572V18.429C20.571,19.612 19.612,20.572 18.428,20.572H5.571C4.388,20.572 3.428,19.612 3.428,18.429V5.572C3.428,4.388 4.388,3.429 5.571,3.429H18.428Z',
      'M15.364,11.42C15.791,11.689 15.791,12.311 15.364,12.58L10.265,15.792C9.809,16.079 9.214,15.751 9.214,15.211V8.788C9.214,8.249 9.809,7.92 10.265,8.208L15.364,11.42Z',
      'M11.572,12L9.484,15.756C9.324,15.634 9.215,15.443 9.214,15.212V8.788C9.214,8.557 9.323,8.365 9.484,8.243L11.572,12Z',
      'M15.685,12C15.685,12.223 15.578,12.446 15.365,12.58L10.266,15.792C10.005,15.956 9.699,15.918 9.485,15.756L11.571,12H15.685Z',
    ],
    fillEvenOdd: false,
  );
  static const _audio = OneUiIconData(
    name: "category_audio",
    paths: [
      'M19.423,10.973V9.532C19.423,7.093 17.644,3.56 13.827,3.56H13.036C12.746,3.56 12.509,3.796 12.509,4.087V15.64',
      'M13.438,15.842C13.438,18.369 11.388,20.417 8.863,20.417C6.334,20.417 4.288,18.369 4.288,15.842C4.288,13.314 6.334,11.267 8.863,11.267C11.388,11.267 13.438,13.314 13.438,15.842Z',
    ],
    fillEvenOdd: true,
  );
  static const _downloads = OneUiIconData(
    name: "category_downloads",
    paths: [
      'M17.726,10.543L11.998,16.27L6.271,10.543',
      'M6.25,19.5H17.75',
      'M12,4.815V15.815',
    ],
    fillEvenOdd: false,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    void fill(Path path, int argb) {
      canvas.drawPath(
        path,
        paint
          ..style = PaintingStyle.fill
          ..color = Color(argb),
      );
    }

    void stroke(Path path, int argb, double width) {
      canvas.drawPath(
        path,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = Color(argb),
      );
    }

    switch (index) {
      case 0:
        final frame = _image.parsedPaths.first;
        fill(frame, 0x99EC5780);
        canvas.save();
        canvas.clipPath(frame);
        for (final mountain in _image.parsedPaths.skip(1)) {
          fill(mountain, 0xFFEC5780);
        }
        canvas.restore();
        // Two 90-degree-rotated SVG elliptical arcs form the sun.
        canvas.drawOval(
          const Rect.fromLTRB(6.184, 6.311, 8.905, 9.169),
          paint..color = const Color(0xCCFFFFFF),
        );
      case 1:
        fill(_documents.parsedPaths.first, 0xFFD49C47);
        fill(_documents.parsedPaths.last, 0xFFE8BE7F);
      case 2:
        const colors = [0xFF893DD3, 0xFFF4E8FF, 0xFFDFBDFF, 0xFFE7CFFF];
        for (final (i, path) in _video.parsedPaths.indexed) {
          fill(path, colors[i]);
        }
      case 3:
        stroke(_audio.parsedPaths.first, 0xFF6A72E6, 1.85714);
        fill(_audio.parsedPaths.last, 0xFFA6AAF0);
      case 4:
        for (final path in _downloads.parsedPaths) {
          stroke(path, 0xFF5AD0B9, 1.5);
        }
    }
  }

  @override
  bool shouldRepaint(_HomeCategoryGlyph oldDelegate) =>
      oldDelegate.index != index;
}

class GalaxyFilesDemo extends StatefulWidget {
  const GalaxyFilesDemo({super.key});

  @override
  State<GalaxyFilesDemo> createState() => _GalaxyFilesDemoState();
}

class _GalaxyFilesDemoState extends State<GalaxyFilesDemo> {
  static const _internalStorage = OneUiIconData(
    name: 'home_internal_storage_myfiles',
    strokePathIndices: [0],
    paths: [
      'M15.6,3.7H8.4C7.295,3.7 6.4,4.595 6.4,5.7V18.3C6.4,19.405 7.295,20.3 8.4,20.3H15.6C16.705,20.3 17.6,19.405 17.6,18.3V5.7C17.6,4.595 16.705,3.7 15.6,3.7Z',
      'M12,7.3C12.552,7.3 13,6.852 13,6.3C13,5.748 12.552,5.3 12,5.3C11.448,5.3 11,5.748 11,6.3C11,6.852 11.448,7.3 12,7.3Z',
    ],
  );

  final _history = <String>[];
  final _rememberSearches = ValueNotifier(true);
  static const _accent = Color(0xFF916019);
  static const _fileTitle = TextStyle(fontSize: 17, height: 70 / 51);
  static const _fileSummary = TextStyle(fontSize: 13);
  static const _categories = [
    ('이미지', OneUiIcons.imageOutline, Color(0xFFEC5881)),
    ('문서', OneUiIcons.document, Color(0xFFE2AE5F)),
    ('동영상', OneUiIcons.video, Color(0xFF893DD3)),
    ('오디오', OneUiIcons.music, Color(0xFF6A72E6)),
    ('다운로드', OneUiIcons.download, Color(0xFF5AD0B9)),
    ('압축 파일', OneUiIcons.folderOutline, Color(0xFF44AD37)),
  ];
  static const List<_FileEntry> _files = [
    (name: '제주 해안.jpg', category: 0, size: '2.4 MB', day: 7),
    (name: '회의록.pdf', category: 1, size: '480 KB', day: 7),
    (name: '산책 기록.mp4', category: 2, size: '17.2 MB', day: 6),
    (name: '녹음 연습.m4a', category: 3, size: '1.2 MB', day: 6),
    (name: '여행 일정.txt', category: 4, size: '3 KB', day: 5),
    (name: '프로젝트 예시.zip', category: 5, size: '9.1 MB', day: 4),
  ];
  final _recent = ValueNotifier<List<_FileEntry>>(_files);

  void _showSearch() => Navigator.of(context).push<void>(
    OneUiPageRoute<void>.search(
      builder: (_) => GalaxyDemoNavigation(
        child: _FileSearch(
          files: _files,
          history: _history,
          rememberSearches: _rememberSearches,
          buildResults: _fileList,
          onOpen: _openFile,
        ),
      ),
    ),
  );

  void _showRecent() => pushGalaxyScreen<void>(
    context,
    GalaxyScreen(
      title: '최근 파일',
      body: ValueListenableBuilder(
        valueListenable: _recent,
        builder: (_, files, _) =>
            GalaxyList(children: [_fileList(files, _openFile)]),
      ),
    ),
  );

  void _openFiles(String title, List<_FileEntry> files) =>
      pushGalaxyScreen<void>(
        context,
        GalaxyScreen(
          title: title,
          body: GalaxyList(children: [_fileList(files, _openFile)]),
        ),
      );

  void _openFile(_FileEntry file) {
    if (_recent.value.first != file) {
      _recent.value = [file, ..._recent.value.where((other) => other != file)];
    }
    pushGalaxyScreen<void>(
      context,
      GalaxyScreen(
        title: file.name,
        body: GalaxyList(
          children: [
            GalaxyIntro(
              title: file.name,
              subtitle: '샘플 파일 · ${_categories[file.category].$1}',
              icon: _categories[file.category].$2,
              accent: _accent,
            ),
            const OneUiSectionHeader(title: '파일 정보'),
            OneUiCardGroup(
              children: [
                OneUiListTile(
                  title: '크기',
                  titleStyle: _fileSummary,
                  subtitleStyle: _fileTitle,
                  subtitle: file.size,
                ),
                OneUiListTile(
                  title: '수정 날짜',
                  titleStyle: _fileSummary,
                  subtitleStyle: _fileTitle,
                  subtitle: file.date,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _fileList(List<_FileEntry> files, ValueChanged<_FileEntry> onOpen) =>
      files.isEmpty
      ? const GalaxyEmpty(style: TextStyle(fontSize: 17), text: '일치하는 파일이 없어요.')
      : OneUiCardGroup(
          children: [
            for (final file in files)
              OneUiListTile(
                title: file.name,
                titleStyle: _fileTitle,
                subtitleStyle: _fileSummary,
                subtitle: '${file.size} · ${file.date}',
                leading: GalaxyGlyph(
                  icon: _categories[file.type].$2,
                  accent: _categories[file.type].$3,
                ),
                trailing: const OneUiChevron(),
                onTap: () => onOpen(file),
              ),
          ],
        );

  // The storage icon starts 2 dp inside the 18 dp row inset.
  static const _storagePadding = EdgeInsetsDirectional.fromSTEB(20, 14, 18, 14);

  Widget _categoryPanel() {
    final dark = OneUiTheme.of(context).isDark;
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final labelStyle = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: dark ? const Color(0xFFFCFCFF) : const Color(0xFF4D4D52),
    );
    Widget category(int index) {
      final (label, glyph, color) = _categories[index];
      final icon = DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: dark ? .2 : .1),
          shape: BoxShape.circle,
        ),
        child: SizedBox.square(
          dimension: 44,
          child: Center(
            // centerInside does not enlarge the intrinsic 24dp drawable to
            // the entire 26dp content slot. The ZIP shortcut is demo-only.
            child: index == 5
                ? OneUiIcon(glyph, size: 26, color: color)
                : CustomPaint(
                    size: const Size.square(24),
                    painter: _HomeCategoryGlyph(index),
                  ),
          ),
        ),
      );
      void open() => _openFiles(
        label,
        _files
            .where(
              (file) => index == 4 ? file.category == 4 : file.type == index,
            )
            .toList(),
      );
      return Expanded(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: landscape ? 8 : 6,
            vertical: landscape ? 0 : 9,
          ),
          child: landscape
              ? OneUiTappable(
                  borderRadius: BorderRadius.circular(12),
                  onTap: open,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 96),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          icon,
                          const SizedBox(height: 8),
                          Text(
                            label,
                            style: labelStyle,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : OneUiListTile(
                  title: label,
                  titleStyle: labelStyle,
                  standalone: false,
                  minHeight: 44,
                  borderRadius: BorderRadius.circular(12),
                  padding: EdgeInsets.zero,
                  leadingGap: 14,
                  leading: icon,
                  onTap: open,
                ),
        ),
      );
    }

    return OneUiCard(
      padding: landscape
          ? const EdgeInsets.symmetric(horizontal: 6)
          : const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Column(
        children: [
          if (landscape)
            for (final row in const [
              [4, 1, 0],
              [3, 2, 5],
            ])
              Row(children: [for (final index in row) category(index)])
          else
            for (final (left, right) in const [(4, 1), (0, 3), (2, 5)])
              Row(children: [category(left), category(right)]),
        ],
      ),
    );
  }

  Widget _recentFiles(BuildContext context) {
    final theme = OneUiTheme.of(context);
    return OneUiCard(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OneUiTappable(
            semanticsLabel: '최근 파일 모두 보기',
            onTap: _showRecent,
            child: ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 36),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '최근 파일',
                          style: OneUiTheme.withDeviceContrast(
                            context,
                            theme.textTheme.bodyEmphasised,
                            opacity: .4,
                          ),
                        ),
                      ),
                      const OneUiChevron(),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ValueListenableBuilder(
            valueListenable: _recent,
            builder: (_, files, _) => SizedBox(
              height: 72,
              child: Row(
                children: [
                  for (final (index, file) in files.take(4).indexed) ...[
                    if (index > 0) const SizedBox(width: 8),
                    Expanded(
                      child: OneUiTappable(
                        borderRadius: BorderRadius.circular(11),
                        semanticsLabel: file.name,
                        onTap: () => _openFile(file),
                        child: OneUiClipSquircle(
                          borderRadius: BorderRadius.circular(11),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (file.category == 0)
                                const _PhotoImage(photo: _coast)
                              else if (file.category == 2)
                                const _PhotoImage(photo: _forest)
                              else
                                ColoredBox(
                                  color: _categories[file.category].$3
                                      .withValues(alpha: .16),
                                  child: Align(
                                    alignment: const Alignment(0, -.25),
                                    child: OneUiIcon(
                                      _categories[file.category].$2,
                                      size: 25,
                                      color: _categories[file.category].$3,
                                    ),
                                  ),
                                ),
                              Align(
                                alignment: Alignment.bottomCenter,
                                child: DecoratedBox(
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0x00000000),
                                        Color(0xB8000000),
                                      ],
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      4,
                                      12,
                                      4,
                                      2,
                                    ),
                                    child: SizedBox(
                                      width: double.infinity,
                                      child: ExcludeSemantics(
                                        child: Text(
                                          file.name,
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.labelSmall
                                              .copyWith(
                                                fontWeight: FontWeight.w600,
                                                color: OneUiColors.white,
                                              ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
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
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _recent.dispose();
    _rememberSearches.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GalaxyScreen(
    title: '내 파일',
    showBack: false,
    surfaceColor: OneUiTheme.of(context).isDark
        ? null
        : const Color(0xFFF3F3F5),
    bottom: Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 31 / 3),
      child: OneUiCollapsedSearch(
        compact: true,
        expanded: false,
        hintText: '검색',
        voiceLabel: '음성 검색',
        onExpandedChanged: (expanded) {
          if (expanded) _showSearch();
        },
      ),
    ),
    body: GalaxyList(
      padding: const EdgeInsets.fromLTRB(10, 2, 10, 24),
      children: [
        _categoryPanel(),
        const SizedBox(height: 20),
        _recentFiles(context),
        OneUiSectionHeader(
          title: '저장공간',
          titleStyle: TextStyle(
            height: 55 / 39,
            color: OneUiTheme.of(context).isDark
                ? const Color(0xFFA3A3A7)
                : null,
          ),
          padding:
              EdgeInsets.symmetric(
                horizontal: MediaQuery.sizeOf(context).width >= 251 ? 18 : 12,
              ) +
              const EdgeInsets.only(top: 16, bottom: 8),
        ),
        OneUiCardGroup(
          dividerIndent: 62,
          dividerEndIndent: 16,
          children: [
            OneUiListTile(
              title: '내장 저장공간',
              // home_list_item_with_graph pads only the text column. A tall
              // usage label must not add 14dp above and below the graph.
              minHeight: 56,
              padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 18, 0),
              titleWidget: const Padding(
                padding: EdgeInsets.only(top: 14),
                child: Text('내장 저장공간'),
              ),
              subtitleWidget: const Padding(
                padding: EdgeInsets.only(bottom: 14),
                child: Text('38% 사용 중'),
              ),
              leadingGap: 18,
              subtitleGap: 0,
              titleStyle: _fileTitle,
              subtitleStyle: _fileSummary,
              subtitle: '38% 사용 중',
              leading: OneUiIcon(
                _internalStorage,
                color: OneUiTheme.of(context).isDark
                    ? const Color(0xFFEAEAEB)
                    : const Color(0xFF252528),
              ),
              trailingGap: 6,
              // Keep the demo's larger label bounded at high text scales.
              trailing: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 111),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '48 GB / 128 GB',
                      style: OneUiTheme.of(context).textTheme.labelSmall
                          .copyWith(fontSize: 13),
                    ),
                    const SizedBox(height: 3),
                    const _StorageUsageGraph(),
                  ],
                ),
              ),
              onTap: () => _openFiles('내장 저장공간', _files),
            ),
            OneUiListTile(
              title: '다운로드 저장공간',
              padding: _storagePadding,
              leadingGap: 18,
              subtitleGap: 0,
              titleStyle: _fileTitle,
              subtitleStyle: _fileSummary,
              subtitle: '최근 받은 샘플 파일 1개',
              leading: const OneUiIcon(OneUiIcons.download),
              onTap: () => _openFiles(
                '다운로드 저장공간',
                _files.where((file) => file.category == 4).toList(),
              ),
            ),
            OneUiListTile(
              title: '저장공간 분류',
              padding: _storagePadding,
              leadingGap: 18,
              subtitleGap: 0,
              titleStyle: _fileTitle,
              subtitleStyle: _fileSummary,
              subtitle: '샘플 파일 6개',
              leading: const OneUiIcon(OneUiIcons.folderOutline),
              onTap: () => _openFiles('저장공간 분류', _files),
            ),
          ],
        ),
      ],
    ),
  );
}

// home_list_item_with_graph uses a capsule outline over a rectangular
// rateView. The default theme preserves both alpha stages of UsageGraph.
class _StorageUsageGraph extends StatelessWidget {
  const _StorageUsageGraph();

  @override
  Widget build(BuildContext context) {
    final dark = OneUiTheme.of(context).isDark;
    const radius = BorderRadius.all(Radius.circular(5));
    return Container(
      key: const ValueKey('my-files-usage-graph'),
      width: 82,
      height: 10,
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          width: .4,
          color: dark ? const Color(0xFF636368) : const Color(0xFFCCCCCE),
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: ColoredBox(
          color: dark ? const Color(0xFF252528) : const Color(0xFFF3F3F5),
          child: const FractionallySizedBox(
            widthFactor: 48 / 128,
            alignment: AlignmentDirectional.centerStart,
            child: Opacity(
              opacity: .7,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.centerStart,
                    end: AlignmentDirectional.centerEnd,
                    colors: [Color(0xB3387AFF), Color(0xFF5AD0B9)],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FileSearch extends StatefulWidget {
  const _FileSearch({
    required this.files,
    required this.history,
    required this.rememberSearches,
    required this.buildResults,
    required this.onOpen,
  });
  final List<_FileEntry> files;
  final List<String> history;
  final ValueNotifier<bool> rememberSearches;
  final Widget Function(List<_FileEntry>, ValueChanged<_FileEntry>)
  buildResults;
  final ValueChanged<_FileEntry> onOpen;

  @override
  State<_FileSearch> createState() => _FileSearchState();
}

class _FileSearchState extends State<_FileSearch> {
  static const _chipLabel = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
  );
  final _menu = GlobalKey();
  final _text = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final _types = <String>{};
  int? _days;
  String _query = '';
  bool _showFilters = false;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _remember(String value) {
    final query = value.trim();
    if (query.isEmpty || !widget.rememberSearches.value) return;
    widget.history.removeWhere(
      (item) => item.toLowerCase() == query.toLowerCase(),
    );
    widget.history.insert(0, query);
  }

  Future<void> _openMenu() async {
    final settings = await showOneUiDropdownMenuFromKey<bool>(
      context: context,
      anchorKey: _menu,
      compact: true,
      barrierLabel: '더보기 닫기',
      items: const [OneUiMenuItem(value: true, label: '검색 설정')],
    );
    if (!mounted || settings != true) return;
    final save = await showOneUiSelectionDialog<bool>(
      context: context,
      title: '최근 검색어 저장',
      selectedValue: widget.rememberSearches.value,
      cancelLabel: '취소',
      confirmLabel: '완료',
      options: const [
        OneUiSelectionOption(value: true, label: '사용'),
        OneUiSelectionOption(value: false, label: '사용 안 함'),
      ],
    );
    if (mounted && save != null) {
      setState(() => widget.rememberSearches.value = save);
    }
  }

  void _changeQuery(String value) {
    if (_scroll.hasClients && _scroll.offset > 0) _scroll.jumpTo(0);
    setState(() => _query = value.trim());
  }

  void _runQuery(String value) {
    final query = value.trim();
    _text.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    _remember(query);
    _changeQuery(query);
    _focus.unfocus();
  }

  bool _matches(_FileEntry file, DateTime today) {
    final type = _GalaxyFilesDemoState._categories[file.type].$1;
    if (_types.isNotEmpty && !_types.contains(type)) return false;
    final days = _days;
    if (days != null) {
      final age = today.difference(file.modifiedDay).inDays;
      if (days == 1 ? age != 1 : age < 0 || age >= days) return false;
    }
    return file.name.toLowerCase().contains(_query.toLowerCase());
  }

  Widget _suggestions(OneUiThemeData theme) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '이런 파일을 찾고 있나요?',
          style: theme.textTheme.subheadingEmphasised.copyWith(fontSize: 19),
        ),
        const SizedBox(height: 10),
        for (final (label, value) in const [
          ('PDF 문서', '.pdf'),
          ('이름에 여행이 포함된 파일', '여행'),
          ('ZIP 압축 파일', '.zip'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: OneUiTappable(
              onTap: () => _runQuery(value),
              borderRadius: OneUiRadius.pillBorder,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: OneUiRadius.pillBorder,
                  color: theme.colorScheme.primary.withValues(
                    alpha: theme.isDark ? .20 : .09,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  child: Text(
                    label,
                    style: theme.textTheme.labelMedium.copyWith(
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _filters(OneUiThemeData theme) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OneUiTappable(
        onTap: () {
          _focus.unfocus();
          setState(() => _showFilters = !_showFilters);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Text('필터', style: theme.textTheme.subheadingEmphasised),
              ),
              if (_types.isNotEmpty || _days != null)
                Text(
                  '${_types.length + (_days == null ? 0 : 1)}',
                  style: theme.textTheme.labelMedium.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              const SizedBox(width: 8),
              OneUiIcon(
                _showFilters ? OneUiIcons.chevronUp : OneUiIcons.chevronDown,
                size: 18,
              ),
            ],
          ),
        ),
      ),
      if (_showFilters)
        OneUiCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('시간', style: theme.textTheme.labelMedium),
              const SizedBox(height: 6),
              Wrap(
                children: [
                  for (final (days, label) in const [
                    (1, '어제'),
                    (7, '지난 7일'),
                    (30, '지난 30일'),
                  ])
                    OneUiChip(
                      style: OneUiChipStyle.filesFilter,
                      showCheckmark: false,
                      labelStyle: _chipLabel,
                      label: label,
                      selected: _days == days,
                      onSelected: (on) =>
                          setState(() => _days = on ? days : null),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text('유형', style: theme.textTheme.labelMedium),
              const SizedBox(height: 6),
              Wrap(
                children: [
                  for (final type in const [
                    '이미지',
                    '동영상',
                    '오디오',
                    '문서',
                    '설치 파일',
                    '압축 파일',
                  ])
                    OneUiChip(
                      style: OneUiChipStyle.filesFilter,
                      showCheckmark: false,
                      labelStyle: _chipLabel,
                      label: type,
                      selected: _types.contains(type),
                      onSelected: (on) => setState(() {
                        if (on) {
                          _types.add(type);
                        } else {
                          _types.remove(type);
                        }
                      }),
                    ),
                ],
              ),
            ],
          ),
        ),
    ],
  );

  Widget _history(OneUiThemeData theme) => OneUiCard(
    padding: const EdgeInsets.fromLTRB(14, 6, 10, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('최근 검색어', style: theme.textTheme.labelMedium)),
            if (widget.history.isNotEmpty)
              OneUiButton(
                label: '모두 삭제',
                labelStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                variant: OneUiButtonVariant.text,
                size: OneUiButtonSize.small,
                onPressed: () => setState(widget.history.clear),
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (widget.history.isEmpty)
          Text(
            '최근 검색어가 없어요.',
            style: theme.textTheme.body.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in widget.history)
                OneUiChip(
                  style: OneUiChipStyle.filesRecent,
                  labelStyle: _chipLabel,
                  label: item,
                  onTap: () => _runQuery(item),
                  onDeleted: () => setState(() => widget.history.remove(item)),
                  deleteSemanticsLabel: '$item 검색어 삭제',
                ),
            ],
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final idle = _query.isEmpty && _types.isEmpty && _days == null;
    final now = WidgetsBinding.instance.samplingClock.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    return GalaxyScreen(
      title: '파일 검색',
      showTitle: false,
      surfaceColor: theme.isDark ? null : const Color(0xFFF3F3F5),
      bottom: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
        child: OneUiSearchBar(
          compact: true,
          actionStyle: OneUiSearchActionStyle.myFiles,
          hintText: '무엇을 찾고 있나요?',
          voiceLabel: '음성 검색',
          clearLabel: '검색어 지우기',
          style: MediaQuery.highContrastOf(context)
              ? OneUiSearchBarStyle.standard
              : OneUiSearchBarStyle.galaxyAi,
          autofocus: true,
          focusNode: _focus,
          controller: _text,
          onChanged: _changeQuery,
          onSubmitted: _runQuery,
          trailing: OneUiTappable(
            key: _menu,
            semanticsLabel: '더보기',
            onTap: _openMenu,
            shape: const CircleBorder(),
            child: const SizedBox.square(
              dimension: 36,
              child: Center(
                child: OneUiIcon(
                  // sesl_ic_search_more has a centered axis in its 24 dp slot.
                  OneUiIcons.toolbarMore,
                  size: 24,
                ),
              ),
            ),
          ),
        ),
      ),
      body: ListView(
        controller: _scroll,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
        children: [
          if (idle) _suggestions(theme),
          _filters(theme),
          if (idle && widget.rememberSearches.value) ...[
            const SizedBox(height: 8),
            _history(theme),
          ] else if (!idle) ...[
            const OneUiSectionHeader(
              title: '검색 결과',
              titleStyle: TextStyle(fontSize: 18),
            ),
            widget.buildResults(
              widget.files.where((file) => _matches(file, today)).toList(),
              (file) {
                _remember(_query);
                _focus.unfocus();
                widget.onOpen(file);
              },
            ),
          ],
        ],
      ),
    );
  }
}
