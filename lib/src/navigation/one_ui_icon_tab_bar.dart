part of 'one_ui_navigation_bar.dart';

/// A row of icon-only categories on a translucent, outlined track.
///
/// Each destination has equal width. Labels are exposed to assistive
/// technologies. The active icon switches on selection and the fill animates
/// to its slot.
class OneUiIconTabBar extends StatefulWidget {
  /// Creates an icon-only category strip. Provide selected glyphs in the
  /// destination entries to switch silhouettes when the category changes.
  /// An empty destination list collapses the bar.
  const OneUiIconTabBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
  }) : assert(selectedIndex >= 0);

  /// The categories, in reading order.
  final List<OneUiNavigationDestination> destinations;

  /// Index of the active category.
  ///
  /// When [destinations] is nonempty, this must identify an entry in it.
  final int selectedIndex;

  /// Called when a tab is activated, including by keyboard.
  final ValueChanged<int> onDestinationSelected;

  @override
  State<OneUiIconTabBar> createState() => _OneUiIconTabBarState();
}

class _OneUiIconTabBarState extends State<OneUiIconTabBar>
    with SingleTickerProviderStateMixin {
  // Keep the hit slot stable while the selected fill scales down and back.
  static final _selection = _tabSelectionScale(.967);

  late final _controller = AnimationController(
    duration: _tabPressDuration + _tabReleaseDuration,
    value: 1,
    vsync: this,
  );
  late final _scale = _controller.drive(_selection);
  bool _reduced = false;

  final _scroll = TabStripScrollController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = OneUiMotion.reduceMotionOf(context);
    if (_reduced) _controller.value = 1;
  }

  @override
  void didUpdateWidget(OneUiIconTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.destinations.isEmpty || oldWidget.destinations.isEmpty) {
      _controller.value = 1;
    } else if (!_reduced && oldWidget.selectedIndex != widget.selectedIndex) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final destinations = widget.destinations;
    final selectedIndex = widget.selectedIndex;
    if (destinations.isEmpty) {
      _scroll.clearReveal();
      return const SizedBox.shrink();
    }
    assert(selectedIndex < destinations.length);
    final theme = OneUiTheme.of(context);
    final dark = theme.isDark;
    final solid = !theme.blurEnabled || MediaQuery.highContrastOf(context);
    final keys = navigationItemKeys(
      [for (final item in destinations) item.label],
      distinguish: (i) => (
        destinations[i].semanticsLabel,
        destinations[i].icon ?? destinations[i].iconWidget?.key,
      ),
    );
    // On the S25, the unselected track retains about 88% of the backdrop.
    // The selected fill is then applied once over the finished track.
    final base = solid
        ? theme.colorScheme.containerBackground
        : Color(dark ? 0x1F000000 : 0x0AFFFFFF);
    final active = solid
        ? theme.colorScheme.primary
        : Color(dark ? 0x26FCFCFF : 0xF2FCFCFF);

    Widget tab(int i) {
      final item = destinations[i];
      final selected = i == selectedIndex;
      final ink = solid
          ? (selected
                ? theme.colorScheme.onPrimary
                : theme.colorScheme.onSurface)
          : selected
          ? Color(dark ? 0xFFE7EBF1 : 0xFF55565B)
          : Color(dark ? 0xFFBBC5D4 : 0xFF54565B);
      final control = OneUiTappable(
        shape: const StadiumBorder(),
        pressScale: 1,
        pressRipple: true,
        pressedOverlay: Color(selected ? 0x00000000 : 0x1A4E4E4E),
        semanticsLabel: item.semanticsLabel ?? item.label,
        semanticsSelected: selected,
        onTap: () => widget.onDestinationSelected(i),
        child: ScaleTransition(
          scale: selected ? _scale : const AlwaysStoppedAnimation(1.0),
          child: Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                ExcludeSemantics(child: item._glyph(selected, ink, 28)),
                if (item.badge != null)
                  PositionedDirectional(top: 0, end: -3, child: item.badge!),
              ],
            ),
          ),
        ),
      );
      return Expanded(key: keys[i], child: item._withTooltip(context, control));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = destinations.length * 56.0;
        final minWidth = destinations.length * 44.0;
        final available = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : width;
        final track = SizedBox(
          height: 44,
          width: math.max(minWidth, available),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: base,
              shape: StadiumBorder(
                side: BorderSide(
                  color: solid
                      ? theme.colorScheme.border
                      : Color(dark ? 0x1AFFFFFF : 0x6BFFFFFF),
                ),
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final slotWidth = constraints.maxWidth / destinations.length;
                final duration = _reduced
                    ? Duration.zero
                    : _tabIndicatorDuration;
                return Stack(
                  children: [
                    PositionedDirectional(
                      start: 0,
                      width: slotWidth,
                      top: 0,
                      bottom: 0,
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey(duration),
                        tween: Tween(end: selectedIndex.toDouble()),
                        duration: duration,
                        curve: OneUiMotion.standard,
                        builder: (context, index, child) => Transform.translate(
                          offset: Offset(
                            (Directionality.of(context) == TextDirection.rtl
                                    ? -index
                                    : index) *
                                slotWidth,
                            0,
                          ),
                          child: child,
                        ),
                        child: IgnorePointer(
                          key: const ValueKey('one-ui-icon-tab-indicator'),
                          child: ScaleTransition(
                            scale: _scale,
                            child: DecoratedBox(
                              decoration: ShapeDecoration(
                                shape: const StadiumBorder(),
                                color: active,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Row(children: List.generate(destinations.length, tab)),
                  ],
                );
              },
            ),
          ),
        );
        if (available >= minWidth) {
          _scroll.clearReveal();
          return track;
        }
        _scroll.reveal(
          44.0 * selectedIndex,
          44.0 * (selectedIndex + 1),
          available,
          OneUiMotion.resolveDuration(context, _tabIndicatorDuration),
        );
        return SingleChildScrollView(
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          child: track,
        );
      },
    );
  }
}
