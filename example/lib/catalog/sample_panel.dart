import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../gallery_l10n.dart';
import 'controls.dart';

/// Source literals must survive quotes, newlines and Dart interpolation.
String literal(String value) =>
    jsonEncode(value)
        .replaceAll(r'$', r'\$')
        .replaceAll('\u2028', r'\u2028')
        .replaceAll('\u2029', r'\u2029');

class SamplePanel extends StatelessWidget {
  const SamplePanel({
    super.key,
    required this.preview,
    required this.code,
    required this.api,
    this.options = const [],
    this.padding = const EdgeInsets.all(18),
  });

  final String api;
  final Widget preview;
  final List<Widget> options;
  final String code;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OneUiCard(
          key: const ValueKey('live-preview'),
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: padding,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 72),
                  child: Center(child: preview),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                child: Text(
                  api,
                  key: const ValueKey('preview-api'),
                  textAlign: TextAlign.center,
                  style: OneUiTheme.of(context).textTheme.labelMedium.copyWith(
                    color: OneUiTheme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (options.isNotEmpty) ...[
          OneUiSectionHeader(title: l.t('Options', '옵션')),
          OneUiCardGroup(children: options),
        ],
        OneUiSectionHeader(
          title: l.t('Dart code', 'Dart 코드'),
          padding: const EdgeInsets.fromLTRB(18, 4, 4, 0),
          trailing: OneUiIconButton(
            key: const ValueKey('copy-code'),
            icon: OneUiIcons.copyOutline,
            iconSize: 21,
            tooltip: l.t('Copy code', '코드 복사'),
            onPressed: () => copyToClipboard(context, code),
          ),
        ),
        _SourceCode(code),
      ],
    );
  }
}

class _SourceCode extends StatefulWidget {
  const _SourceCode(this.code);
  final String code;
  @override
  State<_SourceCode> createState() => _SourceCodeState();
}

class _SourceCodeState extends State<_SourceCode> {
  static const previewLines = 9;
  bool expanded = false;
  final horizontal = ScrollController(keepScrollOffset: false);
  @override
  void didUpdateWidget(_SourceCode oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.code != oldWidget.code &&
        horizontal.hasClients &&
        horizontal.offset != 0) {
      horizontal.jumpTo(0);
    }
  }

  @override
  void dispose() {
    horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    final theme = OneUiTheme.of(context);
    final long = widget.code.split('\n').length > previewLines;
    return OneUiCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RawScrollbar(
            controller: horizontal,
            thumbVisibility: true,
            thumbColor: theme.colorScheme.onSurfaceVariant.withValues(
              alpha: .38,
            ),
            thickness: 3,
            radius: const Radius.circular(2),
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 8),
              scrollDirection: Axis.horizontal,
              controller: horizontal,
              child: Text(
                widget.code,
                key: const ValueKey('sample-code'),
                maxLines: long && !expanded ? previewLines : null,
                overflow: TextOverflow.clip,
                softWrap: false,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontFamilyFallback: OneUiTypography.fontFamilyFallback,
                  fontSize: 13,
                  height: 1.55,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ),
          if (long) ...[
            const SizedBox(height: 8),
            Center(
              child: OneUiButton(
                key: const ValueKey('expand-code'),
                label: expanded
                    ? l.t('Collapse', '접기')
                    : l.t('Show full code', '전체 코드 보기'),
                icon: expanded ? OneUiIcons.arrowUp : OneUiIcons.arrowDown,
                size: OneUiButtonSize.small,
                variant: OneUiButtonVariant.text,
                onPressed: () {
                  if (expanded && horizontal.hasClients) horizontal.jumpTo(0);
                  setState(() => expanded = !expanded);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String jsonEncodeLabels(List<String> values) =>
    values.map(literal).toList().toString();
