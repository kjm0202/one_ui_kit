import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import 'galaxy_demo_navigation.dart';

Future<T?> pushGalaxyScreen<T>(BuildContext context, Widget screen) =>
    Navigator.of(context).push<T>(
      OneUiPageRoute<T>(builder: (_) => GalaxyDemoNavigation(child: screen)),
    );

class GalaxyScreen extends StatelessWidget {
  const GalaxyScreen({
    super.key,
    required this.title,
    required Widget this.body,
    this.actions = const [],
    this.bottom,
    this.fab,
    this.showAppBar = true,
    this.showBack = true,
    this.insetToolbar = false,
    this.showTitle = true,
    this.titleStyle,
    this.toolbarHeight,
    this.extendBody = false,
    this.edgeToEdgeList = false,
    this.surfaceColor,
    this.backdrop,
  }) : _list = null,
       toolbarContent = null,
       expandedTitle = null,
       headingSubtitle = null,
       headingLeading = null;

  const GalaxyScreen.viewing({
    super.key,
    required this.title,
    required List<Widget> children,
    this.actions = const [],
    this.bottom,
    this.fab,
    this.surfaceColor,
    this.headingSubtitle,
    this.expandedTitle,
    this.headingLeading,
    this.toolbarContent,
  }) : body = null,
       _list = children,
       titleStyle = null,
       toolbarHeight = null,
       showAppBar = false,
       showBack = false,
       insetToolbar = false,
       showTitle = false,
       extendBody = false,
       edgeToEdgeList = false,
       backdrop = null;

  final String title;
  final Widget? body;
  final List<Widget>? _list;
  final List<Widget> actions;
  final Widget? bottom;
  final Widget? fab;
  final bool showAppBar;
  final bool showBack;
  final bool insetToolbar;
  final Widget? expandedTitle;
  final bool showTitle;
  final TextStyle? titleStyle;
  final double? toolbarHeight;
  final bool extendBody;
  final bool edgeToEdgeList;
  final Color? surfaceColor;
  final Widget? backdrop;
  final String? headingSubtitle;
  final Widget? headingLeading;
  final Widget? toolbarContent;

  @override
  Widget build(BuildContext context) {
    // An uncollapsed home toolbar (My Files) has a 28 dp title inset.
    // OneUiTopAppBar already adds 6 dp when the leading slot is empty.
    final homeTitle = showAppBar && showTitle && !showBack;
    final tall = MediaQuery.sizeOf(context).height >= 442;
    final back = showAppBar && showBack && ModalRoute.canPopOf(context) == true
        ? OneUiIconButton(
            key: const ValueKey('galaxy-demo-back'),
            icon: OneUiIcons.back,
            tooltip: '뒤로',
            onPressed: () => Navigator.maybePop(context),
          )
        : null;
    final list = _list;
    final content = list == null
        ? body!
        : OneUiCollapsingList(
            title: title,
            subtitle: headingSubtitle,
            expandedTitle: expandedTitle,
            leading: headingLeading,
            toolbarContent: toolbarContent,
            actions: actions,
            bottomPadding: fab != null ? 96 : 24,
            children: list,
          );
    final scaffold = OneUiScaffold(
      useSafeArea: !edgeToEdgeList,
      extendBody: extendBody,
      appBar: showAppBar
          ? OneUiTopAppBar(
              title: showTitle && titleStyle == null ? title : null,
              titleWidget: showTitle && titleStyle != null
                  ? Text(title, style: titleStyle)
                  : null,
              style: OneUiTopAppBarStyle.legacy,
              height:
                  toolbarHeight ??
                  (homeTitle || insetToolbar ? (tall ? 64 : 56) : 60),
              leadingTitleGap: insetToolbar ? 0 : 10,
              padding: homeTitle
                  ? EdgeInsetsDirectional.fromSTEB(22, tall ? 4 : 0, 10, 0)
                  : EdgeInsetsDirectional.fromSTEB(
                      10,
                      insetToolbar && tall ? 4 : 0,
                      10,
                      0,
                    ),
              leading: back,
              automaticallyImplyLeading: false,
              actions: actions,
            )
          : null,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: SizedBox.expand(child: content),
        ),
      ),
      bottomNavigationBar: bottom,
      floatingActionButton: fab,
    );
    final background = backdrop == null
        ? surfaceColor
        : const Color(0x00000000);
    final theme = OneUiTheme.of(context);
    // Keep the same parents when switching between a gradient and a plain
    // tab. Replacing the scaffold would discard timers and scroll positions.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      namesRoute: true,
      label: title,
      child: Stack(
        fit: StackFit.expand,
        children: [
          backdrop ?? const SizedBox.shrink(),
          OneUiTheme(
            data: background == null
                ? theme
                : theme.copyWith(
                    colorScheme: theme.colorScheme.copyWith(
                      background: background,
                    ),
                  ),
            child: scaffold,
          ),
        ],
      ),
    );
  }
}

