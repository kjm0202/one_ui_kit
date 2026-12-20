import 'dart:math' as math;

import 'package:flutter/rendering.dart'
    show MatrixUtils, RenderAbstractViewport;
import 'package:flutter/widgets.dart';

import '../app/route_motion.dart';
import '../foundation/foundation.dart';
import '../icons/icons.dart';
import '../navigation/one_ui_slide_nav.dart';

/// Data for an action in a drop-down or pop-out menu.
@immutable
class OneUiMenuItem<T> {
  /// Creates an action identified by [value]. Supply either a monochrome
  /// [icon] or full-color [iconImage] if the item needs a leading image.
  const OneUiMenuItem({
    required this.value,
    required this.label,
    this.icon,
    this.iconImage,
    this.subtitle,
    this.selected = false,
    this.destructive = false,
    this.enabled = true,
    this.badge,
    this.dividerBefore = false,
  }) : assert(icon == null || iconImage == null);

  /// Value returned by the menu or passed to its selection callback.
  final T value;

  /// Primary text in a row or grid action. Also identifies icon-only actions
  /// for assistive technology.
  final String label;

  /// A monochrome action glyph. Mutually exclusive with [iconImage].
  final OneUiIconData? icon;

  /// Full-color artwork, for example a launcher icon with transparent corners.
  /// Grid items display it without a tinted circle. The label names the action.
  final ImageProvider? iconImage;

  /// Optional secondary text for a list row.
  final String? subtitle;

  /// Indicates the current choice when displaying a set of options.
  final bool selected;

  /// Uses the destructive foreground for actions such as removing an item.
  final bool destructive;

  /// Allows activation. Disabled items remain visible and do not return a
  /// value.
  final bool enabled;

  /// Optional badge beside the label in a list item or over a grid icon.
  final Widget? badge;

  /// Draws a dotted separator before this action in a list menu.
  final bool dividerBefore;
}

/// Surface, anchoring and motion for an action list.
enum OneUiDropdownMenuProfile {
  /// Roomier default action list.
  standard,

  /// Tighter action rows positioned to overlap their trigger when anchored.
  compact,

  /// A compact option list anchored below a form field.
  field,

  /// Rounded Android DeviceDefault profile with 48 logical pixel rows.
  deviceDefault,

  /// A 44 dp row overlapping the trigger, as in Galaxy Clock.
  clock,

  /// A compact action list aligned with the top of a 60 dp toolbar.
  floatingToolbar;

  bool get _compactRows =>
      this == compact || this == field || this == floatingToolbar;
  bool get _overlapsTrigger =>
      this == compact ||
      this == clock ||
      this == deviceDefault ||
      this == floatingToolbar;
}

/// A compact floating action list.
class OneUiDropdownMenu<T> extends StatelessWidget {
  /// Creates the menu surface. Use a show helper to position it on a route,
  /// or supply [onSelected] when embedding it in another surface.
  const OneUiDropdownMenu({
    super.key,
    required this.items,
    this.footerActions = const [],
    this.onSelected,
    this.useBlur = true,
    bool compact = false,
    bool deviceDefault = false,
    OneUiDropdownMenuProfile? profile,
    double? minWidth,
    this.maxWidth = 280,
  }) : profile =
           profile ??
           (deviceDefault
               ? OneUiDropdownMenuProfile.deviceDefault
               : compact
               ? OneUiDropdownMenuProfile.compact
               : OneUiDropdownMenuProfile.standard),
       _minWidth = minWidth,
       assert(minWidth == null || minWidth > 0),
       assert(maxWidth < double.infinity),
       assert(
         maxWidth >=
             (minWidth ??
                 ((profile == null
                         ? !compact && !deviceDefault
                         : profile == OneUiDropdownMenuProfile.standard)
                     ? 180
                     : 168)),
       );

  /// Actions in the scrollable list, in display order.
  final List<OneUiMenuItem<T>> items;

  /// Compact, icon-only quick actions below the main list.
  final List<OneUiMenuItem<T>> footerActions;

  /// Handles the activated item's value. With no callback, the menu pops its
  /// route with the value.
  final ValueChanged<T>? onSelected;

  /// Requests backdrop blur where the selected profile, theme, and
  /// accessibility settings allow it.
  final bool useBlur;

  /// Uses the tighter overflow list seen in Galaxy Phone and Messages.
  bool get compact => profile._compactRows;

  /// Uses the rounded Android DeviceDefault surface and 48 dp rows.
  bool get deviceDefault => profile == OneUiDropdownMenuProfile.deviceDefault;

  /// Overrides the legacy compact and deviceDefault flags when provided.
  final OneUiDropdownMenuProfile profile;
  final double? _minWidth;

  /// Requested minimum width in logical pixels. The default depends on
  /// [profile].
  double get minWidth =>
      _minWidth ?? (profile == OneUiDropdownMenuProfile.standard ? 180 : 168);

