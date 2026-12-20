import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../gallery_l10n.dart';
import '../gallery_page.dart';
import 'controls.dart';

enum StyleSection {
  colors(
    'Colors',
    '색상',
    'Light and dark palettes',
    '라이트와 다크 팔레트',
    OneUiIcons.palette,
  ),
  typography(
    'Typography',
    '타이포그래피',
    'Titles, body and labels',
    '제목과 본문, 보조 텍스트',
    OneUiIcons.note,
  ),
  corners(
    'Corners',
    '모서리',
    'Cards, dialogs and sheets',
    '카드와 팝업의 곡률',
    OneUiIcons.appsOutline,
  ),
  spacing(
    'Spacing',
    '간격',
    'Insets and dimensions',
    '여백과 기본 크기',
    OneUiIcons.tune,
  ),
  effects(
    'Shadows & blur',
    '그림자와 블러',
    'Elevation and glass surfaces',
    '높이와 반투명 효과',
    OneUiIcons.brightness,
  ),
  icons(
    'Icons',
    '아이콘',
    'Browse and copy icons',
    '아이콘 검색과 이름 복사',
    OneUiIcons.grid,
  ),
  motion(
    'Motion',
    '모션',
    'Durations and curves',
    '전환 시간과 가속도 곡선',
    OneUiIcons.timer,
  );

  const StyleSection(this.en, this.ko, this.enHint, this.koHint, this.icon);
  final String en, ko, enHint, koHint;
  final OneUiIconData icon;
  String title(GalleryL10n l) => l.t(en, ko);
  String get route => this == icons ? '/icons' : '/styles/$name';
}

class StylesPage extends StatelessWidget {
  const StylesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    final c = OneUiTheme.of(context).colorScheme;
    return GalleryPage(
      title: l.tabStyles,
      children: [
        OneUiCardGroup(
          children: [
            OneUiListTile(
              key: const ValueKey('preview-settings'),
              title: l.settings,
              subtitle: l.t(
                'Theme, accent color and language',
                '화면 모드, 강조 색상, 언어',
              ),
              leading: OneUiIcon(OneUiIcons.settingsOutline, color: c.primary),
              trailing: const OneUiChevron(),
              onTap: () => openGalleryRoute(context, '/preview-settings'),
            ),
            for (final section in StyleSection.values)
              OneUiListTile(
                key: ValueKey('style-${section.name}'),
                title: section.title(l),
                subtitle: l.t(section.enHint, section.koHint),
                leading: OneUiIcon(section.icon, color: c.primary),
                trailing: const OneUiChevron(),
                onTap: () => openGalleryRoute(context, section.route),
              ),
          ],
        ),
      ],
    );
  }
}

