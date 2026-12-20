import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../gallery_l10n.dart';
import '../gallery_page.dart';
import 'registry.dart';

class ComponentsHome extends StatefulWidget {
  const ComponentsHome({super.key});

  @override
  State<ComponentsHome> createState() => _ComponentsHomeState();
}

class _ComponentsHomeState extends State<ComponentsHome> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    final query = _search.text;
    final matches = Sample.find(query);
    return GalleryPage(
      title: l.tabComponents,
      search: OneUiSearchBar(
        key: const ValueKey('component-search'),
        controller: _search,
        compact: true,
        hintText: l.t('Search buttons, OneUiDialog', '다이얼로그, OneUiButton 검색'),
        showLeadingIcon: true,
        showVoiceIcon: false,
        clearLabel: l.t('Clear search', '검색어 지우기'),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) {
          if (matches.isNotEmpty &&
              (matches.length == 1 || matches.first.isExactMatch(query))) {
            final sample = matches.first;
            openGalleryRoute(
              context,
              sample.route,
              arguments: SampleVariant.resolve(sample, query: query),
            );
          }
        },
      ),
      trailingSliver: matches.isEmpty
          ? null
          : SliverList.separated(
              itemCount: matches.length,
              itemBuilder: (context, i) => _SampleRow(
                matches[i],
                variant: SampleVariant.resolve(matches[i], query: query),
              ),
              separatorBuilder: (_, _) => const SizedBox(height: 8),
            ),
      children: [
        if (Sample.normalize(query).isEmpty)
          GalleryGrid(
            spacing: GalleryPage.usableHeightOf(context) < 600 ? 6 : 10,
            children: [for (final group in Category.values) _GroupCard(group)],
          )
        else if (matches.isEmpty)
          Semantics(
            liveRegion: true,
            child: OneUiCard(
              child: Text(
                l.t(
                  'No matches. Try a component name or API.',
                  '검색 결과가 없습니다. 컴포넌트 이름이나 API로 검색해 보세요.',
                ),
                textAlign: TextAlign.center,
                style: OneUiTheme.of(context).textTheme.body,
              ),
            ),
          ),
      ],
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard(this.group);
  final Category group;

  @override
  Widget build(BuildContext context) {
    final title = group.title(GalleryL10n.of(context));
    final theme = OneUiTheme.of(context);
    final height = GalleryPage.usableHeightOf(context);
    final (padding, previewHeight) = switch (height) {
      < 545 => (4.0, 34.0),
      < 600 => (5.0, 40.0),
      < 700 => (9.0, 46.0),
      _ => (12.0, 58.0),
    };
    return OneUiCard(
      key: ValueKey('group-${group.name}'),
      semanticsLabel: title,
      padding: EdgeInsets.symmetric(vertical: padding, horizontal: 8),
      onTap: () => openGalleryRoute(context, group.route),
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: previewHeight,
              width: double.infinity,
              child: ExcludeFocus(
                child: IgnorePointer(
                  child: MediaQuery.withNoTextScaling(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _Miniature(group),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyEmphasised.copyWith(
                fontSize: 15,
                height: 1.3,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Miniature extends StatelessWidget {
  const _Miniature(this.group);
  final Category group;

  static void _ignore([bool? _]) {}

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    final c = OneUiTheme.of(context).colorScheme;
    final fill = c.primary.withValues(alpha: .12);
    Widget line(double width, {bool highlight = false}) => Container(
      width: width,
      height: 5,
      decoration: BoxDecoration(
        color: highlight
            ? c.primary
            : c.onSurfaceVariant.withValues(alpha: .32),
        borderRadius: OneUiRadius.pillBorder,
      ),
    );
    return switch (group) {
      Category.actions => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          OneUiButton(
            label: l.t('Cancel', '취소'),
            variant: OneUiButtonVariant.tonal,
            size: OneUiButtonSize.small,
            onPressed: _ignore,
          ),
          const SizedBox(width: 6),
          OneUiButton(
            label: l.t('Save', '저장'),
            size: OneUiButtonSize.small,
            onPressed: _ignore,
          ),
        ],
      ),
      Category.inputs => const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          OneUiCheckbox(value: true, onChanged: _ignore),
          SizedBox(width: 6),
          OneUiSwitch(value: true, onChanged: _ignore),
        ],
      ),
      Category.overlays => Container(
        width: 98,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          color: c.background,
          border: Border.all(color: c.border, width: .6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            line(46),
            const SizedBox(height: 5),
            line(68),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [line(20, highlight: true), line(20, highlight: true)],
            ),
          ],
        ),
      ),
      Category.navigation => Container(
        padding: const EdgeInsets.fromLTRB(5, 5, 12, 5),
        decoration: BoxDecoration(
          color: c.background,
          borderRadius: OneUiRadius.pillBorder,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                color: fill,
                borderRadius: OneUiRadius.pillBorder,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: OneUiIcon(OneUiIcons.home, color: c.primary, size: 19),
            ),
            const SizedBox(width: 10),
            const OneUiIcon(OneUiIcons.search, size: 19),
            const SizedBox(width: 12),
            const OneUiIcon(OneUiIcons.profile, size: 19),
          ],
        ),
      ),
      Category.cards => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(shape: BoxShape.circle, color: fill),
            child: OneUiIcon(OneUiIcons.profile, color: c.primary, size: 20),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [line(64), const SizedBox(height: 7), line(43)],
          ),
        ],
      ),
      Category.feedback => const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          OneUiCircularProgressIndicator(value: .73, size: 34, strokeWidth: 4),
          SizedBox(width: 12),
          SizedBox(
            width: 68,
            child: OneUiLinearProgressIndicator(value: .62, minHeight: 6),
          ),
        ],
      ),
    };
  }
}

class CategoryPage extends StatelessWidget {
  const CategoryPage(this.group, {super.key});
  final Category group;

  @override
  Widget build(BuildContext context) => GalleryPage(
    title: group.title(GalleryL10n.of(context)),
    children: [SampleList(group.samples)],
  );
}

class SampleList extends StatelessWidget {
  const SampleList(this.samples, {super.key, this.app});
  final GalaxyApp? app;
  final Iterable<Sample> samples;

  @override
  Widget build(BuildContext context) => OneUiCardGroup(
    children: [
      for (final sample in samples)
        _SampleRow(sample, variant: SampleVariant.resolve(sample, app: app)),
    ],
  );
}

class _SampleRow extends StatelessWidget {
  const _SampleRow(this.sample, {this.variant});
  final Sample sample;
  final SampleVariant? variant;

  @override
  Widget build(BuildContext context) => OneUiListTile(
    key: ValueKey('sample-${sample.name}'),
    title: sample.title(GalleryL10n.of(context)),
    subtitle: variant?.api ?? sample.api,
    trailing: const OneUiChevron(),
    onTap: () => openGalleryRoute(context, sample.route, arguments: variant),
  );
}
