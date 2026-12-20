import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import 'gallery_l10n.dart';

/// A catalog page with the Galaxy Settings viewing area and a pinned title.
class GalleryPage extends StatefulWidget {
  const GalleryPage({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.search,
    this.preview,
    this.trailingSliver,
  });

  final String title;
  final String? subtitle;
  final OneUiSearchBar? search;

  /// A stateful demo that must stay mounted while the app links scroll by.
  final Widget? preview;
  final List<Widget> children;
  final Widget? trailingSliver;

  /// The safe window height remains stable while the keyboard opens.
  static double usableHeightOf(BuildContext context) {
    final insets =
        OneUiScaffoldGeometry.maybeOf(context)?.viewPadding ??
        MediaQuery.viewPaddingOf(context);
    return MediaQuery.heightOf(context) - insets.vertical;
  }

  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  final _controller = OneUiHeaderScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _revealSearch(double extent) {
    if (!_controller.hasClients || _controller.offset == extent) return;
    if (OneUiMotion.reduceMotionOf(context)) {
      _controller.jumpTo(extent);
    } else {
      _controller.animateTo(
        extent,
        duration: OneUiMotion.normal,
        curve: OneUiMotion.standard,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final metrics = OneUiAppBarMetrics.of(context);
    final canPop = ModalRoute.canPopOf(context) ?? false;
    final compact = OneUiBreakpoints.isCompact(context);
    final toolbar = metrics.toolbarHeight;
    // Keep the three tabs aligned. On short phones, cap the viewing area
    // at the S25 proportion to leave space for search and the preview grids.
    final usableHeight = GalleryPage.usableHeightOf(context);
    final extent = compact && !canPop
        ? (usableHeight * .34 - toolbar - metrics.topPadding).clamp(
            0.0,
            metrics.collapseExtent,
          )
        : metrics.collapseExtent;
    const inset = EdgeInsets.symmetric(horizontal: 16);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: CustomScrollView(
          controller: _controller,
          // Build app links about a row ahead, after the live preview and
          // its code. Decoding every related app icon delayed the first frame.
          scrollCacheExtent: widget.preview == null
              ? null
              : const ScrollCacheExtent.pixels(80),
          physics: OneUiHeaderScrollPhysics(collapseExtent: extent),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            OneUiSliverAppBar(
              title: widget.title,
              // Let multi-word headings wrap. Keep a single enlarged word
              // such as “Components” together at accessibility text sizes.
              expandedTitle:
                  !widget.title.contains(' ') &&
                      MediaQuery.textScalerOf(context).scale(34) > 34
                  ? FittedBox(fit: BoxFit.scaleDown, child: Text(widget.title))
                  : null,
              expandedSubtitle: widget.subtitle,
              expandedHeight: toolbar + extent,
              collapsedHeight: toolbar,
              topInset: metrics.topPadding,
              preserveCollapseWhenFixed: true,
              controlsBelowHeader: true,
              hideTitleWhenScrolled: false,
              automaticallyImplyLeading: false,
              leading: canPop
                  ? OneUiIconButton(
                      icon: OneUiIcons.back,
                      tooltip: GalleryL10n.of(context).t('Back', '뒤로'),
                      onPressed: () => Navigator.maybePop(context),
                    )
                  : null,
            ),
            if (widget.preview case final preview?)
              SliverPadding(
                padding: inset,
                sliver: SliverToBoxAdapter(
                  child: RepaintBoundary(child: preview),
                ),
              ),
            SliverPadding(
              padding: inset,
              sliver: SliverList.list(
                children: [
                  if (widget.search case final search?)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: usableHeight < 600 ? 10 : 14,
                      ),
                      child: Focus(
                        canRequestFocus: false,
                        onFocusChange: (focused) {
                          if (focused) _revealSearch(extent);
                        },
                        child: search,
                      ),
                    ),
                  if (extent == 0 && widget.subtitle != null)
                    Text(
                      widget.subtitle!,
                      style: OneUiTheme.of(context).textTheme.labelLarge,
                      textAlign: TextAlign.center,
                    ),
                  ...widget.children,
                ],
              ),
            ),
            if (widget.trailingSliver case final sliver?)
              SliverPadding(padding: inset, sliver: sliver),
            SliverLayoutBuilder(
              builder: (_, constraints) {
                // Even a single card or an empty search can collapse fully.
                final remaining =
                    constraints.viewportMainAxisExtent +
                    extent -
                    constraints.precedingScrollExtent;
                return SliverToBoxAdapter(
                  child: SizedBox(
                    height: remaining.clamp(
                      compact ? 106.0 : 26.0,
                      double.infinity,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

void openGalleryRoute(BuildContext context, String route, {Object? arguments}) {
  // Clear the field itself so a popped route does not reopen the keyboard.
  FocusManager.instance.primaryFocus?.unfocus();
  Navigator.of(context).pushNamed(route, arguments: arguments);
}

/// Groups cells by available width, without forcing a fixed text height.
class GalleryGrid extends StatelessWidget {
  const GalleryGrid({
    super.key,
    required this.children,
    this.minimumWidth = 138,
    this.maxColumns = 3,
    this.spacing = 10,
  });
  final List<Widget> children;
  final double minimumWidth;
  final int maxColumns;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        final min = minimumWidth * scale.clamp(1.0, 2.0);
        final columns = ((constraints.maxWidth + spacing) / (min + spacing))
            .floor()
            .clamp(1, maxColumns);
        final width =
            (constraints.maxWidth - (columns - 1) * spacing) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

/// A compact caption and optional value for a showcased control.
class GalleryShowcaseLabel extends StatelessWidget {
  const GalleryShowcaseLabel({
    super.key,
    required this.title,
    this.value,
    this.bottomSpacing = 8,
  }) : assert(bottomSpacing >= 0);

  final String title;
  final String? value;
  final double bottomSpacing;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final style = theme.textTheme.labelMedium.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: bottomSpacing),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(title, style: style)),
          if (value case final text?) ...[
            const SizedBox(width: 12),
            Flexible(
              child: Text(text, style: style, textAlign: TextAlign.end),
            ),
          ],
        ],
      ),
    );
  }
}

/// A single padded row for controls inside a [OneUiCardGroup]. Keep the label
/// and its control together in [child] so no divider is inserted between them.
class GalleryCardBlock extends StatelessWidget {
  const GalleryCardBlock({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.fromLTRB(18, 14, 18, 14), child: child);
}
