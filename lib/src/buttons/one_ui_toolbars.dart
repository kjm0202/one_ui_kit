import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/icons.dart';
import 'one_ui_button.dart';

/// An icon action shared by floating, action and bottom bars.
@immutable
class OneUiToolbarAction {
  /// Describes an action reused by a floating, action, or bottom bar.
  const OneUiToolbarAction({
    required this.icon,
    this.label,
    this.onPressed,
    this.selected = false,
    this.destructive = false,
    this.badge,
    this.semanticsLabel,
  });

  /// Glyph identifying the action.
  final OneUiIconData icon;

  /// Action caption used by bars that display text.
  final String? label;

  /// Called on activation. Null leaves the action disabled.
  final VoidCallback? onPressed;

  /// Adds selected emphasis to an active action.
  final bool selected;

  /// Uses the theme's destructive color where the containing bar supports it.
  final bool destructive;

  /// Optional indicator for bars that display badges with their icons.
  final Widget? badge;

  /// Accessible action name. Supply a localized name for an icon without a
  /// visible label.
  final String? semanticsLabel;
}

/// A floating translucent capsule containing two to five actions.
class OneUiFloatingToolbar extends StatelessWidget {
  /// Creates a capsule of two to five actions, suitable for a scaffold's
  /// floating toolbar slot.
  const OneUiFloatingToolbar({
    super.key,
    required this.actions,
    this.showLabels = true,
    this.enableBlur,
  }) : assert(actions.length >= 2 && actions.length <= 5);

  /// Actions in reading order. Must contain between two and five items.
  final List<OneUiToolbarAction> actions;

  /// Shows captions below the action glyphs when present.
  final bool showLabels;