class StylePage extends StatelessWidget {
  const StylePage(this.section, {super.key})
    : assert(section != StyleSection.icons);
  final StyleSection section;

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    final theme = OneUiTheme.of(context);
    final t = theme.textTheme;
    return GalleryPage(
      title: section.title(l),
      children: switch (section) {
        StyleSection.colors => [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              l.t(
                'Tap a color to copy its hex value.',
                '색상을 누르면 HEX 값이 복사됩니다.',
              ),
              style: t.labelLarge.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          GalleryGrid(
            minimumWidth: 280,
            maxColumns: 2,
            children: [
              _Palette(
                l.t('Light', '라이트'),
                OneUiColorScheme.light(primary: theme.colorScheme.primary),
              ),
              _Palette(
                l.t('Dark', '다크'),
                OneUiColorScheme.dark(primary: theme.colorScheme.primary),
              ),
            ],
          ),
        ],
        StyleSection.typography => [
          OneUiCardGroup(
            children: [
              for (final item in <String, TextStyle>{
                'title': t.title,
                'heading': t.heading,
                'subtitle': t.subtitle,
                'subheading': t.subheading,
                'subheadingEmphasised': t.subheadingEmphasised,
                'body': t.body,
                'bodyEmphasised': t.bodyEmphasised,
                'labelLarge': t.labelLarge,
                'labelMedium': t.labelMedium,
                'labelSmall': t.labelSmall,
                'caption': t.caption,
              }.entries)
                OneUiListTile(
                  titleWidget: Text(
                    l.t('One UI Kit · Aa 123', '가나다 · Aa 123'),
                    style: item.value,
                  ),
                  subtitle:
                      '${item.key} · ${_number(item.value.fontSize!)} sp · ${item.value.fontWeight?.value ?? 400}',
                  onTap: () => copyToClipboard(
                    context,
                    'OneUiTheme.of(context).textTheme.${item.key}',
                  ),
                ),
            ],
          ),
        ],
        StyleSection.corners => [
          _Measures('OneUiRadius', const {
            'xs': OneUiRadius.xs,
            'sm': OneUiRadius.sm,
            'md': OneUiRadius.md,
            'card': OneUiRadius.card,
            'dialog': OneUiRadius.dialog,
            'popup': OneUiRadius.popup,
            'sheet': OneUiRadius.sheet,
            'pill': OneUiRadius.pill,
          }, rounded: true),
        ],
        StyleSection.spacing => [
          _Measures('OneUiSpacing', const {
            'xxs': OneUiSpacing.xxs,
            'xs': OneUiSpacing.xs,
            'sm': OneUiSpacing.sm,
            'md': OneUiSpacing.md,
            'lg': OneUiSpacing.lg,
            'xl': OneUiSpacing.xl,
            'xxl': OneUiSpacing.xxl,
            'pageHorizontal': OneUiSpacing.pageHorizontal,
            'sectionGap': OneUiSpacing.sectionGap,
            'listTileMinHeight': OneUiSpacing.listTileMinHeight,
            'topBarHeight': OneUiSpacing.topBarHeight,
            'appBarExtendedTitlePadding':
                OneUiSpacing.appBarExtendedTitlePadding,
            'appBarExtendedTitleSubtitleGap':
                OneUiSpacing.appBarExtendedTitleSubtitleGap,
            'navigationBarHeight': OneUiSpacing.navigationBarHeight,
            'navigationIconOnlyModeHeight':
                OneUiSpacing.navigationIconOnlyModeHeight,
            'navigationIconModeHeight': OneUiSpacing.navigationIconModeHeight,
            'navigationIconSize': OneUiSpacing.navigationIconSize,
            'listDividerInset': OneUiSpacing.listDividerInset,
            'floatingNavHeight': OneUiSpacing.floatingNavHeight,
            'floatingNavMaxWidth': OneUiSpacing.floatingNavMaxWidth,
            'floatingPaneRadius': OneUiSpacing.floatingPaneRadius,
            'menuPopupMaxHeight': OneUiSpacing.menuPopupMaxHeight,
            'enlargedHeaderHeight': OneUiSpacing.enlargedHeaderHeight,
            'fadingEdgeTopHeight': OneUiSpacing.fadingEdgeTopHeight,
            'fadingEdgeBottomHeight': OneUiSpacing.fadingEdgeBottomHeight,
            'fadingEdgeBottomPadding': OneUiSpacing.fadingEdgeBottomPadding,
            'fadingEdgeExtraTopHeight': OneUiSpacing.fadingEdgeExtraTopHeight,
            'fadingEdgeExtraBottomHeight':
                OneUiSpacing.fadingEdgeExtraBottomHeight,
            'fadingEdgeOnNaviBarBottomHeight':
                OneUiSpacing.fadingEdgeOnNaviBarBottomHeight,
            'fadingEdgeOnNaviBarBottomHeightWithTaskBar':
                OneUiSpacing.fadingEdgeOnNaviBarBottomHeightWithTaskBar,
            'fadingEdgeOnNaviBarExtraBottomHeight':
                OneUiSpacing.fadingEdgeOnNaviBarExtraBottomHeight,
            'fadingEdgeOnStatusBarExtraTopHeight':
                OneUiSpacing.fadingEdgeOnStatusBarExtraTopHeight,
            'fadingEdgeOnStatusBarTopHeight':
                OneUiSpacing.fadingEdgeOnStatusBarTopHeight,
          }),
        ],
        StyleSection.effects => [const _Effects()],
        StyleSection.motion => [const _Motion()],
        StyleSection.icons => throw StateError('Use the icon browser'),
      },
    );
  }
}

