import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../gallery_l10n.dart';
import 'controls.dart';
import 'dialog_example.dart';
import 'registry.dart';
import 'sample_panel.dart';

class OverlayExamples extends StatefulWidget {
  const OverlayExamples(this.sample, {super.key, this.variant});
  final Sample sample;
  final SampleVariant? variant;
  @override
  State<OverlayExamples> createState() => _OverlayExamplesState();
}

class _OverlayExamplesState extends State<OverlayExamples> {
  final anchor = GlobalKey();
  bool compact = false, grid = true;
  late OneUiBottomSheetStyle style = switch (widget.variant) {
    SampleVariant.modernSheet => OneUiBottomSheetStyle.modern,
    SampleVariant.classicSheet => OneUiBottomSheetStyle.legacy,
    _ => OneUiBottomSheetStyle.chooser,
  };

  Future<void> showResult(Future<String?> choice) async {
    final value = await choice;
    if (mounted && value != null) {
      showOneUiToast(context: context, message: value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    switch (widget.sample) {
      case Sample.dialog:
        return DialogExample(
          initial: switch (widget.variant) {
            SampleVariant.selection => DialogKind.selection,
            SampleVariant.input => DialogKind.input,
            SampleVariant.multi => DialogKind.multiple,
            _ => DialogKind.confirm,
          },
        );
      case Sample.dropdown:
        final label = l.t('Open dropdown', '드롭다운 열기');
        final items = [
          _item(l.t('Edit', '편집'), OneUiIcons.edit),
          _item(l.t('Copy', '복사'), OneUiIcons.copy),
          _item(l.t('Delete', '삭제'), OneUiIcons.delete, destructive: true),
        ];
        return SamplePanel(
          api: 'showOneUiDropdownMenuFromKey',
          preview: OneUiButton(
            key: anchor,
            label: label,
            onPressed: () => showResult(
              showOneUiDropdownMenuFromKey<String>(
                context: context,
                anchorKey: anchor,
                items: items,
                compact: compact,
              ),
            ),
          ),
          options: [
            ToggleControl(
              l.t('Compact', '작게'),
              compact,
              (v) => setState(() => compact = v),
            ),
          ],
          code:
              '''Builder(builder: (context) {
  final anchor = GlobalKey();
  return OneUiButton(
    key: anchor,
    label: ${literal(label)},
    onPressed: () => showOneUiDropdownMenuFromKey<String>(
      context: context,
      anchorKey: anchor,
      compact: $compact,
      items: [
${_menuSource(items, '        ')}
      ],
    ),
  );
})''',
        );
      case Sample.popout:
        final title = l.t('Quick tools', '빠른 도구');
        final tools = [
          _shortcut(
            l.t('Camera', '카메라'),
            const AssetImage('assets/app_icons/camera.png'),
          ),
          _shortcut(GalaxyApp.gallery.title(l), GalaxyApp.gallery.icon),
          _shortcut(l.t('Notes', '노트'), GalaxyApp.notes.icon),
          _shortcut(
            l.t('Music', '음악'),
            const AssetImage('assets/app_icons/music.png'),
          ),
        ];
        final items = [
          if (!grid) ...tools,
          _item(l.t('Settings', '설정'), OneUiIcons.settings),
          _item(l.t('Help', '도움말'), OneUiIcons.help),
        ];
        return SamplePanel(
          api: widget.sample.api,
          preview: OneUiButton(
            label: l.t('Open menu', '메뉴 열기'),
            onPressed: () => showResult(
              showOneUiPopoutMenu<String>(
                context: context,
                header: Text(title),
                gridItems: grid ? tools : const [],
                listItems: items,
              ),
            ),
          ),
          options: [
            ToggleControl(
              l.t('Icon grid', '아이콘 그리드'),
              grid,
              (v) => setState(() => grid = v),
            ),
          ],
          code:
              '''showOneUiPopoutMenu<String>(
  context: context,
  header: Text(${literal(title)}),${grid ? '\n  gridItems: [\n${_menuSource(tools)}\n  ],' : ''}
  listItems: [
${_menuSource(items)}
  ],
)''',
        );
      case Sample.sheet:
        return _sheet(l);
      default:
        throw ArgumentError.value(widget.sample);
    }
  }

  OneUiMenuItem<String> _shortcut(String label, AssetImage image) =>
      OneUiMenuItem(value: label, label: label, iconImage: image);

  OneUiMenuItem<String> _item(
    String label,
    OneUiIconData icon, {
    bool destructive = false,
  }) => OneUiMenuItem(
    value: label,
    label: label,
    icon: icon,
    destructive: destructive,
  );

  String _menuIconSource(OneUiMenuItem<String> item) =>
      switch (item.iconImage) {
        AssetImage image =>
          'iconImage: AssetImage(${literal(image.assetName)})',
        _ => 'icon: OneUiIcons.${item.icon!.name}',
      };

  String _menuSource(
    List<OneUiMenuItem<String>> items, [
    String indent = '    ',
  ]) => items
      .map(
        (i) =>
            '''${indent}OneUiMenuItem(
$indent  value: ${literal(i.value)},
$indent  label: ${literal(i.label)},
$indent  ${_menuIconSource(i)},${i.destructive ? '\n$indent  destructive: true,' : ''}
$indent),''',
      )
      .join('\n');

  Widget _sheet(GalleryL10n l) {
    final title = l.t('Share with', '공유 대상');
    final items = <(String, AssetImage?)>[
      (
        l.t('Nearby share', '주변 기기 공유'),
        const AssetImage('assets/app_icons/quick-share.png'),
      ),
      (GalaxyApp.messages.title(l), GalaxyApp.messages.icon),
      (l.t('Copy link', '링크 복사'), null),
    ];
    return SamplePanel(
      api: widget.sample.api,
      preview: OneUiButton(
        label: l.t('Open sheet', '바텀 시트 열기'),
        onPressed: () => showResult(
          showOneUiBottomSheet<String>(
            context: context,
            style: style,
            builder: (ctx) => OneUiBottomSheet(
              title: title,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Wrap(
                  alignment: WrapAlignment.spaceEvenly,
                  runSpacing: 12,
                  children: [
                    for (final (name, image) in items)
                      OneUiTappable(
                        onTap: () => Navigator.pop(ctx, name),
                        child: SizedBox(
                          width: 104,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (image != null)
                                OneUiAppIcon.image(
                                  image: image,
                                  size: OneUiAppIconSize.small,
                                )
                              else
                                const OneUiAppIcon(
                                  size: OneUiAppIconSize.small,
                                  backgroundColor: Color(0xff19776f),
                                  icon: OneUiIcon(
                                    OneUiIcons.link,
                                    size: 28,
                                    color: OneUiColors.white,
                                  ),
                                ),
                              const SizedBox(height: 6),
                              Text(name, textAlign: TextAlign.center),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      options: [
        ChoiceControl(
          label: l.t('Style', '스타일'),
          values: OneUiBottomSheetStyle.values,
          value: style,
          name: (s) => switch (s) {
            OneUiBottomSheetStyle.legacy => l.t('Legacy', '레거시'),
            OneUiBottomSheetStyle.modern => l.t('Modern', '모던'),
            OneUiBottomSheetStyle.chooser => l.t('Chooser', '공유'),
          },
          onChanged: (v) => setState(() => style = v),
        ),
      ],
      code:
          '''showOneUiBottomSheet<String>(
  context: context,
  style: OneUiBottomSheetStyle.${style.name},
  builder: (ctx) => OneUiBottomSheet(
    title: ${literal(title)},
    child: SingleChildScrollView(
      child: Wrap(
        alignment: WrapAlignment.spaceEvenly,
        children: [
          for (final (name, image) in <(String, AssetImage?)>[
${items.map((item) => '            (${literal(item.$1)}, ${item.$2 == null ? 'null' : 'AssetImage(${literal(item.$2!.assetName)})'}),').join('\n')}
          ])
            if (image != null)
              OneUiAppIcon.image(
                image: image,
                size: OneUiAppIconSize.small,
                semanticsLabel: name,
                onTap: () => Navigator.pop(ctx, name),
              )
            else
              OneUiAppIcon(
                icon: const OneUiIcon(OneUiIcons.link, size: 28, color: OneUiColors.white),
                backgroundColor: const Color(0xff19776f),
                size: OneUiAppIconSize.small,
                semanticsLabel: name,
                onTap: () => Navigator.pop(ctx, name),
              ),
        ],
      ),
    ),
  ),
)''',
    );
  }
}
