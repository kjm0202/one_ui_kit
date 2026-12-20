import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import 'galaxy_screen.dart';

typedef _Note = ({String title, String text, String date, Color tint});

const _noteListTitle = TextStyle(fontSize: 17, fontWeight: FontWeight.w600);
const _noteListSummary = TextStyle(fontSize: 13);

String _displayTitle(_Note note) =>
    note.title.isEmpty ? '제목 없는 노트' : note.title;

class GalaxyNotesDemo extends StatefulWidget {
  const GalaxyNotesDemo({super.key});

  static const coverColors = [
    Color(0xFFE2DAF5),
    Color(0xFFFAC5A0),
    Color(0xFFA5D4C8),
    Color(0xFFD7E4FD),
    Color(0xFFF5D3D3),
    Color(0xFF6A85A3),
    Color(0xFFE3D6CB),
    Color(0xFFFFD891),
    Color(0xFF47AAF1),
    Color(0xFFFB5C66),
    Color(0xFF2BCBB9),
    Color(0xFFFF893A),
    Color(0xFFA65DEA),
    Color(0xFFFFD956),
  ];

  @override
  State<GalaxyNotesDemo> createState() => _GalaxyNotesDemoState();
}

class _GalaxyNotesDemoState extends State<GalaxyNotesDemo> {
  bool _grid = false;
  bool _sortByTitle = false;
  final _menuKey = GlobalKey();
  final _notes = <_Note>[
    (
      title: '회의 메모',
      text: '앱 화면 검토\n• 날짜 선택 흐름 확인\n• 라이트와 다크 테마 비교',
      date: '오늘',
      tint: const Color(0xFFE2DAF5),
    ),
    (
      title: '주말 장보기',
      text: '토마토, 사과, 우유\n시장에 들러 저녁 재료도 사기',
      date: '어제',
      tint: const Color(0xFFFAC5A0),
    ),
    (
      title: '산책 코스',
      text: '작은 서점 앞에서 출발해 강을 따라 걸어 보기.',
      date: '어제',
      tint: const Color(0xFFA5D4C8),
    ),
  ];

  Future<void> _edit([int? index]) async {
    final result = await pushGalaxyScreen<_Note>(
      context,
      _NoteEditor(note: index == null ? null : _notes[index]),
    );
    if (!mounted || result == null) return;
    setState(() {
      if (index != null) _notes.removeAt(index);
      _notes.insert(0, result);
    });
  }