String _number(double v) => v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1);
String hexValue(Color color) {
  final argb = color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase();
  return '#${argb.startsWith('FF') ? argb.substring(2) : argb}';
}

class _Palette extends StatelessWidget {
  const _Palette(this.title, this.palette);
  final String title;
  final OneUiColorScheme palette;

  @override
  Widget build(BuildContext context) {
    final c = palette;
    return OneUiCardGroup(
      header: title,
      children: [
        for (final item in <String, Color>{
          'primary': c.primary,
          'onPrimary': c.onPrimary,
          'secondary': c.secondary,
          'secondaryMuted': c.secondaryMuted,
          'background': c.background,
          'containerBackground': c.containerBackground,
          'foreground': c.foreground,
          'component': c.component,
          'onSurface': c.onSurface,
          'onSurfaceVariant': c.onSurfaceVariant,
          'divider': c.divider,
          'border': c.border,
          'nav': c.nav,
          'navSelected': c.navSelected,
          'blurTint': c.blurTint,
          'scrim': c.scrim,
          'pressedOverlay': c.pressedOverlay,
          'listRipple': c.listRipple,
          'hoverOverlay': c.hoverOverlay,
          'error': c.error,
          'onError': c.onError,
          'cameraAccent': c.cameraAccent,
        }.entries)
          OneUiListTile(
            key: ValueKey('${c.brightness.name}-${item.key}'),
            leading: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: item.value,
                borderRadius: OneUiRadius.smBorder,
                border: Border.all(
                  color: OneUiTheme.of(context).colorScheme.border,
                ),
              ),
            ),
            title: item.key,
            subtitle: hexValue(item.value),
            onTap: () => copyToClipboard(context, hexValue(item.value)),
          ),
      ],
    );
  }
}

class _Measures extends StatelessWidget {
  const _Measures(this.api, this.tokens, {this.rounded = false});
  final String api;
  final Map<String, double> tokens;
  final bool rounded;
  @override
  Widget build(BuildContext context) {
    final color = OneUiTheme.of(context).colorScheme.primary;
    return OneUiCardGroup(
      children: [
        for (final item in tokens.entries)
          OneUiListTile(
            title: item.key,
            subtitle: '${_number(item.value)} dp',
            trailing: Container(
              width: rounded ? 84 : item.value.clamp(4, 86).toDouble(),
              height: rounded ? 68 : 12,
              decoration: BoxDecoration(
                color: color.withValues(alpha: rounded ? .16 : .7),
                borderRadius: BorderRadius.circular(rounded ? item.value : 3),
                border: rounded ? Border.all(color: color) : null,
              ),
            ),
            onTap: () => copyToClipboard(context, '$api.${item.key}'),
          ),
      ],
    );
  }
}

