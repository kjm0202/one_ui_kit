import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/one_ui_blur.dart';
import '../foundation/one_ui_motion.dart';
import '../foundation/one_ui_shapes.dart';
import '../foundation/one_ui_tappable.dart';
import '../foundation/one_ui_theme.dart';
import '../icons/one_ui_icon.dart';
import '../icons/one_ui_icon_data.dart';
import '../icons/one_ui_icons.dart';
import 'navigation_item_keys.dart';

/// The surface and expansion behavior of a navigation rail.
enum OneUiNavigationRailDesign {
  /// A theme-colored rail that pushes the content when expanded.
  solid,

  /// A rail for custom backgrounds, floating over content in portrait.
  transparent,
}

/// The corner treatment of a navigation rail.
enum OneUiNavigationRailStyle {
  /// Rounded corners on every side and a rounded rectangular selection.
  modern,

  /// Rounded trailing corners and a rounded rectangular selection indicator.
  legacy,
}

/// A destination displayed by a [OneUiNavigationRail].
@immutable
class OneUiNavigationRailItem {
  /// Creates a destination with an icon and a text label.
  const OneUiNavigationRailItem({
    required this.icon,
    this.selectedIcon,
    required this.label,
    this.badge,
    this.dividerBefore = false,
    this.semanticsLabel,
  });

  /// Icon shown when this destination is not selected.
  final OneUiIconData icon;

  /// Icon shown when selected, falling back to [icon] when omitted.
  final OneUiIconData? selectedIcon;

  /// Destination name, displayed when the rail expands.
  final String label;

  /// Optional notification badge over the icon.
  final Widget? badge;

  /// Whether a separator precedes this destination.
  final bool dividerBefore;

  /// Accessible destination name, defaulting to [label].
  final String? semanticsLabel;
}

/// A vertically scrollable navigation rail for larger displays.
///
/// Selection and expansion are controlled by the caller. Use
/// [OneUiNavigationRailLayout] to coordinate the rail with page content.
class OneUiNavigationRail extends StatelessWidget {
  /// Creates a rail with the supplied navigation destinations.
  const OneUiNavigationRail({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onItemSelected,
    this.expanded = false,
    this.onExpandedChanged,
    this.showMenuButton = true,
    this.design = OneUiNavigationRailDesign.solid,
    this.style = OneUiNavigationRailStyle.modern,
    this.headerTrailing,
    this.footer,
    this.collapsedWidth = 88,
    this.expandedWidth = 361,
    this.menuSemanticsLabel,
  }) : assert(selectedIndex >= -1),
       assert(selectedIndex == -1 || selectedIndex < items.length),
       assert(collapsedWidth > 0 && collapsedWidth < double.infinity),
       assert(
         expandedWidth > collapsedWidth && expandedWidth < double.infinity,
       );

  /// Destinations in reading order.
  final List<OneUiNavigationRailItem> items;

  /// Selected destination index, or -1 when nothing is selected.
  final int selectedIndex;

  /// Invoked with a destination's index when it is activated.
  final ValueChanged<int> onItemSelected;

  /// Whether the rail is currently expanded.
  final bool expanded;

  /// Requests a change to [expanded]; when null, the menu toggle is hidden.
  final ValueChanged<bool>? onExpandedChanged;

  /// Whether to show the menu toggle when [onExpandedChanged] is supplied.
  final bool showMenuButton;

  /// Solid or transparent surface.
  final OneUiNavigationRailDesign design;

  /// Modern or legacy corner treatment.
  final OneUiNavigationRailStyle style;

  /// Optional trailing header action, visible only when expanded.
  final Widget? headerTrailing;

  /// Optional content at the bottom of the rail, in both expansion states.
  final Widget? footer;

  /// Preferred width of the collapsed rail in logical pixels.
  final double collapsedWidth;

  /// Preferred width of the expanded rail in logical pixels.
  final double expandedWidth;

  /// Overrides the default expand/collapse accessibility label.
  final String? menuSemanticsLabel;

  double _widthAt(double progress, double maxWidth) {
    final collapsed = math.min(collapsedWidth, maxWidth);
    final expanded = math.min(expandedWidth, maxWidth);
    return collapsed + (expanded - collapsed) * progress;
  }

