# One UI Kit

Build a Flutter settings screen with a large, collapsible title, grouped rows
and switches. Or use a single picker, menu or button in an existing Material
or Cupertino app. One UI Kit is an independent implementation inspired by
Samsung One UI 8.5 and 9. Its only runtime dependency is the Flutter SDK.

## Getting started

The 1.0.0 package targets Flutter 3.50.0 or later and Dart 3.14.0 or later
in the Dart 3 series. From a local checkout, point a Flutter application's
dependency at the package directory and run `flutter pub get`.

```yaml
dependencies:
  one_ui_kit:
    path: ../one_ui_kit
```

For the hosted release, use `flutter pub add one_ui_kit` once the package
is available on pub.dev.

## A settings screen

Paste this into `lib/main.dart`. Scroll up to collapse the title. Toggle the
switch to update the subtitle. The value is local to the example.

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

`OneUiApp` follows system brightness by default. Pass `theme` and `darkTheme`
to customize both palettes. `OneUiCollapsingList(adaptiveHeader: true)`
uses the available window height, so short landscape windows get a compact
toolbar. Supply `startCollapsed: true` to open a long list at its first row.

## Using individual widgets

Import `package:one_ui_kit/one_ui_kit.dart` alongside your usual Flutter
imports. This widget can sit inside an existing page. It uses the surrounding
navigator to show a date picker and ignores cancellation.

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

Wrap part of a page in `OneUiTheme` to change its accent, typeface or blur
settings. Fonts are optional. `OneUiTypography.loadDeviceFonts()` can use
compatible fonts already installed on Android. Other devices use font
fallbacks, so line breaks can differ.

## Finding a component

| For | Start with |
| --- | --- |
| Page layout | `OneUiApp`, `OneUiApp.router`, `OneUiScaffold`, `OneUiPageRoute` |
| Large titles and lists | `OneUiCollapsingList`, `OneUiSliverAppBar`, `OneUiCardGroup`, `OneUiListTile` |
| Navigation | `OneUiNavigationBar`, `OneUiNavigationRail`, `OneUiTabView` |
| Input | `OneUiButton`, `OneUiTextFormField`, `OneUiSwitch`, `OneUiSlider` |
| Decisions and feedback | `showOneUiDialog`, `showOneUiBottomSheet`, `showOneUiToast` |
| Pickers | `showOneUiDatePicker`, `showOneUiTimePicker`, `showOneUiColorPicker` |
| Styles | `OneUiColorScheme`, `OneUiTypography`, `OneUiSpacing`, `OneUiRadius`, `OneUiMotion` |
| Icons and badges | `OneUiIcons`, `OneUiIcon`, `OneUiAppIcon.image`, `OneUiBadge` |

## Try the gallery

From a source checkout, run `cd example`, `flutter pub get` and `flutter run`.
The gallery has searchable previews, live Dart snippets and nine Korean app
demos. Try **Apps → Gallery → Open example → 메뉴 → 설정** for a menu that
opens a selection dialog. On iOS, use **Back to Gallery** at the top of a
demo. On Android, use the system back gesture or button.

The repository includes a longer usage guide in `doc/usage.md` and the
gallery instructions in `example/README.md`. The package example is a
standalone Flutter screen with no image or font assets.

## Trademarks and artwork

Samsung, Samsung Galaxy and One UI are trademarks or registered trademarks
of Samsung Electronics Co., Ltd. This independent project has no affiliation
with, sponsorship from or endorsement by Samsung Electronics Co., Ltd.

The Samsung app icons in the gallery belong to their respective rights
holders. The package archive excludes the gallery images and device
resource archives. Use your own authorized artwork with `OneUiAppIcon.image`.

The library includes monochrome paths adapted from Samsung app drawables
and custom-drawn glyphs. Third-party artwork, fonts and trademarks
remain the property of their respective rights holders.

## License

This project is licensed under the [MIT License](LICENSE). Third-party artwork,
fonts and trademarks remain the property of their respective rights holders.
