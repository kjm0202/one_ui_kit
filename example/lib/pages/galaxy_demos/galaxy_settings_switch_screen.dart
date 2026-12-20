import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

/// SecSwitchPreferenceScreen uses match_parent, including the portion
/// behind PreferenceFragmentCompat's overlaid divider.
OneUiCardGroup settingsSwitchGroup(BuildContext context, List<Widget> rows) {
  final inset = OneUiSpacing.listDividerInsetOf(context);
  final thickness = OneUiSpacing.listDividerThicknessOf(
    context,
    settings: true,
  );
  return OneUiCardGroup(
    showDividers: false,
    children: [
      for (final (index, row) in rows.indexed)
        Stack(
          children: [
            row,
            if (index < rows.length - 1)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: OneUiDivider(
                    indent: inset,
                    endIndent: inset,
                    thickness: thickness,
                    height: thickness,
                  ),
                ),
              ),
          ],
        ),
    ],
  );
}

/// sesl_switch_preference_screen_widget_divider is independent of the
/// leading action. Its 13 dp blank start is part of the switch hit target.
class GalaxySettingsSwitchScreen extends StatelessWidget {
  const GalaxySettingsSwitchScreen({
    super.key,
    required this.content,
    required this.value,
    required this.onChanged,
    required this.label,
  });
  final OneUiListTile content;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final split = OneUiSpacing.listDividerThicknessOf(
      context,
      split: true,
      settings: true,
    );
    final end = MediaQuery.sizeOf(context).width < 251 ? 16.0 : 22.0;
    return Stack(
      children: [
        Row(
          children: [
            Expanded(child: content),
            OneUiVerticalDivider(
              height: 22,
              width: split,
              thickness: split,
              color: MediaQuery.highContrastOf(context)
                  ? null
                  : theme.isDark
                  ? OneUiColors.darkSwitchDivider
                  : OneUiColors.lightSwitchDivider,
            ),
            SizedBox(width: end + 45),
          ],
        ),
        PositionedDirectional(
          top: 0,
          bottom: 0,
          end: end,
          width: 45,
          child: OneUiSwitch(
            compact: true,
            trackAlignment: AlignmentDirectional.centerEnd,
            semanticsLabel: label,
            value: value,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
