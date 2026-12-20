import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../gallery_l10n.dart';
import 'controls.dart';
import 'registry.dart';
import 'sample_panel.dart';

enum DialogKind { confirm, selection, input, multiple }

class DialogExample extends StatefulWidget {
  const DialogExample({super.key, this.initial = DialogKind.confirm});
  final DialogKind initial;
  @override
  State<DialogExample> createState() => _DialogExampleState();
}

class _DialogExampleState extends State<DialogExample> {
  late DialogKind kind = widget.initial;
  OneUiDialogStyle style = OneUiDialogStyle.modern;
  OneUiDialogActionsAxis axis = OneUiDialogActionsAxis.horizontal;
  bool longText = false;
  int columns = 0;
  Set<int> selected = {0, 1};
  String album = '';

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    final cancel = l.t('Cancel', '취소');
    final ok = l.t('OK', '확인');
    final save = l.t('Save', '저장');
    final title = switch (kind) {
      DialogKind.confirm => l.t('Save changes?', '변경 사항을 저장할까요?'),
      DialogKind.selection => l.t('Albums per row', '앨범 한 줄에 표시할 개수'),
      DialogKind.input => l.t('Album name', '앨범 이름'),
      DialogKind.multiple => l.t('Select albums', '앨범 선택'),
    };
    final names = switch (kind) {
      DialogKind.selection => {
        0: l.t('Fit to screen', '화면에 맞춤'),
        2: l.t('2 albums', '2개'),
        3: l.t('3 albums', '3개'),
      },
      _ => {
        0: l.t('Camera', '카메라'),
        1: l.t('Favorites', '즐겨찾기'),
        2: l.t('Screenshots', '스크린샷'),
      },
    };
    final choices = [
      for (final item in names.entries)
        OneUiSelectionOption(value: item.key, label: item.value),
    ];
    final optionSource = names.entries
        .map(
          (e) =>
              '    OneUiSelectionOption(\n      value: ${e.key}, label: ${literal(e.value)},\n    ),',
        )
        .join('\n');
    final summary = l.t(
      'Apply the new layout to your albums.',
      '새로운 레이아웃을 앨범에 적용합니다.',
    );
    final paragraphs = [
      summary,
      l.t(
        'Albums per row\nChoose how many album covers fit across the screen. The number of photos in each album stays the same.',
        '한 줄에 표시할 앨범 수\n한 줄에 표시할 앨범 표지의 개수를 선택하세요. 앨범에 담긴 사진 수는 그대로 유지됩니다.',
      ),
      l.t(
        'Fit to screen\nThe grid adapts to the available width. Rotate your phone or resize the window to see the layout adjust.',
        '화면에 맞춤\n사용 가능한 너비에 따라 표지 크기가 조정됩니다. 기기를 회전하거나 창 크기를 바꿔 보세요.',
      ),
      l.t(
        'Two albums\nLarger covers make it easier to identify a trip by the people or scenery in the photo.',
        '2개\n표지가 커져 여행 사진 속 인물이나 풍경을 보고 원하는 앨범을 찾기 쉽습니다.',
      ),
      l.t(
        'Three albums\nA smaller cover gives you room to compare more albums without scrolling.',
        '3개\n표지를 작게 표시해 스크롤하지 않고도 더 많은 앨범을 한눈에 비교할 수 있습니다.',
      ),
      l.t(
        'Change the layout again\nOpen the Gallery example, select Menu and choose Settings. Choose another layout and confirm.',
        '다시 변경하기\n갤러리 예제의 메뉴에서 설정을 누르세요. 다른 개수를 선택하고 확인을 누르면 배치가 바뀝니다.',
      ),
    ];
    final description = longText ? paragraphs.join('\n\n') : summary;
    final descriptionSource = longText
        ? "[\n${paragraphs.map((text) => '      ${literal(text)},').join('\n')}\n    ].join('\\n\\n')"
        : literal(summary);
    final value = switch (kind) {
      DialogKind.confirm => '',
      DialogKind.selection => names[columns]!,
      DialogKind.input => album,
      DialogKind.multiple => selected.map((i) => names[i]!).join(', '),
    };
    Future<void> open() async {
      switch (kind) {
        case DialogKind.confirm:
          final result = await showOneUiDialog<bool>(
            context: context,
            builder: (ctx) => OneUiDialog(
              title: title,
              description: description,
              style: style,
              actionsAxis: axis,
              actions: [
                OneUiDialogAction(
                  label: cancel,
                  onPressed: () => Navigator.pop(ctx, false),
                ),
                OneUiDialogAction(
                  label: save,
                  onPressed: () => Navigator.pop(ctx, true),
                ),
              ],
            ),
          );
          if (context.mounted && result == true) {
            showOneUiToast(
              context: context,
              message: l.t('Changes saved', '변경 사항을 저장했습니다'),
            );
          }
        case DialogKind.selection:
          final result = await showOneUiSelectionDialog<int>(
            context: context,
            title: title,
            options: choices,
            selectedValue: columns,
            cancelLabel: cancel,
            confirmLabel: ok,
          );
          if (mounted && result != null) setState(() => columns = result);
        case DialogKind.input:
          final result = await showOneUiTextInputDialog(
            context: context,
            title: title,
            initialValue: album,
            cancelLabel: cancel,
            confirmLabel: ok,
          );
          if (mounted && result != null) setState(() => album = result);
        case DialogKind.multiple:
          final result = await showOneUiMultiChoiceDialog<int>(
            context: context,
            title: title,
            options: choices,
            initialValues: selected,
            cancelLabel: cancel,
            confirmLabel: ok,
          );
          if (mounted && result != null) setState(() => selected = result);
      }
    }