  /// Optional local blur preference. Null follows the inherited theme.
  final bool? enableBlur;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final blur = enableBlur ?? theme.blurEnabled;
    final tint = theme.colorScheme.blurTint;
    return OneUiBlurSurface(
      shape: const StadiumBorder(),
      sigma: 14,
      enableBlur: enableBlur,
      color: blur && tint == OneUiColors.lightBlurTint
          ? OneUiColors.white.withValues(alpha: .6)
          : null,
      padding: const EdgeInsets.all(6),
      shadows: const [
        BoxShadow(
          color: Color(0x40000000),
          blurRadius: 16.2,
          offset: Offset(0, 7),
        ),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final action in actions)
            Flexible(
              child: SizedBox(
                width: 54,
                child: _ToolbarItem(
                  action: action,
                  showLabel: showLabels,
                  compact: true,
                  floating: true,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One to three equally sized actions in a bottom capsule.
class OneUiActionBar extends StatelessWidget {
  /// Creates a capsule for one to three actions, such as saving and
  /// cancelling an edit.
  const OneUiActionBar({
    super.key,
    required this.actions,
    this.showIcons = false,
    this.expanded = true,
    this.compact = false,
  }) : assert(actions.length >= 1 && actions.length <= 3);

  /// Actions arranged in reading order inside the bar.
  final List<OneUiToolbarAction> actions;

  /// Shows icons alongside labels. If a slot cannot fit both, the icon
  /// remains visible and the label stays available to screen readers.
  final bool showIcons;

  /// Allocates equal-width action slots across a bounded parent.
  final bool expanded;

  /// Compact cancel/save capsule used by Calendar and Clock.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final lightCapsule =
        compact &&
        !theme.isDark &&
        colors.containerBackground == OneUiColors.lightContainerBackground &&
        MediaQuery.maybeHighContrastOf(context) != true;
    // DividerButtonLayout selects a translucent outline over the capsule.
    // Preserve custom surfaces and the higher contrast fallback.
    final stockDivider =
        lightCapsule ||
        (compact &&
            theme.isDark &&
            colors.containerBackground == OneUiColors.darkContainerBackground &&
            MediaQuery.maybeHighContrastOf(context) != true);
    final labelSize = compact && !showIcons ? 17.0 : null;
    final bar = LayoutBuilder(
      builder: (context, constraints) {
        final fill = expanded && constraints.hasBoundedWidth;
        final slotWidth =
            (constraints.maxWidth -
                (compact ? 12 : 16) -
                (actions.length - 1)) /
            actions.length;
        // Reserve button padding, glyph and gap, then at least two em
        // for the label. A row of clipped single letters is hard to scan.
        final font = MediaQuery.textScalerOf(context).scale(compact ? 14 : 16);
        final iconsOnly =
            showIcons && slotWidth < (compact ? 56 : 70) + 2 * font;
        final buttons = <Widget>[];
        for (var i = 0; i < actions.length; i++) {
          final action = actions[i];
          final label = iconsOnly ? null : action.label;
          if (i > 0) {
            buttons.add(
              Container(
                width: 1,
                height: 16,
                color: stockDivider
                    ? (theme.isDark
                          ? const Color(0x3BA3A3A7)
                          : const Color(0x3B848487))
                    : colors.onSurface.withValues(alpha: 0.28),
              ),
            );
          }
          Widget? caption = label == null
              ? null
              : Text(
                  label,
                  style: labelSize == null
                      ? null
                      : TextStyle(
                          fontSize: labelSize,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                );
          // Center the visible Hangul ink without moving the action target.
          if (caption != null &&
              labelSize != null &&
              OneUiTypography.usesNarrowHangul(
                theme.textTheme.labelLarge,
                text: label,
              )) {
            caption = Transform.translate(
              offset: const Offset(0, -2 / 3),
              child: caption,
            );
          }
          Widget button = OneUiButton(
            size: compact ? OneUiButtonSize.small : OneUiButtonSize.medium,
            icon: showIcons || action.label == null ? action.icon : null,
            onPressed: action.onPressed,
            variant: OneUiButtonVariant.text,
            foregroundColor: action.destructive
                ? colors.error
                : action.selected
                ? colors.primary
                : colors.onSurface,
            semanticsLabel:
                action.semanticsLabel ??
                (iconsOnly ? action.label : null) ??
                (action.label == null ? action.icon.name : null),
            expanded: fill,
            child: caption,
          );
          if (compact) {
            button = ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: button,
            );
          }
          if (action.badge != null) {
            button = Stack(
              clipBehavior: Clip.none,
              children: [
                button,
                PositionedDirectional(
                  top: 0,
                  end: 0,
                  child: IgnorePointer(child: action.badge!),
                ),
              ],
            );
          }
          button = Semantics(selected: action.selected, child: button);
          buttons.add(fill ? Expanded(child: button) : Flexible(child: button));
        }
        return DecoratedBox(
          decoration: ShapeDecoration(
            color: lightCapsule
                ? const Color(0xFFF9F9F9)
                : theme.isDark
                ? colors.foreground
                : colors.containerBackground,
            shape: StadiumBorder(
              side: lightCapsule
                  ? BorderSide.none
                  : BorderSide(color: colors.border, width: 0.5),
            ),
            shadows: const [
              BoxShadow(
                color: Color(0x26000000),
                blurRadius: 14,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: compact
                ? const EdgeInsets.all(6)
                : const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: Row(
              mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
              children: buttons,
            ),
          ),
        );
      },
    );
    if (!compact) return bar;
    return Align(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 12 + actions.length * (272 / 3) + actions.length - 1,
        ),
        child: bar,
      ),
    );
  }
}

/// A bottom utility capsule with an optional separate circular action.
class OneUiSimpleLowerBar extends StatelessWidget {
  /// Creates a lower capsule with up to three content slots and an optional
  /// separate action.
  const OneUiSimpleLowerBar({
    super.key,
    this.leading,
    this.center,
    this.trailing,
    this.actionButton,
    this.actionIcon,
    this.onActionPressed,
    this.actionSemanticsLabel,
    this.blur = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 22, vertical: 5),
  });

  /// Content at the start of the capsule in reading order.
  final Widget? leading;

  /// Optional content between the leading and trailing slots.
  final Widget? center;

  /// Content at the end of the capsule, before any separate action button.
  final Widget? trailing;

  /// Custom contents of the separate action circle, overriding [actionIcon].
  final Widget? actionButton;

  /// Icon displayed in the separate action circle when no custom child is set.
  final OneUiIconData? actionIcon;

  /// Callback for the circle. Omit when [actionButton] handles input itself.
  final VoidCallback? onActionPressed;

  /// Optional accessible label for the separate action.
  final String? actionSemanticsLabel;

  /// Requests a translucent blurred capsule where allowed by the theme.
  final bool blur;

  /// Insets around the capsule's slots.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = OneUiTheme.of(context).colorScheme;
    final content = LayoutBuilder(
      builder: (context, constraints) {
        final bounded = constraints.hasBoundedWidth;
        return Row(
          mainAxisSize: bounded ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (leading != null) Flexible(child: leading!),
            if (leading != null && center != null) const SizedBox(width: 12),
            if (center != null)
              if (bounded)
                Expanded(child: center!)
              else
                Flexible(child: center!),
            if (trailing != null && (leading != null || center != null))
              const SizedBox(width: 12),
            if (trailing != null) Flexible(child: trailing!),
          ],
        );
      },
    );
    final pill = blur
        ? OneUiBlurSurface(
            shape: const StadiumBorder(),
            constraints: const BoxConstraints(minHeight: 48),
            padding: padding,
            child: content,
          )
        : ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: colors.foreground,
                shape: const StadiumBorder(),
              ),
              child: Padding(padding: padding, child: content),
            ),
          );
    if (actionButton == null && actionIcon == null) return pill;

    final label = actionSemanticsLabel ?? actionIcon?.name;
    final glyph =
        actionButton ??
        OneUiIcon(actionIcon!, size: 32, color: colors.onSurface);
    Widget action = SizedBox.square(
      dimension: 60,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: colors.foreground,
          shape: const CircleBorder(),
        ),
        child: Center(child: glyph),
      ),
    );
    if (actionButton == null || onActionPressed != null) {
      action = OneUiTappable(
        onTap: onActionPressed,
        shape: const CircleBorder(),
        semanticsLabel: label,
        child: label == null ? action : ExcludeSemantics(child: action),
      );
    } else if (actionSemanticsLabel != null) {
      action = Semantics(label: actionSemanticsLabel, child: action);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final bounded = constraints.hasBoundedWidth;
        return Row(
          mainAxisSize: bounded ? MainAxisSize.max : MainAxisSize.min,
          children: [
            if (bounded) Expanded(child: pill) else Flexible(child: pill),
            const SizedBox(width: 21),
            action,
          ],
        );
      },
    );
  }
}