  Future<void> _more() async {
    final byTitle = await showOneUiDropdownMenuFromKey<bool>(
      context: context,
      anchorKey: _menuKey,
      compact: true,
      barrierLabel: '노트 메뉴 닫기',
      items: [
        OneUiMenuItem(value: false, label: '최근 수정순', selected: !_sortByTitle),
        OneUiMenuItem(value: true, label: '제목순', selected: _sortByTitle),
      ],
    );
    if (mounted && byTitle != null) setState(() => _sortByTitle = byTitle);
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final entries = _notes.asMap().entries.toList();
    if (_sortByTitle) {
      entries.sort(
        (a, b) => _displayTitle(a.value).compareTo(_displayTitle(b.value)),
      );
    }
    final groups = <String, List<MapEntry<int, _Note>>>{};
    for (final entry in entries) {
      (groups[_sortByTitle ? '제목순' : entry.value.date] ??= []).add(entry);
    }
    return GalaxyScreen.viewing(
      title: '모든 노트',
      headingSubtitle: '노트 ${_notes.length}개',
      surfaceColor: theme.isDark
          ? const Color(0xFF010101)
          : const Color(0xFFFCFCFC),
      headingLeading: OneUiIconButton(
        icon: _grid ? OneUiIcons.list : OneUiIcons.grid,
        tooltip: _grid ? '목록 보기' : '격자 보기',
        size: 40,
        onPressed: () => setState(() => _grid = !_grid),
      ),
      actions: [
        OneUiIconButton(
          icon: OneUiIcons.search,
          tooltip: '노트 검색',
          size: 40,
          onPressed: () => pushGalaxyScreen<void>(
            context,
            _NoteSearch(notes: _notes, open: _edit),
          ),
        ),
        OneUiIconButton(
          key: _menuKey,
          icon: OneUiIcons.moreVert,
          tooltip: '노트 메뉴',
          size: 40,
          onPressed: _more,
        ),
      ],
      fab: Padding(
        padding: const EdgeInsetsDirectional.only(end: 13, bottom: 21),
        child: GalaxyComposeButton.notes(onPressed: _edit),
      ),
      children: [
        for (final group in groups.entries) ...[
          // S25 notes_subheader_holder from y863 to y988 at 3px/dp.
          // The grid thumbnail starts 2dp below its root_cardview.
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 125 / 3),
            child: OneUiSectionHeader(
              title: group.key,
              titleStyle: const TextStyle(fontSize: 14),
              padding: const EdgeInsets.fromLTRB(0, 7 + 9, 0, 6),
            ),
          ),
          if (_grid)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: _noteGrid(group.value),
            )
          else
            for (final (index, entry) in group.value.indexed) ...[
              if (index > 0) const OneUiDivider(thickness: 1, height: 1),
              OneUiListTile(
                title: _displayTitle(entry.value),
                titleStyle: _noteListTitle,
                subtitleStyle: _noteListSummary,
                subtitleWidget: Text(
                  entry.value.text.replaceAll('\n', ' '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                standalone: false,
                minHeight: 85,
                padding: const EdgeInsetsDirectional.fromSTEB(0, 10, 10, 10),
                borderRadius: BorderRadius.circular(16),
                leadingGap: 14,
                leading: _NoteThumbnail(note: entry.value),
                onTap: () => _edit(entry.key),
              ),
            ],
        ],
      ],
    );
  }

  Widget _noteGrid(Iterable<MapEntry<int, _Note>> entries) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth >= 500 ? 3 : 2;
      final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
      return Wrap(
        spacing: 10,
        runSpacing: 12,
        children: [
          for (final entry in entries)
            OneUiNoteCard(
              title: _displayTitle(entry.value),
              date: entry.value.date,
              width: width,
              squarePreview: true,
              cover: _NotePaper(note: entry.value),
              onTap: () => _edit(entry.key),
            ),
        ],
      );
    },
  );
}

class _NoteThumbnail extends StatelessWidget {
  const _NoteThumbnail({required this.note});

  final _Note note;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: 64,
      child: OneUiClipSquircle(
        borderRadius: BorderRadius.circular(12),
        child: _NotePaper(note: note, thumbnail: true),
      ),
    ),
  );
}

class _NotePaper extends StatelessWidget {
  const _NotePaper({required this.note, this.thumbnail = false});
  final _Note note;
  final bool thumbnail;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: note.tint,
        border: thumbnail
            ? Border.all(
                color: theme.isDark
                    ? const Color(0xFF69696C)
                    : const Color(0xFFC9C9CC),
                width: .5,
              )
            : null,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: EdgeInsets.all(thumbnail ? 6 : 14),
        child: Align(
          alignment: AlignmentDirectional.topStart,
          child: Text(
            note.text,
            style: theme.textTheme.body.copyWith(
              fontSize: thumbnail ? 6 : 12,
              height: thumbnail ? 1.45 : 16 / 12,
              color: const Color(0xFF252525),
            ),
            maxLines: thumbnail ? 7 : 8,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

class _NoteSearch extends StatefulWidget {
  const _NoteSearch({required this.notes, required this.open});
  final List<_Note> notes;
  final Future<void> Function(int) open;

  @override
  State<_NoteSearch> createState() => _NoteSearchState();
}

class _NoteSearchState extends State<_NoteSearch> {
  String _query = '';

  Future<void> _open(int index) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await widget.open(index);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final matches = widget.notes.asMap().entries.where(
      (entry) =>
          _displayTitle(entry.value).toLowerCase().contains(_query) ||
          entry.value.text.toLowerCase().contains(_query),
    );
    return GalaxyScreen(
      title: '노트 검색',
      bottom: LayoutBuilder(
        builder: (context, constraints) {
          // SearchModeView.updateSearchView, single-pane branch.
          final width = constraints.maxWidth;
          final maxWidth = width >= 760
              ? (width / 2).clamp(0.0, 840.0)
              : width >= 420
              ? 380.0
              : 340.0;
          return Align(
            heightFactor: 1,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: OneUiSearchBar(
                  actionStyle: OneUiSearchActionStyle.notes,
                  hintText: '제목 또는 내용 검색',
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                  autofocus: true,
                  showVoiceIcon: false,
                  onChanged: (text) =>
                      setState(() => _query = text.trim().toLowerCase()),
                ),
              ),
            ),
          );
        },
      ),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        children: [
          if (matches.isEmpty)
            const GalaxyEmpty(
              text: '검색 결과가 없어요.',
              style: TextStyle(fontSize: 17),
            ),
          for (final entry in matches)
            OneUiListTile(
              title: _displayTitle(entry.value),
              titleStyle: _noteListTitle,
              subtitleStyle: _noteListSummary,
              subtitleWidget: Text(
                entry.value.text.replaceAll('\n', ' '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              leading: _NoteThumbnail(note: entry.value),
              onTap: () => _open(entry.key),
            ),
        ],
      ),
    );
  }
}

class _NoteEditor extends StatefulWidget {
  const _NoteEditor({this.note});

