# One UI Kit

[pub.dev](https://pub.dev/packages/one_ui_kit) · [API reference](https://pub.dev/documentation/one_ui_kit/latest/) · [Example](https://pub.dev/packages/one_ui_kit/example) · [Changelog](https://pub.dev/packages/one_ui_kit/changelog)

![One UI Kit for Flutter](screenshots/banner.png)

One UI Kit is a Flutter widget library inspired by Samsung One UI 8.5 and 9.


## Installation

One UI Kit 1.0.0 requires Flutter 3.50 or later.

Run this command in your Flutter project directory:

```sh
flutter pub add one_ui_kit
```

## Customize the theme

`OneUiApp` follows the system’s light or dark setting by default. Pass
`OneUiThemeData.light()` to `theme` and `OneUiThemeData.dark()` to `darkTheme`.
Both accept `primaryColor` for the accent color, `fontFamily` for the font, and
`blurEnabled` for background blur.

To style just one section, wrap it in [OneUiTheme](https://pub.dev/documentation/one_ui_kit/latest/one_ui_kit/OneUiTheme-class.html).
Inside that section, call `OneUiTheme.of(context)` to read the active color
scheme and text styles.

The package ships without font files. To use compatible fonts already installed
on Android, call `WidgetsFlutterBinding.ensureInitialized()` and then
`await OneUiTypography.loadDeviceFonts()` before `runApp`.

## License and notice

One UI Kit is an unofficial project with no affiliation with Samsung Electronics Co., Ltd. Samsung, Samsung Galaxy, and One UI are trademarks or registered trademarks of Samsung Electronics Co., Ltd.

This project is licensed under the [MIT License](https://pub.dev/packages/one_ui_kit/license). However, copyright for proprietary assets included in the example app, such as Samsung app icons, belongs to Samsung Electronics Co., Ltd., and we are not responsible for any consequences arising from their commercial use or redistribution.
