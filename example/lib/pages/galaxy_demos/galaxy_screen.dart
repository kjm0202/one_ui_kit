import 'dart:ui' as ui;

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
            adaptiveHeader: true,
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

/// The two apps share a 56dp target and elevation 4, but their source
/// drawables have different viewports, paint styles and intrinsic sizes.
class GalaxyComposeButton extends StatelessWidget {
  const GalaxyComposeButton.messages({super.key, required this.onPressed})
    : _notes = false;
  const GalaxyComposeButton.notes({super.key, required this.onPressed})
    : _notes = true;

  final VoidCallback onPressed;
  final bool _notes;

  @override
  Widget build(BuildContext context) {
    final dark = OneUiTheme.of(context).isDark;
    return OneUiTappable(
      shape: const CircleBorder(),
      semanticsLabel: _notes ? '노트 작성' : '메시지 작성',
      onTap: onPressed,
      child: PhysicalModel(
        color: _notes
            ? (dark ? const Color(0xFF3A3A3A) : const Color(0xFFFCFCFC))
            : (dark ? const Color(0xFF3A3A3D) : const Color(0xFFFCFCFF)),
        shape: BoxShape.circle,
        elevation: 4,
        child: CustomPaint(
          size: const Size.square(56),
          painter: _ComposeGlyph(_notes, dark),
        ),
      ),
    );
  }
}

class _ComposeGlyph extends CustomPainter {
  const _ComposeGlyph(this.notes, this.dark);
  final bool notes, dark;

  // Messages fab_layout/fab: center the 28dp drawable, retaining the
  // independent stroke widths for the speech bubble and plus sign.
  static const _message = OneUiIconData(
    name: 'orc_fab_ic_add',
    viewBoxWidth: 26,
    viewBoxHeight: 26,
    paths: [
      'M15.887,20.861C15.005,20.955 14.074,20.988 13.111,20.988C12.164,20.988 11.247,20.956 10.378,20.866C9.136,22.031 7.862,22.734 6.557,22.976C6.143,23.053 5.936,22.945 6.173,22.628L6.335,22.403C6.534,22.107 6.756,21.695 6.848,21.156C6.929,20.678 6.891,20.261 6.731,19.905C6.235,19.659 5.779,19.357 5.369,18.989C3.891,17.665 3,15.5 3,11.994C3,8.488 3.89,6.323 5.369,4.999C7.146,3.406 9.773,3.03 12.724,3.002L13.111,3C16.219,3 18.999,3.337 20.853,4.999C22.332,6.323 23.222,8.488 23.222,11.994C23.222,12.913 23.161,13.74 23.044,14.484',
      'M18.944,20.023L24,20.023',
      'M21.472,22.523L21.472,17.523',
    ],
  );
  // Notes note_fab_selector draws this foreground across the whole button.
  static const _note = OneUiIconData(
    name: 'ic_fab',
    viewBoxWidth: 56,
    viewBoxHeight: 56,
    paths: [
      'M28.598,18.521C29.046,18.521 29.41,18.885 29.41,19.333C29.41,19.782 29.046,20.146 28.598,20.146H21.5C20.752,20.146 20.146,20.752 20.146,21.5V34.5C20.146,35.248 20.752,35.854 21.5,35.854H34.5C35.248,35.854 35.854,35.248 35.854,34.5V27.529C35.854,27.08 36.218,26.717 36.667,26.717C37.115,26.717 37.479,27.08 37.479,27.529V34.5C37.479,36.145 36.145,37.479 34.5,37.479H21.5C19.855,37.479 18.521,36.145 18.521,34.5V21.5C18.521,19.855 19.855,18.521 21.5,18.521H28.598Z',
      'M35.357,24.153L29.252,30.225C29.052,30.423 28.804,30.567 28.533,30.644L24.963,31.649C24.878,31.673 24.788,31.674 24.702,31.652C24.437,31.582 24.278,31.31 24.348,31.045L25.29,27.454C25.365,27.168 25.515,26.908 25.724,26.7L31.844,20.615L35.357,24.153Z',
      'M33.508,18.962C34.153,18.32 35.197,18.32 35.842,18.962L37.03,20.144C37.032,20.146 37.035,20.148 37.037,20.15C37.681,20.798 37.678,21.847 37.03,22.491L36.51,23.007L32.997,19.469L33.508,18.962Z',
    ],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    canvas.save();
    canvas.scale(size.width / 56, size.height / 56);
    if (notes) {
      paint.shader = ui.Gradient.linear(
        const Offset(21.704, 21.734),
        const Offset(21.704, 34.366),
        const [Color(0xFFFF4343), Color(0xFFDD0000)],
      );
      for (final path in _note.parsedPaths) {
        canvas.drawPath(path, paint);
      }
    } else {
      canvas.translate(14, 14);
      canvas.scale(28 / 26);
      paint
        ..color = dark ? const Color(0xFFFAFAFF) : const Color(0xFF010102)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      for (final (index, path) in _message.parsedPaths.indexed) {
        canvas.drawPath(path, paint..strokeWidth = index == 0 ? 1.62 : 1.296);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ComposeGlyph oldDelegate) =>
      oldDelegate.notes != notes || oldDelegate.dark != dark;
}