/// A bottom dock with evenly spaced icon and optional label actions.
class OneUiBottomBar extends StatelessWidget {
  /// Creates a bottom toolbar with one or more actions. Use
  /// [OneUiBottomBar.browser] for an edge-to-edge icon strip or
  /// [OneUiBottomBar.dock] for app widgets.
  const OneUiBottomBar({
    super.key,
    required this.actions,
    this.showLabels = true,
    this.blur = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 17, vertical: 10),
  }) : items = null,
       _browser = false,
       trailingAction = null,
       assert(actions.length >= 1);

  /// Edge-to-edge, 48 dp icon toolbar used by Samsung Internet.
  const OneUiBottomBar.browser({super.key, required this.actions})
    : items = null,
      trailingAction = null,
      showLabels = false,
      blur = false,
      padding = EdgeInsets.zero,
      _browser = true,
      assert(actions.length >= 1);

  /// Creates the 99 dp app dock with 60 dp app slots and an optional drawer.
  const OneUiBottomBar.dock({
    super.key,
    required List<Widget> items,
    this.trailingAction,
    this.blur = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 17, vertical: 10),
  }) : items = items,
       _browser = false,
       actions = const [],
       showLabels = false,
       assert(items.length >= 1);

  /// Actions in reading order for standard and browser toolbars.
  final List<OneUiToolbarAction> actions;

  /// Shows action captions in the standard toolbar.
  final bool showLabels;
  final bool _browser;

  /// App widgets displayed by the dock constructor.
  final List<Widget>? items;

  /// Optional trailing 24 dp action, such as an app drawer icon.
  final Widget? trailingAction;

  /// Requests a translucent bar background where blur is available.
  final bool blur;

  /// Insets around the bar's actions or app slots.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final dockItems = items;
    if (dockItems != null) return _buildDock(context, dockItems);

    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    // Samsung Internet's unthemed, non-blurred BottombarColor profile.
    // Preserve the app's own palette when the surface or foreground changes.
    final browserPalette =
        _browser &&
        MediaQuery.maybeHighContrastOf(context) != true &&
        (theme.isDark
            ? colors.containerBackground ==
                      OneUiColors.darkContainerBackground &&
                  colors.onSurface == OneUiColors.darkSettingsTitle
            : colors.containerBackground ==
                      OneUiColors.lightContainerBackground &&
                  colors.onSurface == OneUiColors.lightSettingsTitle);
    final browserInk = browserPalette
        ? Color(theme.isDark ? 0xffccccce : 0xff4d4d52)
        : null;
    final content = LayoutBuilder(
      builder: (context, constraints) {
        final fill = constraints.hasBoundedWidth;
        return Row(
          mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: _browser
              ? CrossAxisAlignment.stretch
              : CrossAxisAlignment.center,
          children: [
            for (final action in actions)
              if (fill)
                Expanded(
                  child: _ToolbarItem(
                    action: action,
                    showLabel: showLabels,
                    compact: _browser,
                    iconColor: browserInk,
                  ),
                )
              else
                Flexible(
                  child: _ToolbarItem(
                    action: action,
                    showLabel: showLabels,
                    compact: _browser,
                    iconColor: browserInk,
                  ),
                ),
          ],
        );
      },
    );
    if (_browser) {
      return ColoredBox(
        color: browserPalette
            ? Color(theme.isDark ? 0xff17171a : 0xfff6f6f6)
            : colors.containerBackground,
        child: SizedBox(height: 48, child: content),
      );
    }
    return blur
        ? OneUiBlurSurface(
            borderRadius: OneUiRadius.cardBorder,
            padding: padding,
            child: content,
          )
        : DecoratedBox(
            decoration: ShapeDecoration(
              color: colors.containerBackground,
              shape: const OneUiSquircleBorder(
                borderRadius: OneUiRadius.cardBorder,
              ),
            ),
            child: Padding(padding: padding, child: content),
          );
  }

  Widget _buildDock(BuildContext context, List<Widget> dockItems) {
    final colors = OneUiTheme.of(context).colorScheme;
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(25)),
    );
    final slots = <Widget>[
      for (final item in dockItems) SizedBox.square(dimension: 60, child: item),
      if (trailingAction != null)
        SizedBox.square(dimension: 24, child: trailingAction),
    ];
    final content = LayoutBuilder(
      builder: (context, constraints) {
        final minimumWidth =
            dockItems.length * 60.0 + (trailingAction == null ? 0.0 : 24.0);
        if (constraints.hasBoundedWidth &&
            constraints.maxWidth >= minimumWidth) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: slots,
          );
        }
        final row = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < slots.length; i++) ...[
              if (i > 0) const SizedBox(width: 25),
              slots[i],
            ],
          ],
        );
        // Keep the source slot sizes usable on unusually narrow screens.
        return constraints.hasBoundedWidth
            ? SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: row,
              )
            : row;
      },
    );
    return SizedBox(
      height: 99,
      child: blur
          ? OneUiBlurSurface(shape: shape, padding: padding, child: content)
          : DecoratedBox(
              decoration: ShapeDecoration(
                color: colors.containerBackground,
                shape: shape,
              ),
              child: Padding(padding: padding, child: content),
            ),
    );
  }
}

