import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../gallery_l10n.dart';
import 'controls.dart';
import 'registry.dart';
import 'sample_panel.dart';

class CardExamples extends StatefulWidget {
  const CardExamples(this.sample, {super.key});
  final Sample sample;
  @override
  State<CardExamples> createState() => _CardExamplesState();
}

class _CardExamplesState extends State<CardExamples> {
  bool dividers = true,
      enabled = true,
      expanded = false,
      large = false,
      square = true;
  bool wifi = true, bluetooth = false, blur = true, converter = false;
  int sim = 0;
  bool unread = true;
  OneUiAlbumCardStyle albumStyle = OneUiAlbumCardStyle.modern;

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    switch (widget.sample) {
      case Sample.list:
      case Sample.expansion:
        final bluetoothLabel = l.t('Bluetooth', '블루투스');
        final title = l.t('Connections', '연결');
        final rows = [
          OneUiListTile(
            title: 'Wi-Fi',
            leading: const OneUiIcon(OneUiIcons.wifi),
            trailing: OneUiSwitch(
              value: wifi,
              compact: true,
              onChanged: (v) => setState(() => wifi = v),
            ),
            onTap: () => setState(() => wifi = !wifi),
          ),
          OneUiListTile(
            title: bluetoothLabel,
            leading: const OneUiIcon(OneUiIcons.bluetooth),
            trailing: OneUiSwitch(
              value: bluetooth,
              compact: true,
              onChanged: (v) => setState(() => bluetooth = v),
            ),
            onTap: () => setState(() => bluetooth = !bluetooth),
          ),
        ];
        final children =
            '''  children: [
    OneUiListTile(
      title: 'Wi-Fi',
      leading: OneUiIcon(OneUiIcons.wifi),
      trailing: OneUiSwitch(value: $wifi, compact: true, onChanged: (v) {}),
    ),
    OneUiListTile(
      title: ${literal(bluetoothLabel)},
      leading: OneUiIcon(OneUiIcons.bluetooth),
      trailing: OneUiSwitch(value: $bluetooth, compact: true, onChanged: (v) {}),
    ),
  ],''';
        final list = widget.sample == Sample.list;
        return SamplePanel(
          api: widget.sample.api,
          padding: EdgeInsets.zero,
          preview: list
              ? OneUiCardGroup(showDividers: dividers, children: rows)
              : OneUiExpansionTile(
                  title: Text(title),
                  enabled: enabled,
                  initiallyExpanded: expanded,
                  onExpansionChanged: (v) => setState(() => expanded = v),
                  children: rows,
                ),
          options: [
            if (list)
              ToggleControl(
                l.t('Dividers', '구분선'),
                dividers,
                (v) => setState(() => dividers = v),
              )
            else
              ToggleControl(
                l.t('Enabled', '사용'),
                enabled,
                (v) => setState(() => enabled = v),
              ),
          ],
          code: list
              ? '''OneUiCardGroup(
  showDividers: $dividers,
$children
)'''
              : '''OneUiExpansionTile(
  title: Text(${literal(title)}),
  enabled: $enabled,
  initiallyExpanded: $expanded,
$children
)''',
        );
      case Sample.album:
        final size = large ? OneUiAlbumCardSize.big : OneUiAlbumCardSize.small;
        final title = l.t('Jeju', '제주');
        const cover = 'assets/gallery/jeju.jpg';
        return SamplePanel(
          api: widget.sample.api,
          preview: OneUiAlbumCard(
            title: title,
            subtitle: '12',
            coverImage: const AssetImage(cover),
            style: albumStyle,
            size: size,
          ),
          options: [
            ChoiceControl(
              label: l.t('Style', '스타일'),
              values: OneUiAlbumCardStyle.values,
              value: albumStyle,
              name: (v) => [
                l.t('Modern', '모던'),
                l.t('Legacy', '레거시'),
                l.t('Gallery', '갤러리'),
                l.t('Collection', '컬렉션'),
              ][v.index],
              onChanged: (v) => setState(() => albumStyle = v),
            ),
            ChoiceControl(
              label: l.t('Size', '크기'),
              values: const [false, true],
              value: large,
              name: (v) => v ? l.t('Large', '크게') : l.t('Small', '작게'),
              onChanged: (v) => setState(() => large = v),
            ),
          ],
          code:
              '''OneUiAlbumCard(
  title: ${literal(title)},
  subtitle: '12',
  coverImage: const AssetImage(${literal(cover)}),
  style: OneUiAlbumCardStyle.${albumStyle.name},
  size: OneUiAlbumCardSize.${size.name},
)''',
        );
      case Sample.note:
        final title = l.t('Meeting notes', '회의 메모');
        final date = l.t('Dec 7', '12월 7일');
        return SamplePanel(
          api: widget.sample.api,
          preview: OneUiNoteCard(
            title: title,
            date: date,
            squarePreview: square,
          ),
          options: [
            ToggleControl(
              l.t('Square preview', '정사각형 미리보기'),
              square,
              (v) => setState(() => square = v),
            ),
          ],
          code:
              '''OneUiNoteCard(
  title: ${literal(title)},
  date: ${literal(date)},
  squarePreview: $square,
)''',
        );
      case Sample.conversation:
        return _conversation(l);
      case Sample.message:
        return const _MessageExample();
      case Sample.panel:
        return _panel(l);
      case Sample.worldClock:
        final city = l.t('Seoul', '서울');
        final time = DateTime(2026, 12, 7, 10, 30);
        final difference = l.t('Local time', '현재 위치');
        return SamplePanel(
          api: converter ? 'OneUiWorldClockCard.converter' : widget.sample.api,
          padding: EdgeInsets.zero,
          preview: converter
              ? OneUiWorldClockCard.converter(
                  city: city,
                  time: time,
                  isLocal: true,
                )
              : OneUiWorldClockCard(
                  city: city,
                  time: time,
                  difference: difference,
                ),
          options: [
            ToggleControl(
              l.t('Converter', '시간 변환'),
              converter,
              (v) => setState(() => converter = v),
            ),
          ],
          code:
              '''OneUiWorldClockCard${converter ? '.converter' : ''}(
  city: ${literal(city)},
  time: DateTime(2026, 12, 7, 10, 30),
  ${converter ? 'isLocal: true' : 'difference: ${literal(difference)}'},
)''',
        );
      default:
        throw ArgumentError.value(widget.sample);
    }
  }

  Widget _conversation(GalleryL10n l) {
    final filters = [l.t('All', '전체'), 'SIM 1', 'SIM 2'];
    final title = l.t('Message filter', '메시지 필터');
    final messages = [
      if (sim != 2)
        (
          l.t('Design team', '디자인 팀'),
          l.t('Shared a new draft.', '새 시안을 공유했어요.'),
          '10:30',
        ),
      if (sim != 1)
        (
          l.t('Project', '프로젝트'),
          l.t(
            'The first page looks good.\nI will check the next one.',
            '첫 번째 화면을 확인했습니다.\n다음 화면도 함께 살펴볼게요.',
          ),
          '09:15',
        ),
    ];
    Future<void> filter() async {
      final result = await showOneUiSelectionDialog<int>(
        context: context,
        title: title,
        options: [
          for (final (i, label) in filters.indexed)
            OneUiSelectionOption(value: i, label: label),
        ],
        selectedValue: sim,
        cancelLabel: l.t('Cancel', '취소'),
        confirmLabel: l.t('OK', '확인'),
      );
      if (mounted && result != null) setState(() => sim = result);
    }

    return SamplePanel(
      api: widget.sample.api,
      padding: EdgeInsets.zero,
      preview: OneUiCardGroup(
        dividerIndent: 66,
        dividerEndIndent: 18,
        dividerThickness: 3 / MediaQuery.devicePixelRatioOf(context),
        children: [
          for (final (name, body, time) in messages)
            OneUiConversationTile(
              avatar: DecoratedBox(
                decoration: BoxDecoration(
                  color: OneUiTheme.of(context).colorScheme.component,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: OneUiIcon(OneUiIcons.person, size: 20),
                ),
              ),
              title: name,
              preview: body,
              timestamp: time,
              unread: unread,
              onTap: () => setState(() => unread = false),
            ),
        ],
      ),
      options: [
        OneUiListTile(
          title: title,
          subtitle: filters[sim],
          onTap: filter,
          trailing: OneUiIconButton(
            icon: OneUiIcons.tune,
            tooltip: title,
            onPressed: filter,
          ),
        ),
        ToggleControl(
          l.t('Unread', '읽지 않음'),
          unread,
          (v) => setState(() => unread = v),
        ),
      ],
      code:
          '''OneUiCardGroup(
  dividerIndent: 66,
  dividerEndIndent: 18,
  dividerThickness: 3 / MediaQuery.devicePixelRatioOf(context),
  children: [
    for (final (name, body, time) in [
${messages.map((m) => '      (${literal(m.$1)}, ${literal(m.$2)}, ${literal(m.$3)}),').join('\n')}
    ])
      OneUiConversationTile(
        avatar: const OneUiIcon(OneUiIcons.person),
        title: name,
        preview: body,
        timestamp: time,
        unread: $unread,
      ),
  ],
)''',
    );
  }

  Widget _panel(GalleryL10n l) {
    final title = l.t('Quick settings', '빠른 설정');
    final label = l.t('Bluetooth', '블루투스');
    return SamplePanel(
      api: widget.sample.api,
      padding: EdgeInsets.zero,
      preview: OneUiPanel(
        title: title,
        useBlur: blur,
        child: OneUiButtonGrid(
          columns: 2,
          items: [
            OneUiButtonGridItem(
              icon: OneUiIcons.wifi,
              label: 'Wi-Fi',
              selected: wifi,
              onPressed: () => setState(() => wifi = !wifi),
            ),
            OneUiButtonGridItem(
              icon: OneUiIcons.bluetooth,
              label: label,
              selected: bluetooth,
              onPressed: () => setState(() => bluetooth = !bluetooth),
            ),
          ],
        ),
      ),
      options: [
        ToggleControl(
          l.t('Panel blur', '패널 블러'),
          blur,
          (v) => setState(() => blur = v),
        ),
      ],
      code:
          '''OneUiPanel(
  title: ${literal(title)},
  useBlur: $blur,
  child: OneUiButtonGrid(
    columns: 2,
    items: [
      OneUiButtonGridItem(
        icon: OneUiIcons.wifi,
        label: 'Wi-Fi',
        selected: $wifi,
        onPressed: () {},
      ),
      OneUiButtonGridItem(
        icon: OneUiIcons.bluetooth,
        label: ${literal(label)},
        selected: $bluetooth,
        onPressed: () {},
      ),
    ],
  ),
)''',
    );
  }
}

class _MessageExample extends StatefulWidget {
  const _MessageExample();
  @override
  State<_MessageExample> createState() => _MessageExampleState();
}

class _MessageExampleState extends State<_MessageExample> {
  final controller = TextEditingController();
  String? sent;
  bool outgoing = true;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    final text = sent ?? l.t('See you tomorrow!', '내일 만나요!');
    return SamplePanel(
      api: Sample.message.api,
      padding: const EdgeInsets.symmetric(vertical: 16),
      preview: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          OneUiMessageBubble(text: text, outgoing: outgoing, time: '10:30'),
          const SizedBox(height: 16),
          OneUiMessageComposer(
            controller: controller,
            hintText: l.t('Message', '메시지'),
            sendLabel: l.t('Send', '보내기'),
            onSend: () {
              if (controller.text.trim().isEmpty) return;
              setState(() => sent = controller.text.trim());
              controller.clear();
            },
          ),
        ],
      ),
      options: [
        ToggleControl(
          l.t('Outgoing', '보낸 메시지'),
          outgoing,
          (v) => setState(() => outgoing = v),
        ),
      ],
      code:
          '''OneUiMessageBubble(
  text: ${literal(text)},
  outgoing: $outgoing,
  time: '10:30',
)''',
    );
  }
}