// Move only the glyph so the entire 40 dp action stays tappable.
class GalaxyToolbarIcon extends StatelessWidget {
  const GalaxyToolbarIcon.more({super.key})
    : _icon = OneUiIcons.toolbarMore,
      _size = 24,
      _inset = 4.4;

  const GalaxyToolbarIcon.addCity({super.key})
    : _icon = OneUiIcons.add,
      _size = 24.5,
      _inset = 1 / 3;

  final OneUiIconData _icon;
  final double _size;
  final double _inset;

  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: Offset(
      Directionality.of(context) == TextDirection.ltr ? -_inset : _inset,
      0,
    ),
    child: OneUiIcon(_icon, size: _size),
  );
}

class GalaxyList extends StatelessWidget {
  const GalaxyList({
    super.key,
    required this.children,
    this.reserveFab = false,
    this.padding,
  });

  final List<Widget> children;
  final bool reserveFab;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => ListView(
    padding: padding ?? EdgeInsets.fromLTRB(16, 12, 16, reserveFab ? 96 : 24),
    children: children,
  );
}

class GalaxyIntro extends StatelessWidget {
  const GalaxyIntro({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
  });

  final String title;
  final String subtitle;
  final OneUiIconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    return OneUiCard(
      color: Color.alphaBlend(
        accent.withValues(alpha: theme.isDark ? .18 : .09),
        theme.colorScheme.containerBackground,
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: theme.textTheme.heading),
                ),
                const SizedBox(height: 6),
                Text(subtitle, style: theme.textTheme.body),
              ],
            ),
          ),
          const SizedBox(width: 12),
          GalaxyGlyph(icon: icon, accent: accent, size: 52),
        ],
      ),
    );
  }
}

class GalaxyGlyph extends StatelessWidget {
  const GalaxyGlyph({
    super.key,
    required this.icon,
    required this.accent,
    this.size = 40,
  });

  final OneUiIconData icon;
  final Color accent;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = OneUiTheme.of(context).isDark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: dark ? .22 : .12),
        borderRadius: BorderRadius.circular(size * .32),
      ),
      alignment: Alignment.center,
      child: OneUiIcon(
        icon,
        size: size * .52,
        color: dark ? Color.lerp(accent, OneUiColors.white, .5) : accent,
      ),
    );
  }
}

class GalaxyEmpty extends StatelessWidget {
  const GalaxyEmpty({
    super.key,
    required this.text,
    this.icon = OneUiIcons.search,
    this.style,
  });

  final String text;
  final OneUiIconData icon;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          OneUiIcon(icon, size: 32, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.body.merge(style),
          ),
        ],
      ),
    );
  }
}

String galaxyDate(DateTime date) => '${date.year}년 ${date.month}월 ${date.day}일';

String galaxyDigits(int value) => value.toString().padLeft(2, '0');