    return SamplePanel(
      api: switch (kind) {
        DialogKind.confirm => Sample.dialog.api,
        DialogKind.selection => SampleVariant.selection.api,
        DialogKind.input => SampleVariant.input.api,
        DialogKind.multiple => SampleVariant.multi.api,
      },
      preview: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value.isNotEmpty) ...[
            Text(
              value,
              textAlign: TextAlign.center,
              style: OneUiTheme.of(context).textTheme.body,
            ),
            const SizedBox(height: 12),
          ],
          OneUiButton(
            key: const ValueKey('open-dialog'),
            label: l.t('Open dialog', '다이얼로그 열기'),
            onPressed: open,
          ),
        ],
      ),
      options: [
        ChoiceControl(
          label: l.t('Type', '종류'),
          value: kind,
          values: DialogKind.values,
          name: (v) => [
            l.t('Confirm', '확인'),
            l.t('Select', '선택'),
            l.t('Input', '입력'),
            l.t('Multiple', '다중'),
          ][v.index],
          onChanged: (v) => setState(() => kind = v),
        ),
        if (kind == DialogKind.confirm) ...[
          ChoiceControl(
            label: l.t('Style', '스타일'),
            value: style,
            values: const [OneUiDialogStyle.modern, OneUiDialogStyle.legacy],
            name: (v) => v == OneUiDialogStyle.modern
                ? l.t('Modern', '모던')
                : l.t('Legacy', '레거시'),
            onChanged: (v) => setState(() => style = v),
          ),
          ChoiceControl(
            label: l.t('Action layout', '버튼 배치'),
            value: axis,
            values: OneUiDialogActionsAxis.values,
            name: (v) => v == OneUiDialogActionsAxis.horizontal
                ? l.t('Horizontal', '가로')
                : l.t('Vertical', '세로'),
            onChanged: (v) => setState(() => axis = v),
          ),
          ToggleControl(
            l.t('Scrollable content', '긴 본문'),
            longText,
            (v) => setState(() => longText = v),
          ),
        ],
      ],
      code: switch (kind) {
        DialogKind.confirm =>
          '''showOneUiDialog<bool>(
  context: context,
  builder: (ctx) => OneUiDialog(
    title: ${literal(title)},
    description: $descriptionSource,
    style: OneUiDialogStyle.${style.name},
    actionsAxis: OneUiDialogActionsAxis.${axis.name},
    actions: [
      OneUiDialogAction(
        label: ${literal(cancel)},
        onPressed: () => Navigator.pop(ctx, false),
      ),
      OneUiDialogAction(
        label: ${literal(save)},
        onPressed: () => Navigator.pop(ctx, true),
      ),
    ],
  ),
)''',
        DialogKind.selection || DialogKind.multiple =>
          '''${kind == DialogKind.selection ? 'showOneUiSelectionDialog' : 'showOneUiMultiChoiceDialog'}<int>(
  context: context,
  title: ${literal(title)},
  options: [
$optionSource
  ],
  ${kind == DialogKind.selection ? 'selectedValue: $columns' : 'initialValues: <int>$selected'},
  cancelLabel: ${literal(cancel)},
  confirmLabel: ${literal(ok)},
)''',
        DialogKind.input =>
          '''showOneUiTextInputDialog(
  context: context,
  title: ${literal(title)},
  initialValue: ${literal(album)},
  cancelLabel: ${literal(cancel)},
  confirmLabel: ${literal(ok)},
)''',
      },
    );
  }
}
