# One UI Kit

[pub.dev](https://pub.dev/packages/one_ui_kit) · [API reference](https://pub.dev/documentation/one_ui_kit/latest/) · [Example](https://pub.dev/packages/one_ui_kit/example) · [Changelog](https://pub.dev/packages/one_ui_kit/changelog)

One UI Kit is a Flutter widget library inspired by Samsung One UI 8.5 and 9.
Build a settings page with a collapsible title and grouped controls, or add
a single picker to an existing Material or Cupertino app. The Flutter SDK
is the only runtime dependency.

## Installation

One UI Kit 1.0.0 requires Flutter 3.50.0 or later and Dart 3.14.0 or later
in the Dart 3 series.

Run this command in your Flutter project directory.

```sh
flutter pub add one_ui_kit
```

To specify the version in `pubspec.yaml` yourself, add the dependency below
and run `flutter pub get`.

```yaml
dependencies:
  one_ui_kit: ^1.0.0
```

## Build a settings page

Paste this example into `lib/main.dart` and run `flutter run`. Scroll up to
collapse the title, then tap the switch to change the Wi-Fi subtitle.
The switch only changes the label in this example.

```dart
import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void main() => runApp(const OneUiApp(home: SettingsPage()));

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _wifiEnabled = true;

  @override
  Widget build(BuildContext context) {
    return OneUiScaffold(
      body: OneUiCollapsingList(
        title: 'Settings',
        adaptiveHeader: true,
        children: [
          OneUiCardGroup.settings(
            header: 'Connections',
            children: [
              OneUiListTile.settings(
                title: 'Wi-Fi',
                subtitle: _wifiEnabled ? 'On' : 'Off',
                leading: const OneUiIcon(OneUiIcons.wifi),
                trailing: OneUiSwitch(
                  compact: true,
                  value: _wifiEnabled,
                  onChanged: (value) => setState(() => _wifiEnabled = value),
                  semanticsLabel: 'Wi-Fi',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
```

`OneUiCollapsingList` uses a compact toolbar when `adaptiveHeader` is enabled
and the window is too short for a large title. To open the page with the
title already collapsed, set `startCollapsed: true`.

## Add a date picker to an existing app

Keep your `MaterialApp` or `CupertinoApp`. Call `dateButton(context, onPicked)`
from a widget below your app’s `Navigator`. The button opens a picker for
the current and following calendar years. Dismissing it leaves the previous
selection unchanged.

```dart
import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget dateButton(BuildContext context, ValueChanged<DateTime> onPicked) {
  return OneUiButton(
    label: 'Choose date',
    onPressed: () async {
      final today = DateTime.now();
      final value = await showOneUiDatePicker(
        context: context,
        firstDate: DateTime(today.year),
        lastDate: DateTime(today.year + 1, 12, 31),
        initialDate: today,
      );
      if (context.mounted && value != null) onPicked(value);
    },
  );
}
```

## Choose a component

| Task | Start with |
| --- | --- |
| Set up routing | [OneUiApp](https://pub.dev/documentation/one_ui_kit/latest/one_ui_kit/OneUiApp-class.html), `OneUiApp.router`, `OneUiPageRoute` |
| Group settings | [OneUiCardGroup](https://pub.dev/documentation/one_ui_kit/latest/one_ui_kit/OneUiCardGroup-class.html), `OneUiListTile`, `OneUiSwitch` |
| Adapt navigation to screen width | [OneUiScaffold](https://pub.dev/documentation/one_ui_kit/latest/one_ui_kit/OneUiScaffold-class.html), `OneUiNavigationBar`, `OneUiNavigationRail` |
| Collect input | [OneUiTextFormField](https://pub.dev/documentation/one_ui_kit/latest/one_ui_kit/OneUiTextFormField-class.html), `OneUiDropdownFormField`, `OneUiSlider` |
| Ask for confirmation or show feedback | [showOneUiDialog](https://pub.dev/documentation/one_ui_kit/latest/one_ui_kit/showOneUiDialog.html), `showOneUiBottomSheet`, `showOneUiToast` |
| Pick a date, time or color | [showOneUiDatePicker](https://pub.dev/documentation/one_ui_kit/latest/one_ui_kit/showOneUiDatePicker.html), `showOneUiTimePicker`, `showOneUiColorPicker` |
| Display icons and badges | [OneUiIcons](https://pub.dev/documentation/one_ui_kit/latest/one_ui_kit/OneUiIcons-class.html), `OneUiIcon`, `OneUiAppIcon.image`, `OneUiBadge` |

## Customize the theme

`OneUiApp` follows the system’s light or dark setting by default. Pass
`OneUiThemeData.light()` to `theme` and `OneUiThemeData.dark()` to `darkTheme`.
Both accept `primaryColor`, `fontFamily` and `blurEnabled`.

To style just one section, wrap it in [OneUiTheme](https://pub.dev/documentation/one_ui_kit/latest/one_ui_kit/OneUiTheme-class.html).
Inside that section, use `OneUiTheme.of(context)` to read the active color
scheme and text styles.

The package ships without font files. On Android, you can optionally call
`WidgetsFlutterBinding.ensureInitialized()` and then
`await OneUiTypography.loadDeviceFonts()` before `runApp` to use compatible
fonts already installed on the device.

## License and attribution

One UI Kit is an independent project with no affiliation with, sponsorship
from or endorsement by Samsung Electronics Co., Ltd. Samsung, Samsung Galaxy
and One UI are trademarks or registered trademarks of Samsung Electronics
Co., Ltd.

The project uses the [MIT License](https://pub.dev/packages/one_ui_kit/license).
Third-party artwork, fonts and trademarks remain the property of their
respective rights holders. The icon library includes monochrome paths
adapted from Samsung app drawables and eight original kit glyphs.

The Samsung app icons in the source repository’s gallery are excluded from
the pub.dev package. Use artwork you own or have permission to use with
`OneUiAppIcon.image`.