class _Effects extends StatelessWidget {
  const _Effects();
  @override
  Widget build(BuildContext context) {
    final t = OneUiTheme.of(context);
    final l = GalleryL10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final elevation in OneUiElevation.values)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 8, 12, 20),
            decoration: BoxDecoration(
              color: t.colorScheme.containerBackground,
              borderRadius: OneUiRadius.cardBorder,
              boxShadow: elevation.shadowsFor(t.brightness),
            ),
            child: OneUiListTile(
              title: 'OneUiElevation.${elevation.name}',
              subtitle: '${_number(elevation.dp)} dp',
              onTap: () =>
                  copyToClipboard(context, 'OneUiElevation.${elevation.name}'),
            ),
          ),
        OneUiSectionHeader(
          title: t.blurEnabled
              ? l.t('Blur', '블러')
              : l.t('Blur is off in preview settings', '미리보기 설정에서 블러가 꺼져 있습니다'),
        ),
        for (final entry in const {
          'subtleSigma': OneUiBlur.subtleSigma,
          'navigationSigma': OneUiBlur.navigationSigma,
          'sigma': OneUiBlur.sigma,
        }.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ClipRRect(
              borderRadius: OneUiRadius.cardBorder,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      'assets/gallery/forest.jpg',
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: OneUiBlurSurface(
                      sigma: entry.value,
                      color: t.colorScheme.containerBackground.withValues(
                        alpha: .68,
                      ),
                      child: OneUiListTile(
                        standalone: false,
                        title: entry.key,
                        subtitleStyle: t.textTheme.labelMedium.copyWith(
                          color: t.colorScheme.onSurface,
                        ),
                        subtitle: 'σ = ${_number(entry.value)}',
                        onTap: () =>
                            copyToClipboard(context, 'OneUiBlur.${entry.key}'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Motion extends StatefulWidget {
  const _Motion();
  @override
  State<_Motion> createState() => _MotionState();
}

class _MotionState extends State<_Motion> with SingleTickerProviderStateMixin {
  static const durations = {
    'fast': OneUiMotion.fast,
    'normal': OneUiMotion.normal,
    'medium': OneUiMotion.medium,
    'slow': OneUiMotion.slow,
  };
  static const curves = {
    'standard': OneUiMotion.standard,
    'sineOut33': OneUiMotion.sineOut33,
    'sineOut80': OneUiMotion.sineOut80,
    'sineInOut33': OneUiMotion.sineInOut33,
    'sineInOut70': OneUiMotion.sineInOut70,
    'sineInOut80': OneUiMotion.sineInOut80,
    'sineInOut90': OneUiMotion.sineInOut90,
    'checkPress': OneUiMotion.checkPress,
    'checkRelease': OneUiMotion.checkRelease,
    'radioDotOvershoot': OneUiMotion.radioDotOvershoot,
    'bottomSheet': OneUiMotion.bottomSheet,
    'activityTransition': OneUiMotion.activityTransition,
    'decelerate': OneUiMotion.decelerate,
    'quinticDecelerate': OneUiMotion.quinticDecelerate,
    'accelerate': OneUiMotion.accelerate,
  };
  late final controller = AnimationController(vsync: this, value: 1);
  String duration = 'medium';
  String curve = 'standard';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (OneUiMotion.reduceMotionOf(context)) controller.value = 1;
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void play() {
    final time = OneUiMotion.resolveDuration(context, durations[duration]!);
    if (time == Duration.zero) {
      controller.value = 1;
    } else {
      controller.duration = time;
      controller.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    final c = OneUiTheme.of(context).colorScheme;
    return OneUiCardGroup(
      children: [
        GalleryCardBlock(
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: c.background,
                  borderRadius: OneUiRadius.pillBorder,
                ),
                child: AnimatedBuilder(
                  animation: controller,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: c.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  builder: (_, child) => Align(
                    key: const ValueKey('motion-sample'),
                    alignment: Alignment(
                      curves[curve]!.transform(controller.value) * 1.75 - .875,
                      0,
                    ),
                    child: child,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OneUiButton(
                icon: OneUiIcons.play,
                label: l.t('Play', '재생'),
                onPressed: play,
              ),
            ],
          ),
        ),
        ChoiceControl<String>(
          label: l.t('Duration', '전환 시간'),
          values: durations.keys.toList(),
          value: duration,
          name: (name) => '$name · ${durations[name]!.inMilliseconds} ms',
          onChanged: (v) {
            setState(() => duration = v);
            play();
          },
        ),
        ChoiceControl<String>(
          label: l.t('Curve', '곡선'),
          values: curves.keys.toList(),
          value: curve,
          name: (name) => name,
          onChanged: (v) {
            setState(() => curve = v);
            play();
          },
        ),
      ],
    );
  }
}