  OutlinedBorder get _surfaceShape => style == OneUiNavigationRailStyle.modern
      ? const OneUiSquircleBorder(
          borderRadius: BorderRadius.all(Radius.circular(28)),
        )
      : const RoundedRectangleBorder(
          borderRadius: BorderRadiusDirectional.only(
            topEnd: Radius.circular(28),
            bottomEnd: Radius.circular(28),
          ),
        );

  OutlinedBorder get _itemShape => style == OneUiNavigationRailStyle.modern
      ? const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(9)),
        )
      : const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
        );

  @override
  Widget build(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_RailProgressScope>();
    if (scope != null && identical(scope.rail, this)) {
      return _buildSurface(context, scope.progress, useLayoutWidth: true);
    }
    return _RailExpansion(expanded: expanded, builder: _buildSurface);
  }

  Widget _buildSurface(
    BuildContext context,
    double progress, {
    bool useLayoutWidth = false,
  }) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final solidColor = theme.isDark
        ? colors.containerBackground
        : colors.background;
    final shape = _surfaceShape;
    final transparent = design == OneUiNavigationRailDesign.transparent;
    final keys = navigationItemKeys(
      [for (final item in items) item.label],
      distinguish: (index) {
        final item = items[index];
        return (item.semanticsLabel, item.icon);
      },
    );
    final indices = keys.asMap().map((index, key) => MapEntry(key, index));

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = useLayoutWidth
            ? constraints.maxWidth
            : _widthAt(progress, constraints.maxWidth);
        // The leading icon column stays in place while labels are revealed.
        final collapsed = math.min(collapsedWidth, width);
        final sidePadding = math.min(17.0, collapsed * (17 / 88));
        final leadingWidth = math.max(0.0, collapsed - sidePadding * 2);
        final labelWidth = math.max(0.0, width - collapsed);
        final labelOpacity = labelWidth > 0 ? progress : 0.0;
        final menuVisible = showMenuButton && onExpandedChanged != null;
        final headerVisible =
            menuVisible || (headerTrailing != null && labelWidth > 0);
        final verticalPadding = constraints.hasBoundedHeight
            ? math.min(12.0, constraints.maxHeight / 2)
            : 12.0;
        final itemColor = colors.onSurface;
        final selectedFill = transparent
            ? colors.onSurface.withValues(alpha: 0.20)
            : theme.isDark
            ? colors.foreground
            : const Color(0xFFE5E5E7);

        final content = Padding(
          padding: EdgeInsets.symmetric(
            horizontal: sidePadding,
            vertical: verticalPadding,
          ),
          child: CustomScrollView(
            primary: false,
            shrinkWrap: !constraints.hasBoundedHeight,
            slivers: [
              if (headerVisible)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        if (menuVisible)
                          SizedBox(
                            width: leadingWidth,
                            height: 46,
                            child: OneUiTappable(
                              shape: _itemShape,
                              onTap: () => onExpandedChanged!(!expanded),
                              semanticsLabel:
                                  menuSemanticsLabel ??
                                  (expanded
                                      ? 'Collapse navigation'
                                      : 'Expand navigation'),
                              child: Center(
                                child: ExcludeSemantics(
                                  child: OneUiIcon(
                                    OneUiIcons.menu,
                                    size: math.min(30, leadingWidth),
                                    color: itemColor,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (headerTrailing != null && labelWidth > 0)
                          Expanded(
                            child: _RailHeaderTrailing(
                              opacity: labelOpacity,
                              interactive: expanded && progress == 1,
                              preferredWidth: expandedWidth - collapsedWidth,
                              child: headerTrailing!,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = items[index];
                    final selected = selectedIndex == index;
                    final icon = selected
                        ? item.selectedIcon ?? item.icon
                        : item.icon;
                    final iconSize = math.min(30.0, leadingWidth);
                    final iconColor = selected ? colors.navSelected : itemColor;
                    return Column(
                      key: keys[index],
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (item.dividerBefore)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: CustomPaint(
                              size: const Size.fromHeight(1),
                              painter: _RailDividerPainter(colors.divider),
                            ),
                          ),
                        OneUiTappable(
                          shape: _itemShape,
                          pressScale: 1,
                          onTap: () => onItemSelected(index),
                          semanticsLabel: item.semanticsLabel ?? item.label,
                          semanticsSelected: selected,
                          child: AnimatedContainer(
                            duration: OneUiMotion.resolveDuration(
                              context,
                              OneUiMotion.fast,
                            ),
                            curve: OneUiMotion.standard,
                            decoration: ShapeDecoration(
                              color: selected
                                  ? selectedFill
                                  : const Color(0x00000000),
                              shape: _itemShape,
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: leadingWidth,
                                  height: 50,
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Center(
                                        child: ExcludeSemantics(
                                          child: OneUiIcon(
                                            icon,
                                            color: iconColor,
                                            size: iconSize,
                                          ),
                                        ),
                                      ),
                                      if (item.badge != null)
                                        PositionedDirectional(
                                          top: 3,
                                          end: 3,
                                          child: IgnorePointer(
                                            child: item.badge!,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (labelWidth > 0)
                                  Expanded(
                                    child: ExcludeSemantics(
                                      child: Opacity(
                                        opacity: labelOpacity,
                                        child: Padding(
                                          padding: EdgeInsetsDirectional.only(
                                            start: math.min(4, labelWidth / 4),
                                            end: math.min(8, labelWidth / 2),
                                            top: 6,
                                            bottom: 6,
                                          ),
                                          child: Text(
                                            item.label,
                                            style: theme.textTheme.subheading
                                                .copyWith(
                                                  color: itemColor,
                                                  fontSize: 20,
                                                ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    );
                  },
                  childCount: items.length,
                  findChildIndexCallback: (key) => indices[key],
                ),
              ),
              if (footer != null)
                SliverLayoutBuilder(
                  builder: (context, sliverConstraints) => SliverToBoxAdapter(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight:
                            sliverConstraints.viewportMainAxisExtent.isFinite
                            ? math.max(
                                0,
                                sliverConstraints.viewportMainAxisExtent -
                                    sliverConstraints.precedingScrollExtent,
                              )
                            : 0,
                      ),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: footer,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );

        return SizedBox(
          width: width,
          child: _RailSurface(
            shape: shape,
            transparent: transparent,
            progress: progress,
            solidColor: solidColor,
            child: content,
          ),
        );
      },
    );
  }
}

/// Coordinates a navigation rail and the content it controls.
///
/// A solid rail, or a transparent rail in landscape, occupies its animated
/// width. In portrait the transparent rail reserves only its collapsed
/// width, floating over the body with a dismissible scrim when expanded.
class OneUiNavigationRailLayout extends StatelessWidget {
  /// Creates a rail layout that fills the available window.
  const OneUiNavigationRailLayout({
    super.key,
    required this.rail,
    required this.body,
    this.isPortrait,
    this.onDismissOverlay,
    this.dismissSemanticsLabel = 'Dismiss navigation',
  });

  /// The controlled rail displayed at the reading-direction start.
  final OneUiNavigationRail rail;

  /// Main content of the page.
  final Widget body;

  /// Overrides the orientation inferred from the current window.
  final bool? isPortrait;

  /// Requests dismissal of the portrait overlay.
  ///
  /// Defaults to requesting collapse through the rail's expansion callback
  /// if available; otherwise the scrim blocks interaction without dismissing.
  final VoidCallback? onDismissOverlay;

  /// Accessible name of the overlay dismissal action.
  final String dismissSemanticsLabel;

  @override
  Widget build(BuildContext context) {
    final window = MediaQuery.maybeSizeOf(context);
    final colors = OneUiTheme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.constrainWidth(
          constraints.hasBoundedWidth
              ? constraints.maxWidth
              : window?.width ?? rail.expandedWidth,
        );
        final height = constraints.constrainHeight(
          constraints.hasBoundedHeight
              ? constraints.maxHeight
              : window?.height ?? 0,
        );
        final portrait =
            isPortrait ??
            ((window?.height ?? height) > (window?.width ?? width));
        final floats =
            portrait && rail.design == OneUiNavigationRailDesign.transparent;
        final collapsed = math.min(width, rail.collapsedWidth);
        final dismiss =
            onDismissOverlay ??
            (rail.onExpandedChanged == null
                ? null
                : () => rail.onExpandedChanged!(false));

        return _RailExpansion(
          expanded: rail.expanded,
          builder: (context, progress) {
            final railWidth = rail._widthAt(
              progress,
              floats ? width : math.max(collapsed, width / 2),
            );
            final reserve = floats ? collapsed : railWidth;
            final modal = floats && (rail.expanded || progress > 0);
            return SizedBox(
              width: width,
              height: height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding: EdgeInsetsDirectional.only(start: reserve),
                    child: ExcludeFocus(
                      excluding: modal,
                      child: ExcludeSemantics(excluding: modal, child: body),
                    ),
                  ),
                  PositionedDirectional(
                    start: collapsed,
                    end: 0,
                    top: 0,
                    bottom: 0,
                    child: IgnorePointer(
                      ignoring: !modal,
                      child: ExcludeSemantics(
                        excluding: !modal,
                        child: ModalBarrier(
                          color: colors.scrim.withValues(
                            alpha: floats ? colors.scrim.a * progress : 0,
                          ),
                          dismissible:
                              floats && rail.expanded && dismiss != null,
                          onDismiss: dismiss,
                          semanticsLabel: dismissSemanticsLabel,
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    start: 0,
                    top: 0,
                    bottom: 0,
                    width: railWidth,
                    child: _RailProgressScope(
                      rail: rail,
                      progress: progress,
                      child: rail,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _RailSurface extends StatefulWidget {
  const _RailSurface({
    required this.shape,
    required this.transparent,
    required this.progress,
    required this.solidColor,
    required this.child,
  });

  final OutlinedBorder shape;
  final bool transparent;
  final double progress;
  final Color solidColor;
  final Widget child;

  @override
  State<_RailSurface> createState() => _RailSurfaceState();
}

class _RailSurfaceState extends State<_RailSurface> {
  // Retain the scroll position and footer state when the blur wrapper changes.
  final GlobalKey _contentKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final child = KeyedSubtree(key: _contentKey, child: widget.child);
    if (widget.transparent && widget.progress > 0 && theme.blurEnabled) {
      final tint = theme.colorScheme.blurTint;
      return OneUiBlurSurface(
        shape: widget.shape,
        borderSide: BorderSide.none,
        sigma: OneUiBlur.sigma * widget.progress,
        color: tint.withValues(alpha: tint.a * widget.progress),
        child: child,
      );
    }
    return ClipPath(
      clipper: ShapeBorderClipper(
        shape: widget.shape,
        textDirection: Directionality.of(context),
      ),
      child: ColoredBox(
        color: widget.transparent
            ? widget.solidColor.withValues(alpha: widget.progress)
            : widget.solidColor,
        child: child,
      ),
    );
  }
}

class _RailHeaderTrailing extends StatelessWidget {
  const _RailHeaderTrailing({
    required this.opacity,
    required this.interactive,
    required this.preferredWidth,
    required this.child,
  });

  final double opacity;
  final bool interactive;
  final double preferredWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: ClipRect(
      child: OverflowBox(
        alignment: AlignmentDirectional.centerEnd.resolve(
          Directionality.of(context),
        ),
        minWidth: preferredWidth,
        maxWidth: preferredWidth,
        child: ExcludeFocus(
          excluding: !interactive,
          child: IgnorePointer(
            ignoring: !interactive,
            child: ExcludeSemantics(
              excluding: !interactive,
              child: Opacity(
                opacity: opacity,
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _RailDividerPainter extends CustomPainter {
  const _RailDividerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    for (double x = 1; x < size.width; x += 5) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(math.min(x + 1, size.width), size.height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RailDividerPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _RailProgressScope extends InheritedWidget {
  const _RailProgressScope({
    required this.rail,
    required this.progress,
    required super.child,
  });

  final OneUiNavigationRail rail;
  final double progress;

  @override
  bool updateShouldNotify(_RailProgressScope oldWidget) =>
      oldWidget.progress != progress || !identical(oldWidget.rail, rail);
}

class _RailExpansion extends StatefulWidget {
  const _RailExpansion({required this.expanded, required this.builder});

  final bool expanded;
  final Widget Function(BuildContext context, double progress) builder;

  @override
  State<_RailExpansion> createState() => _RailExpansionState();
}

class _RailExpansionState extends State<_RailExpansion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Duration _duration = OneUiMotion.normal;

  double get _target => widget.expanded ? 1 : 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: OneUiMotion.normal,
      value: _target,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _duration = OneUiMotion.resolveDuration(context, OneUiMotion.normal);
    if (_duration == Duration.zero) {
      _controller.value = _target;
    }
  }

  @override
  void didUpdateWidget(_RailExpansion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expanded != widget.expanded) {
      if (_duration == Duration.zero) {
        _controller.value = _target;
      } else {
        _controller.animateTo(_target, curve: OneUiMotion.standard);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => widget.builder(context, _controller.value),
  );
}