  /// Maximum width in logical pixels before viewport constraints are applied.
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final dark = theme.isDark;
    return _MenuSurface(
      useBlur: useBlur,
      maxHeight: OneUiSpacing.menuPopupMaxHeight,
      // Keep the measured Clock and DeviceDefault fills. The dark glass
      // needs a dark base because Flutter lacks the SESL luminance curve.
      tint: dark ? const Color(0xF0252528) : OneUiColors.lightForeground,
      fallbackColor: dark
          ? OneUiColors.darkForeground
          : OneUiColors.lightForeground,
      shape: const RoundedRectangleBorder(
        borderRadius: OneUiRadius.popupBorder,
      ),
      borderSide: MediaQuery.highContrastOf(context)
          ? BorderSide(color: theme.colorScheme.border, width: 1)
          : BorderSide.none,
      padding: compact
          ? const EdgeInsets.symmetric(vertical: 6)
          : profile._overlapsTrigger
          ? EdgeInsets.zero
          : null,
      minWidth: minWidth,
      maxWidth: maxWidth,
      child: IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in items) ...[
              if (item.dividerBefore) const _DottedMenuDivider(),
              _MenuRow<T>(item: item, onSelected: onSelected, profile: profile),
            ],
            if (footerActions.isNotEmpty) ...[
              const _DottedMenuDivider(),
              Row(
                children: [
                  for (final item in footerActions)
                    Expanded(
                      child: _MenuQuickAction<T>(
                        item: item,
                        onSelected: onSelected,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A floating menu with a header, grid of icon tiles, and action list.
class OneUiPopoutMenu<T> extends StatelessWidget {
  /// Creates a surface that can combine action tiles, pills, and rows.
  /// [gridColumns] must be three or four.
  const OneUiPopoutMenu({
    super.key,
    this.header,
    this.gridItems = const [],
    this.listItems = const [],
    this.gridColumns = 4,
    this.showGridTileCircles,
    this.pillItems = const [],
    this.footerCard,
    this.pagedGridItems,
    this.onSelected,
    this.useBlur = true,
    this.minWidth = 280,
    this.maxWidth = 420,
  }) : assert(gridColumns == 3 || gridColumns == 4),
       assert(
         minWidth > 0 && maxWidth >= minWidth && maxWidth < double.infinity,
       );

  /// Optional heading or controls above the action sections.
  final Widget? header;

  /// Actions in the initial icon grid, in display order.
  final List<OneUiMenuItem<T>> gridItems;

  /// Full-width action rows after the grid and pill items.
  final List<OneUiMenuItem<T>> listItems;

  /// Column count of the initial action grid.
  final int gridColumns;

  /// Overrides the theme-dependent circular tile background.
  final bool? showGridTileCircles;

  /// Two-column rows of pill-shaped actions.
  final List<OneUiMenuItem<T>> pillItems;

  /// Optional full-width card at the bottom of the menu.
  final Widget? footerCard;

  /// Groups of up to eight actions per page in an inner four-column grid.
  final List<List<OneUiMenuItem<T>>>? pagedGridItems;

  /// Handles the activated item's value. With no callback, the menu pops its
  /// route with the value.
  final ValueChanged<T>? onSelected;

  /// Requests a blurred backdrop when supported by the theme and
  /// accessibility settings.
  final bool useBlur;

  /// Requested minimum width in logical pixels, subject to the space
  /// available.
  final double minWidth;

  /// Upper width limit in logical pixels. Must be at least [minWidth].
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final circles = showGridTileCircles ?? (!useBlur || !theme.isDark);
    final pages = [
      for (final group in pagedGridItems ?? <List<OneUiMenuItem<T>>>[])
        for (var i = 0; i < group.length; i += 8)
          group.sublist(i, math.min(i + 8, group.length)),
    ];
    Widget themedSlot(Widget child) => DefaultTextStyle(
      style: theme.textTheme.subheading.copyWith(
        fontSize: 16,
        color: colors.onSurface,
      ),
      child: OneUiIconTheme.merge(
        data: OneUiIconThemeData(color: colors.onSurface),
        child: child,
      ),
    );
    Widget divider() => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SizedBox(
        height: 1 / MediaQuery.devicePixelRatioOf(context),
        child: ColoredBox(color: colors.divider),
      ),
    );
    return _MenuSurface(
      useBlur: useBlur,
      minWidth: minWidth,
      maxWidth: maxWidth,
      radius: OneUiRadius.sheetBorder,
      child: SizedBox(
        width: maxWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (header != null) ...[
              Padding(
                padding: const EdgeInsets.all(8),
                child: themedSlot(header!),
              ),
              if (gridItems.isNotEmpty ||
                  listItems.isNotEmpty ||
                  pillItems.isNotEmpty ||
                  pages.isNotEmpty ||
                  footerCard != null)
                divider(),
            ],
            if (gridItems.isNotEmpty) ...[
              _MenuGrid<T>(
                items: gridItems,
                columns: gridColumns,
                showCircles: circles,
                onSelected: onSelected,
              ),
              if (listItems.isNotEmpty) divider(),
            ],
            for (final item in listItems) ...[
              if (item.dividerBefore) const _DottedMenuDivider(),
              _MenuRow<T>(item: item, onSelected: onSelected),
            ],
            if (pillItems.isNotEmpty) ...[
              if (gridItems.isNotEmpty || listItems.isNotEmpty)
                const SizedBox(height: 16),
              for (var i = 0; i < pillItems.length; i += 2) ...[
                if (i > 0) const SizedBox(height: 12),
                Row(
                  children: [
                    for (var j = 0; j < 2; j++) ...[
                      if (j > 0) const SizedBox(width: 12),
                      Expanded(
                        child: i + j < pillItems.length
                            ? _MenuPill<T>(
                                item: pillItems[i + j],
                                onSelected: onSelected,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ],
            ],
            if (pages.isNotEmpty) ...[
              if (gridItems.isNotEmpty ||
                  listItems.isNotEmpty ||
                  pillItems.isNotEmpty)
                const SizedBox(height: 16),
              _PagedMenuGrid<T>(
                pages: pages,
                showCircles: circles,
                onSelected: onSelected,
              ),
            ],
            if (footerCard != null) ...[
              if (gridItems.isNotEmpty ||
                  listItems.isNotEmpty ||
                  pillItems.isNotEmpty ||
                  pages.isNotEmpty)
                const SizedBox(height: 16),
              DecoratedBox(
                decoration: ShapeDecoration(
                  color: colors.containerBackground,
                  shape: const OneUiSquircleBorder(
                    borderRadius: OneUiRadius.dialogBorder,
                    smoothing: 0.4,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: themedSlot(footerCard!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MenuSurface extends StatelessWidget {
  const _MenuSurface({
    required this.child,
    required this.useBlur,
    required this.minWidth,
    required this.maxWidth,
    this.tint,
    this.fallbackColor,
    this.maxHeight = double.infinity,
    this.radius = OneUiRadius.popupBorder,
    this.shape,
    this.borderSide,
    this.padding,
  });
  final Widget child;
  final bool useBlur;
  final double minWidth;
  final double maxWidth;
  final Color? tint;
  final Color? fallbackColor;
  final double maxHeight;
  final BorderRadiusGeometry radius;
  final OutlinedBorder? shape;
  final BorderSide? borderSide;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: minWidth,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
      ),
      child: OneUiBlurSurface(
        cacheDuringTransition: true,
        borderRadius: radius,
        shape: shape,
        borderSide: borderSide ?? (shape == null ? null : BorderSide.none),
        color: tint,
        fallbackColor: fallbackColor,
        enableBlur:
            useBlur && theme.blurEnabled && !MediaQuery.highContrastOf(context),
        shadows: OneUiElevation.medium.shadowsFor(theme.colorScheme.brightness),
        padding: padding ?? const EdgeInsets.all(12),
        child: SingleChildScrollView(primary: false, child: child),
      ),
    );
  }
}

class _DottedMenuDivider extends StatelessWidget {
  const _DottedMenuDivider();

  @override
  Widget build(BuildContext context) {
    // Android rounds layout dimensions, while SeslMenuDivider truncates its
    // paint parameters after TypedValue.applyDimension.
    final density = MediaQuery.devicePixelRatioOf(context);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: (7.25 * density).round() / density,
      ),
      child: SizedBox(
        height: (1.5 * density).round() / density,
        child: CustomPaint(
          painter: _DottedDividerPainter(
            OneUiTheme.of(context).isDark
                ? const Color(0xFF77777A)
                : const Color(0xFFA6A6A9),
            density,
          ),
        ),
      ),
    );
  }
}

class _DottedDividerPainter extends CustomPainter {
  const _DottedDividerPainter(this.color, this.density);
  final Color color;
  final double density;

  @override
  void paint(Canvas canvas, Size size) {
    final width = (size.width * density).round();
    final dot = (1.5 * density).floor();
    if (dot == 0 || width < dot) return;
    final paint = Paint()..color = color;
    final pitch = dot + (3 * density).floor();
    final intervals = (width - dot) ~/ pitch;
    final remaining = width - dot - intervals * pitch - (dot.isOdd ? 1 : 0);
    final extra = intervals > 0 ? remaining ~/ intervals : 0;
    final remainder = intervals > 0 ? remaining.remainder(intervals) : 0;
    var x = (dot / 2).round();
    for (var i = 0; i <= intervals; i++) {
      canvas.drawCircle(
        Offset(x / density, size.height / 2),
        dot / (2 * density),
        paint,
      );
      x += pitch + extra + (i < remainder ? 1 : 0);
    }
  }

  @override
  bool shouldRepaint(_DottedDividerPainter oldDelegate) =>
      color != oldDelegate.color || density != oldDelegate.density;
}

Widget? _menuIcon<T>(
  OneUiMenuItem<T> item,
  Color color, {
  double? gridExtent,
  Color? circle,
}) {
  if (item.iconImage case final artwork?) {
    return Image(
      image: artwork,
      width: gridExtent ?? 24,
      height: gridExtent ?? 24,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
  }
  if (item.icon == null) return null;
  final glyph = OneUiIcon(item.icon!, size: 24, color: color);
  if (gridExtent == null) return glyph;
  return Container(
    width: gridExtent,
    height: gridExtent,
    decoration: circle == null
        ? null
        : BoxDecoration(color: circle, shape: BoxShape.circle),
    alignment: Alignment.center,
    child: glyph,
  );
}

Color _menuItemColor<T>(OneUiMenuItem<T> item, OneUiColorScheme colors) =>
    item.destructive
    ? colors.error
    : item.selected
    ? colors.primary
    : colors.onSurface;

class _MenuQuickAction<T> extends StatelessWidget {
  const _MenuQuickAction({required this.item, required this.onSelected});
  final OneUiMenuItem<T> item;
  final ValueChanged<T>? onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final color = _menuItemColor(item, theme.colorScheme);
    return OneUiTappable(
      onTap: item.enabled ? () => _select(context, item, onSelected) : null,
      enabled: item.enabled,
      semanticsLabel: item.label,
      semanticsSelected: item.selected,
      borderRadius: OneUiRadius.smBorder,
      child: Opacity(
        opacity: item.enabled ? 1 : 0.45,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 36),
          child: Center(
            child:
                _menuIcon(item, color) ??
                ExcludeSemantics(
                  child: Text(
                    item.label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.caption.copyWith(color: color),
                  ),
                ),
          ),
        ),
      ),
    );
  }
}

class _MenuPill<T> extends StatelessWidget {
  const _MenuPill({required this.item, required this.onSelected});
  final OneUiMenuItem<T> item;
  final ValueChanged<T>? onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final color = _menuItemColor(item, colors);
    return OneUiTappable(
      onTap: item.enabled ? () => _select(context, item, onSelected) : null,
      enabled: item.enabled,
      semanticsSelected: item.selected,
      shape: const StadiumBorder(),
      child: Opacity(
        opacity: item.enabled ? 1 : 0.45,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: colors.component,
            shape: const StadiumBorder(),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 46),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_menuIcon(item, color) case final icon?) ...[
                    icon,
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      item.label,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.subheading.copyWith(
                        fontSize: 16,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void _select<T>(
  BuildContext context,
  OneUiMenuItem<T> item,
  ValueChanged<T>? onSelected,
) {
  if (!item.enabled) return;
  if (onSelected != null) {
    onSelected(item.value);
  } else if (ModalRoute.of(context)?.isCurrent ?? true) {
    Navigator.of(context).pop<T>(item.value);
  }
}

class _MenuRow<T> extends StatelessWidget {
  const _MenuRow({required this.item, required this.onSelected, this.profile});
  // Popout lists have their own typography and do not use a dropdown profile.
  final OneUiDropdownMenuProfile? profile;
  final OneUiMenuItem<T> item;
  final ValueChanged<T>? onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final compact = profile?._compactRows ?? false;
    final clock = profile == OneUiDropdownMenuProfile.clock;
    final overlap = profile?._overlapsTrigger ?? false;
    final density = MediaQuery.devicePixelRatioOf(context);
    // The compact SESL content row has its own vertical padding. The
    // measured 136px minimum still governs a single unscaled label.
    final vertical = compact ? (11.5 * density).round() / density : 8.0;
    final color = item.destructive
        ? colors.error
        : item.selected
        ? colors.primary
        : colors.onSurface;
    return OneUiTappable(
      onTap: item.enabled ? () => _select(context, item, onSelected) : null,
      enabled: item.enabled,
      semanticsSelected: item.selected,
      borderRadius: OneUiRadius.smBorder,
      pressScale: 1,
      child: Opacity(
        opacity: item.enabled ? 1 : 0.45,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: clock
                ? 44
                : compact
                ? 136 / 3
                : 48,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: overlap || compact ? 24 : 8,
              vertical: vertical,
            ),
            child: Row(
              children: [
                if (_menuIcon(item, color) case final icon?) ...[
                  icon,
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.label,
                        style: theme.textTheme.subheading.copyWith(
                          fontSize: 16,
                          fontWeight: overlap || compact
                              ? FontWeight.w400
                              : null,
                          color: color,
                        ),
                      ),
                      if (item.subtitle != null)
                        Text(item.subtitle!, style: theme.textTheme.caption),
                    ],
                  ),
                ),
                if (item.badge != null) ...[
                  const SizedBox(width: 8),
                  item.badge!,
                ],
                if (item.selected) ...[
                  const SizedBox(width: 8),
                  OneUiIcon(OneUiIcons.check, size: 18, color: colors.primary),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuGrid<T> extends StatelessWidget {
  const _MenuGrid({
    required this.items,
    required this.columns,
    required this.showCircles,
    required this.onSelected,
    this.compact = false,
  });
  final List<OneUiMenuItem<T>> items;
  final int columns;
  final bool showCircles;
  final ValueChanged<T>? onSelected;
  final bool compact;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < items.length; i += columns)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var j = 0; j < columns; j++)
                Expanded(
                  child: i + j < items.length
                      ? _MenuGridTile<T>(
                          item: items[i + j],
                          onSelected: onSelected,
                          showCircle: showCircles,
                          compact: compact,
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ),
    ],
  );
}

class _PagedMenuGrid<T> extends StatefulWidget {
  const _PagedMenuGrid({
    required this.pages,
    required this.showCircles,
    required this.onSelected,
  });
  final List<List<OneUiMenuItem<T>>> pages;
  final bool showCircles;
  final ValueChanged<T>? onSelected;

  @override
  State<_PagedMenuGrid<T>> createState() => _PagedMenuGridState<T>();
}

class _PagedMenuGridState<T> extends State<_PagedMenuGrid<T>> {
  int _page = 0;
  double _drag = 0;

  @override
  void didUpdateWidget(covariant _PagedMenuGrid<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _page = math.min(_page, widget.pages.length - 1);
  }

  void _selectPage(int page) {
    if (page >= 0 && page < widget.pages.length && page != _page) {
      setState(() => _page = page);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = OneUiTheme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.blurTint,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (_) => _drag = 0,
              onHorizontalDragUpdate: (details) => _drag += details.delta.dx,
              onHorizontalDragEnd: (details) {
                final velocity = details.primaryVelocity ?? 0;
                final movement = _drag.abs() >= 36 ? _drag : velocity / 10;
                if (movement.abs() < 36) return;
                final direction = Directionality.of(context);
                final next = (movement < 0) == (direction == TextDirection.ltr);
                _selectPage(_page + (next ? 1 : -1));
              },
              child: IndexedStack(
                index: _page,
                children: [
                  for (final page in widget.pages)
                    _MenuGrid<T>(
                      items: page,
                      columns: 4,
                      showCircles: widget.showCircles,
                      onSelected: widget.onSelected,
                      compact: true,
                    ),
                ],
              ),
            ),
            OneUiPageIndicator(
              count: widget.pages.length,
              currentIndex: _page,
              onDotTapped: _selectPage,
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuGridTile<T> extends StatelessWidget {
  const _MenuGridTile({
    required this.item,
    required this.onSelected,
    required this.showCircle,
    required this.compact,
  });
  final OneUiMenuItem<T> item;
  final ValueChanged<T>? onSelected;
  final bool showCircle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final color = item.destructive
        ? colors.error
        : item.selected
        ? colors.primary
        : colors.onSurface;
    return OneUiTappable(
      onTap: item.enabled ? () => _select(context, item, onSelected) : null,
      enabled: item.enabled,
      semanticsSelected: item.selected,
      borderRadius: OneUiRadius.smBorder,
      child: Opacity(
        opacity: item.enabled ? 1 : 0.45,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ?_menuIcon(
                item,
                color,
                gridExtent: compact ? 32 : 54,
                circle: showCircle ? colors.component : null,
              ),
              SizedBox(height: compact ? 4 : 8),
              Text(
                item.label,
                style: theme.textTheme.caption.copyWith(color: color),
                textAlign: TextAlign.center,
              ),
              if (item.subtitle != null)
                Text(
                  item.subtitle!,
                  style: theme.textTheme.caption,
                  textAlign: TextAlign.center,
                ),
              if (item.badge != null) item.badge!,
            ],
          ),
        ),
      ),
    );
  }
}

/// Presents a drop-down at [position] in navigator overlay coordinates.
///
/// Omit [position] for a toolbar overflow menu. It opens over the trailing
/// corner of the toolbar and follows changes in screen size and safe insets.
Future<T?> showOneUiDropdownMenu<T>({
  required BuildContext context,
  RelativeRect? position,
  required List<OneUiMenuItem<T>> items,
  List<OneUiMenuItem<T>> footerActions = const [],
  String barrierLabel = 'Dismiss',
  bool useBlur = true,
  bool compact = false,
  double? minWidth,
  double maxWidth = 280,
}) => _showMenu<T>(
  context: context,
  position: position,
  toolbar: position == null,
  profile: position == null && compact
      ? OneUiDropdownMenuProfile.compact
      : OneUiDropdownMenuProfile.standard,
  barrierLabel: barrierLabel,
  builder: (_) => OneUiDropdownMenu<T>(
    items: items,
    footerActions: footerActions,
    useBlur: useBlur,
    compact: compact,
    minWidth: minWidth,
    maxWidth: maxWidth,
  ),
);

/// Opens a menu attached to a trigger, tracking scroll and viewport changes.
///
/// Keep [anchorKey] on the trigger and call this function after the trigger
/// and navigator overlay have been laid out. It throws [StateError] if either
/// is unavailable at launch. The result is the chosen item's value, or null
/// if the menu closes without a choice.
///
/// [relayout] can signal additional changes to the trigger, including removal.
/// Set [profile] to override [compact] and [deviceDefault] with a named style.
///
/// ```dart
/// // Store anchorKey in the State that builds the trigger.
/// Widget buildSortButton(
///   BuildContext context,
///   GlobalKey anchorKey,
///   ValueChanged<String> onSort,
/// ) {
///   return OneUiButton(
///     key: anchorKey,
///     label: 'Sort',
///     onPressed: () async {
///       final selected = await showOneUiDropdownMenuFromKey<String>(
///         context: context,
///         anchorKey: anchorKey,
///         items: const [
///           OneUiMenuItem(value: 'name', label: 'Name'),
///           OneUiMenuItem(value: 'recent', label: 'Most recent'),
///         ],
///       );
///       if (context.mounted && selected != null) onSort(selected);
///     },
///   );
/// }
/// ```
Future<T?> showOneUiDropdownMenuFromKey<T>({
  required BuildContext context,
  required GlobalKey anchorKey,
  Listenable? relayout,
  required List<OneUiMenuItem<T>> items,
  List<OneUiMenuItem<T>> footerActions = const [],
  String barrierLabel = 'Dismiss',
  bool useBlur = true,
  bool compact = false,
  bool deviceDefault = false,
  OneUiDropdownMenuProfile? profile,
  double? minWidth,
  double maxWidth = 280,
}) {
  final anchor = anchorKey.currentContext?.findRenderObject();
  final overlay = Navigator.of(context).overlay?.context.findRenderObject();
  if (anchor is! RenderBox ||
      overlay is! RenderBox ||
      !anchor.hasSize ||
      !overlay.hasSize) {
    throw StateError('The menu anchor and navigator overlay must be laid out.');
  }
  final changes = <Listenable?>[relayout];
  var scroll = Scrollable.maybeOf(anchorKey.currentContext!);
  while (scroll != null) {
    changes.add(scroll.position);
    scroll = Scrollable.maybeOf(scroll.context);
  }
  final live = (
    key: anchorKey,
    overlay: overlay,
    changes: Listenable.merge(changes),
  );
  final menu = OneUiDropdownMenu<T>(
    items: items,
    footerActions: footerActions,
    useBlur: useBlur,
    compact: compact,
    deviceDefault: deviceDefault,
    profile: profile,
    minWidth: minWidth,
    maxWidth: maxWidth,
  );
  return _showMenu<T>(
    context: context,
    position: RelativeRect.fromSize(
      MatrixUtils.transformRect(
        anchor.getTransformTo(overlay),
        anchor.paintBounds,
      ),
      overlay.size,
    ),
    liveAnchor: live,
    profile: menu.profile,
    barrierLabel: barrierLabel,
    builder: (_) => menu,
  );
}

/// Presents a pop-out menu at an optional anchor, or near the bottom center.
///
/// If [skipExitFor] returns true for a non-null selection, the menu closes
/// immediately so a follow-up route can animate without a second glass layer.
/// Back and barrier dismissal keep their usual animation.
Future<T?> showOneUiPopoutMenu<T>({
  required BuildContext context,
  RelativeRect? position,
  bool Function(T result)? skipExitFor,
  String barrierLabel = 'Dismiss',
  Color barrierColor = const Color(0x00000000),
  Widget? header,
  List<OneUiMenuItem<T>> gridItems = const [],
  List<OneUiMenuItem<T>> listItems = const [],
  int gridColumns = 4,
  bool? showGridTileCircles,
  List<OneUiMenuItem<T>> pillItems = const [],
  Widget? footerCard,
  List<List<OneUiMenuItem<T>>>? pagedGridItems,
  bool useBlur = true,
  double minWidth = 280,
  double maxWidth = 420,
}) => _showMenu<T>(
  context: context,
  position: position,
  skipExitFor: skipExitFor,
  barrierLabel: barrierLabel,
  barrierColor: barrierColor,
  builder: (_) => OneUiPopoutMenu<T>(
    header: header,
    gridItems: gridItems,
    listItems: listItems,
    gridColumns: gridColumns,
    showGridTileCircles: showGridTileCircles,
    pillItems: pillItems,
    footerCard: footerCard,
    pagedGridItems: pagedGridItems,
    useBlur: useBlur,
    minWidth: minWidth,
    maxWidth: maxWidth,
  ),
);

Future<T?> _showMenu<T>({
  required BuildContext context,
  required RelativeRect? position,
  required String barrierLabel,
  Color barrierColor = const Color(0x00000000),
  required WidgetBuilder builder,
  bool Function(T result)? skipExitFor,
  bool toolbar = false,
  OneUiDropdownMenuProfile profile = OneUiDropdownMenuProfile.standard,
  _MenuAnchor? liveAnchor,
}) {
  final clock = profile == OneUiDropdownMenuProfile.clock;
  final deviceDefault = profile == OneUiDropdownMenuProfile.deviceDefault;
  final navigator = Navigator.of(context);
  final sourceDirection = Directionality.of(context);
  final localDirection =
      sourceDirection == Directionality.maybeOf(navigator.context)
      ? null
      : sourceDirection;
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  // Keep scroll, focus and paged menus when a motion preference change
  // inserts or removes the transition widgets around the menu.
  final contentKey = GlobalKey();
  return navigator.push<T>(
    MotionPopupRoute<T>(
      source: context,
      skipExitFor: skipExitFor,
      target: navigator,
      barrierDismissible: true,
      barrierLabel: barrierLabel,
      barrierColor: barrierColor,
      transitionDuration: profile._overlapsTrigger
          ? _seslMenuEnter
          : OneUiMotion.fast,
      exitDuration: profile._overlapsTrigger
          ? const Duration(milliseconds: 200)
          : OneUiMotion.fast,
      pageBuilder: (context, animation, _) => themes.wrap(
        Builder(
          builder: (context) {
            final media = MediaQuery.of(context);
            final direction = localDirection ?? Directionality.of(context);
            final margin =
                toolbar || clock || profile == OneUiDropdownMenuProfile.compact
                ? 10.0
                : 8.0;
            final insets = EdgeInsets.fromLTRB(
              media.padding.left + margin,
              media.padding.top +
                  (toolbar || profile == OneUiDropdownMenuProfile.compact
                      ? 4
                      : 8),
              media.padding.right + margin,
              math.max(media.padding.bottom, media.viewInsets.bottom) + 8,
            );
            final content = KeyedSubtree(
              key: contentKey,
              child: builder(context),
            );
            final child = localDirection == null
                ? content
                : Directionality(textDirection: direction, child: content);
            final alignment = clock
                ? AlignmentDirectional.topStart.resolve(direction)
                : toolbar || deviceDefault
                ? AlignmentDirectional.topEnd.resolve(direction)
                : position == null
                ? Alignment.bottomCenter
                : Alignment(
                    position.left <= position.right ? -1 : 1,
                    position.top <= position.bottom ? -1 : 1,
                  );
            final curved = animation.drive(
              CurveTween(curve: OneUiMotion.decelerate),
            );
            Widget positionMenu(RelativeRect? at) => CustomSingleChildLayout(
              delegate: _MenuPosition(
                at,
                insets,
                direction,
                toolbar: toolbar,
                profile: profile,
              ),
              child: ModalRoute.of(context)!.transitionDuration == Duration.zero
                  ? child
                  : profile._overlapsTrigger
                  ? DualTransitionBuilder(
                      animation: animation,
                      forwardBuilder: (_, progress, content) =>
                          _overlapMenuMotion(
                            progress,
                            alignment,
                            opening: true,
                            child: content,
                          ),
                      reverseBuilder: (_, progress, content) =>
                          _overlapMenuMotion(
                            progress,
                            alignment,
                            opening: false,
                            child: content,
                          ),
                      child: child,
                    )
                  : FadeTransition(
                      opacity: curved,
                      child: ScaleTransition(
                        alignment: alignment,
                        scale: curved.drive(Tween(begin: 0.92, end: 1.0)),
                        child: child,
                      ),
                    ),
            );
            if (liveAnchor == null) return positionMenu(position);
            return _AnchoredMenu(
              anchor: liveAnchor,
              initialPosition: position!,
              insets: insets,
              builder: positionMenu,
            );
          },
        ),
      ),
      transitionBuilder: (_, _, _, child) => child,
    ),
  );
}

const _seslMenuEnter = Duration(milliseconds: 350);

Widget _overlapMenuMotion(
  Animation<double> progress,
  Alignment alignment, {
  required bool opening,
  required Widget? child,
}) {
  return FadeTransition(
    opacity: opening
        ? progress
              .drive(CurveTween(curve: const Interval(0, 200 / 350)))
              .drive(Tween(begin: 0.0, end: 1.0))
        : progress.drive(Tween(begin: 1.0, end: 0.0)),
    child: ScaleTransition(
      alignment: alignment,
      scale: progress
          .drive(
            CurveTween(
              curve: opening ? OneUiMotion.standard : OneUiMotion.sineInOut33,
            ),
          )
          .drive(Tween(begin: opening ? .8 : 1.0, end: opening ? 1.0 : .8)),
      child: child,
    ),
  );
}

typedef _MenuAnchor = ({GlobalKey key, RenderBox overlay, Listenable changes});

class _AnchoredMenu extends StatefulWidget {
  const _AnchoredMenu({
    required this.anchor,
    required this.initialPosition,
    required this.insets,
    required this.builder,
  });
  final _MenuAnchor anchor;
  final RelativeRect initialPosition;
  final EdgeInsets insets;
  final Widget Function(RelativeRect) builder;
  @override
  State<_AnchoredMenu> createState() => _AnchoredMenuState();
}

class _AnchoredMenuState extends State<_AnchoredMenu> {
  late RelativeRect _position = widget.initialPosition;
  bool _scheduled = false;

  @override
  void initState() {
    super.initState();
    widget.anchor.changes.addListener(_schedule);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Rotation can change the trigger's bounds while retaining the same insets.
    MediaQuery.sizeOf(context);
    _schedule();
  }

  @override
  void didUpdateWidget(_AnchoredMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.insets != oldWidget.insets) _schedule();
  }

  void _schedule() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;
      final anchor = widget.anchor;
      final render = anchor.key.currentContext?.findRenderObject();
      final overlay = anchor.overlay;
      Rect bounds(RenderObject box) => MatrixUtils.transformRect(
        box.getTransformTo(overlay),
        box.paintBounds,
      );
      if (render is RenderBox &&
          render.attached &&
          render.hasSize &&
          overlay.attached) {
        final rect = bounds(render);
        var visible = widget.insets.deflateRect(Offset.zero & overlay.size);
        for (
          RenderObject? parent = render.parent;
          parent != null && parent != overlay;
          parent = parent.parent
        ) {
          if (parent is RenderAbstractViewport) {
            visible = visible.intersect(bounds(parent));
          }
        }
        if (!visible.isEmpty && rect.overlaps(visible)) {
          final position = RelativeRect.fromSize(rect, overlay.size);
          if (position != _position) setState(() => _position = position);
          return;
        }
      }
      final route = ModalRoute.of(context);
      if (route != null && route.isActive) route.navigator?.removeRoute(route);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    widget.anchor.changes.removeListener(_schedule);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_position);
}

class _MenuPosition extends SingleChildLayoutDelegate {
  const _MenuPosition(
    this.position,
    this.insets,
    this.direction, {
    required this.toolbar,
    required this.profile,
  });
  final RelativeRect? position;
  final EdgeInsets insets;
  final TextDirection direction;
  final bool toolbar;
  final OneUiDropdownMenuProfile profile;

  double _below(Rect rect) => switch (profile) {
    OneUiDropdownMenuProfile.compact ||
    OneUiDropdownMenuProfile.floatingToolbar => rect.center.dy - 30,
    OneUiDropdownMenuProfile.clock => rect.center.dy - 12,
    OneUiDropdownMenuProfile.deviceDefault => rect.top + 6,
    _ => rect.bottom + 4,
  };

  double _above(Rect rect) => switch (profile) {
    OneUiDropdownMenuProfile.compact ||
    OneUiDropdownMenuProfile.floatingToolbar => rect.center.dy + 30,
    OneUiDropdownMenuProfile.clock => rect.center.dy + 12,
    OneUiDropdownMenuProfile.deviceDefault => rect.bottom - 6,
    _ => rect.top - 4,
  };

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final size = constraints.biggest;
    final rect = position?.toRect(Offset.zero & size);
    final availableHeight = math.max(0.0, size.height - insets.vertical);
    final sideHeight = rect == null
        ? availableHeight
        : math.max(
            _above(rect) - insets.top,
            size.height - insets.bottom - _below(rect),
          );
    return BoxConstraints(
      maxWidth: math.max(0, size.width - insets.horizontal),
      maxHeight: sideHeight < 100
          ? availableHeight
          : math.min(availableHeight, sideHeight),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final rect = position?.toRect(Offset.zero & size);
    if (rect == null) {
      if (toolbar) {
        return Offset(
          direction == TextDirection.rtl
              ? insets.left
              : size.width - insets.right - childSize.width,
          insets.top,
        );
      }
      return Offset(
        insets.left + (size.width - insets.horizontal - childSize.width) / 2,
        math.max(insets.top, size.height - insets.bottom - childSize.height),
      );
    }
    final overhang = profile == OneUiDropdownMenuProfile.clock ? 14 : 10;
    final x = profile._overlapsTrigger
        ? (direction == TextDirection.ltr
              ? rect.right + overhang - childSize.width
              : rect.left - overhang)
        : direction == TextDirection.ltr
        ? rect.left
        : rect.right - childSize.width;
    final below = _below(rect);
    final above = _above(rect) - childSize.height;
    final y = below + childSize.height <= size.height - insets.bottom
        ? below
        : above;
    return Offset(
      x.clamp(
        insets.left,
        math.max(insets.left, size.width - insets.right - childSize.width),
      ),
      y.clamp(
        insets.top,
        math.max(insets.top, size.height - insets.bottom - childSize.height),
      ),
    );
  }

  @override
  bool shouldRelayout(_MenuPosition oldDelegate) =>
      position != oldDelegate.position ||
      toolbar != oldDelegate.toolbar ||
      profile != oldDelegate.profile ||
      insets != oldDelegate.insets ||
      direction != oldDelegate.direction;
}