  final _Note? note;

  @override
  State<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<_NoteEditor> {
  late final _title = TextEditingController(text: widget.note?.title);
  late final _text = TextEditingController(text: widget.note?.text);
  final _titleFocus = FocusNode();
  final _bodyFocus = FocusNode();
  final _titleHistory = UndoHistoryController();
  final _bodyHistory = UndoHistoryController();
  final _menuKey = GlobalKey();
  late UndoHistoryController _activeHistory = _bodyHistory;
  late final _historyChanges = Listenable.merge([
    _titleFocus,
    _bodyFocus,
    _titleHistory,
    _bodyHistory,
  ]);
  late Color _tint = widget.note?.tint ?? GalaxyNotesDemo.coverColors.first;
  bool _reading = false;

  @override
  void initState() {
    super.initState();
    _titleFocus.addListener(() {
      if (_titleFocus.hasFocus) _activeHistory = _titleHistory;
    });
    _bodyFocus.addListener(() {
      if (_bodyFocus.hasFocus) _activeHistory = _bodyHistory;
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    _titleFocus.dispose();
    _bodyFocus.dispose();
    _titleHistory.dispose();
    _bodyHistory.dispose();
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    final text = _text.text;
    final previous = widget.note;
    if ((previous == null && title.isEmpty && text.trim().isEmpty) ||
        (previous != null &&
            previous.title == title &&
            previous.text == text &&
            previous.tint == _tint)) {
      Navigator.pop(context);
      return;
    }
    Navigator.of(context)
        .pop((title: title, text: text, date: '오늘', tint: _tint));
  }

  Future<void> _pickColor() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final result = await showOneUiBottomSheet<Color>(
      context: context,
      barrierLabel: '표지 색상 닫기',
      builder: (context) => OneUiBottomSheet(
        title: '표지 색상',
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: OneUiSwatchPalette(
            colors: GalaxyNotesDemo.coverColors,
            value: _tint,
            onChanged: (color) => Navigator.pop(context, color),
          ),
        ),
      ),
    );
    if (mounted && result != null) setState(() => _tint = result);
  }

  void _changeMode() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _reading = !_reading);
  }