class _ToolbarItem extends StatelessWidget {
  const _ToolbarItem({
    required this.action,
    required this.showLabel,
    this.compact = false,
    this.floating = false,
    this.iconColor,
  });
  final Color? iconColor;
  final OneUiToolbarAction action;
  final bool showLabel;
  final bool compact;
  final bool floating;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final color = action.destructive
        ? colors.error
        : action.selected
        ? colors.primary
        : iconColor ?? colors.onSurface;
    final label = showLabel ? action.label : null;
    final icon = OneUiIcon(action.icon, size: compact ? 24 : 28, color: color);
    final glyph = action.badge == null
        ? icon
        : Stack(
            clipBehavior: Clip.none,
            children: [
              icon,
              PositionedDirectional(
                top: -2,
                end: -4,
                child: IgnorePointer(child: action.badge!),
              ),
            ],
          );
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (floating)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: glyph,
          )
        else
          glyph,
        if (label != null) ...[
          if (!floating) SizedBox(height: compact ? 2 : 6),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall.copyWith(
              fontSize: compact ? 10 : 12,
              fontWeight: FontWeight.w400,
              height: floating ? 1.3 : null,
              color: color,
            ),
          ),
        ],
      ],
    );
    final semanticsLabel =
        action.semanticsLabel ??
        (label == null ? action.label ?? action.icon.name : null);
    return OneUiTappable(
      onTap: action.onPressed,
      semanticsLabel: semanticsLabel,
      semanticsSelected: action.selected,
      borderRadius: OneUiRadius.pillBorder,
      child: Opacity(
        opacity: action.onPressed == null ? 0.4 : 1,
        child: Container(
          constraints: BoxConstraints(
            minWidth: compact ? 54 : 60,
            minHeight: floating ? 41 : (compact ? 44 : 60),
          ),
          padding: EdgeInsets.symmetric(
            vertical: floating ? 0 : 3,
            horizontal: 2,
          ),
          child: Center(
            heightFactor: floating ? 1 : null,
            child: semanticsLabel != null && action.badge == null
                ? ExcludeSemantics(child: content)
                : content,
          ),
        ),
      ),
    );
  }
}