  Future<void> _more() async {
    final action = await showOneUiDropdownMenuFromKey<String>(
      context: context,
      anchorKey: _menuKey,
      compact: true,
      barrierLabel: '편집 메뉴 닫기',
      items: [
        if (_reading)
          const OneUiMenuItem(
            value: 'save',
            label: '저장',
            icon: OneUiIcons.check,
          )
        else
          const OneUiMenuItem(
            value: 'color',
            label: '표지 색상',
            icon: OneUiIcons.palette,
          ),
        const OneUiMenuItem(
          value: 'cancel',
          label: '취소',
          icon: OneUiIcons.close,
        ),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case 'save':
        _save();
      case 'color':
        await _pickColor();
      case 'cancel':
        Navigator.pop(context);
    }
  }

  Widget _buildTitle(BuildContext context, BoxConstraints constraints) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final large = theme.textTheme.subheading.copyWith(
      fontSize: 28,
      color: colors.onSurface,
    );
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _title,
      builder: (context, value, _) {
        // Notes measures at 28dp first, even when the previous title was long.
        final probe =
            TextPainter(
              text: TextSpan(text: value.text, style: large),
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
              locale: Localizations.maybeLocaleOf(context),
              maxLines: 2,
            )..layout(
              // RenderEditable reserves 2 for the cursor and 1 for its gap.
              maxWidth: (constraints.maxWidth - 3).clamp(0.0, double.infinity),
            );
        final compact = probe.didExceedMaxLines;
        probe.dispose();
        return Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [
            if (value.text.isEmpty)
              IgnorePointer(
                child: ExcludeSemantics(
                  child: Text(
                    '제목',
                    style: large.copyWith(color: colors.secondary),
                  ),
                ),
              ),
            Semantics(
              label: '제목',
              child: EditableText(
                controller: _title,
                focusNode: _titleFocus,
                undoController: _titleHistory,
                style: compact ? large.copyWith(fontSize: 20) : large,
                minLines: 1,
                maxLines: compact ? 3 : 2,
                readOnly: _reading,
                cursorColor: colors.primary,
                backgroundCursorColor: colors.secondary,
                selectionColor: colors.primary.withValues(alpha: .24),
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _bodyFocus.requestFocus(),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final pageColor = theme.isDark ? OneUiColors.black : OneUiColors.white;
    return GalaxyScreen(
      title: _reading
          ? '노트 읽기'
          : widget.note == null
          ? '새 노트'
          : '노트 편집',
      showAppBar: false,
      surfaceColor: pageColor,
      body: Column(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: colors.divider, width: .5),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
              child: Row(
                children: [
                  OneUiIconButton(
                    icon: OneUiIcons.back,
                    tooltip: '뒤로',
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(child: LayoutBuilder(builder: _buildTitle)),
                  OneUiIconButton(
                    icon: _reading ? OneUiIcons.editOutline : OneUiIcons.book,
                    tooltip: _reading ? '편집 모드' : '읽기 모드',
                    onPressed: _changeMode,
                  ),
                  OneUiIconButton(
                    key: _menuKey,
                    icon: OneUiIcons.moreVert,
                    tooltip: '편집 메뉴',
                    onPressed: _more,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Semantics(
                label: '내용',
                child: EditableText(
                  controller: _text,
                  focusNode: _bodyFocus,
                  undoController: _bodyHistory,
                  style: theme.textTheme.body.copyWith(
                    color: colors.onSurface,
                    height: 1.55,
                  ),
                  readOnly: _reading,
                  expands: true,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  cursorColor: colors.primary,
                  backgroundCursorColor: colors.secondary,
                  selectionColor: colors.primary.withValues(alpha: .24),
                ),
              ),
            ),
          ),
        ],
      ),
      bottom: _reading
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: colors.divider, width: .5),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 2,
                ),
                child: Row(
                  children: [
                    OneUiIconButton(
                      icon: OneUiIcons.palette,
                      color: _tint,
                      tooltip: '표지 색상',
                      onPressed: _pickColor,
                    ),
                    ListenableBuilder(
                      listenable: _historyChanges,
                      builder: (context, _) {
                        final history = _activeHistory;
                        return Row(
                          children: [
                            OneUiIconButton(
                              icon: OneUiIcons.undo,
                              tooltip: '실행 취소',
                              size: 40,
                              onPressed: history.value.canUndo
                                  ? history.undo
                                  : null,
                            ),
                            OneUiIconButton(
                              icon: OneUiIcons.redo,
                              tooltip: '다시 실행',
                              size: 40,
                              onPressed: history.value.canRedo
                                  ? history.redo
                                  : null,
                            ),
                          ],
                        );
                      },
                    ),
                    const Spacer(),
                    OneUiButton(
                      label: '저장',
                      size: OneUiButtonSize.small,
                      variant: OneUiButtonVariant.text,
                      onPressed: _save,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
