# One UI Gallery

Run the gallery from this directory with the stable Flutter SDK.

```sh
flutter pub get
flutter run -d chrome
```

Android and iOS runners are included. Configure signing in the Runner Xcode project for a physical iOS device.

## Explore the gallery

| Destination | What to try |
| --- | --- |
| **Components** | Select a preview card or search in English, Korean or Dart. Each example has a live preview and a copy button. Changing a control updates the code. |
| **Apps** | Choose one of nine Galaxy apps. Launch the Korean demo or open a component it uses. The apps use local sample data. |
| **Styles** | Compare light and dark swatches, inspect type and dimensions, preview shadows and motion, or find an icon. Tap a color to copy its hex value or an icon to copy its Dart name. |

Each catalog page opens with its own large title. Scroll up to pin the title in the toolbar or scroll back to the top to expand it. Focusing search collapses the header to show more results. Short landscape windows use the compact toolbar. The Galaxy demos keep their app-specific headers.

Open **Styles → Preview settings** to change language, theme, accent and background blur. These choices last for the current session. The catalog keeps the search query and scroll position when you switch tabs. A navigation rail replaces the bottom bar on wide screens.

Try searching for `showOneUiSelectionDialog`, `다이얼로그` or `Dialog`. All three open the same example. The API name selects **Select** automatically. To see it inside the running app, open **Apps → Gallery → Open example → 메뉴 → 설정**.

## Using the code

Each copied snippet is a Dart expression. Import `package:flutter/widgets.dart` and `package:one_ui_kit/one_ui_kit.dart`. Place a widget expression in a build method or call an overlay expression from an event handler with a valid `BuildContext`. Replace empty callbacks with state updates and point the album cover and app icon paths to assets registered in your own `pubspec.yaml`.

[The registry](lib/catalog/registry.dart) defines category membership, search aliases, initial variants and the links between components and demo apps. Existing links such as `/navigation`, `/overlays`, `/icons`, `/galaxy-apps` and `/galaxy-clones` open their corresponding catalog pages. `/galaxy-controls` opens the combined form and filters example directly. The full app routes remain available under `/galaxy-clones/<slug>`.

## Leaving a demo

On iPhone and iPhone Duo, tap **Back to Gallery** (갤러리로 돌아가기) above the demo. A photo keeps its back button even when its toolbar is hidden. Use **Back** or **Cancel** inside nested views to go up one level. Opening a demo from a component returns to that component. A direct launch returns to the Apps tab.

On Android, use the system back gesture or button. With a keyboard, press **Escape** to dismiss the topmost menu, dialog or page.

## Artwork and usage restrictions

Samsung Electronics Co., Ltd. and its licensors retain copyright in Samsung app icons and other Samsung artwork shown in this example. **Commercial use of this artwork is prohibited without separate permission from the rights holder.** The example grants no right to redistribute these images or use them as branding. Replace them with assets you own or are authorized to use before distributing an app. Other third-party images remain the property of their respective owners.

Samsung, Samsung Galaxy and One UI are trademarks or registered trademarks of Samsung Electronics Co., Ltd. This project is independent of Samsung. Gallery images are excluded from the pub.dev package, including its standalone `example.dart` sample.

## App icons

The gallery loads [12 transparent PNGs](assets/app_icons/) from its own asset bundle. Android rendered each image at 288 × 288 pixels from a resource on a Galaxy S25 running One UI 9. The images work offline on every platform. The package widgets accept any `ImageProvider` and do not require access to installed apps.

The first nine images use each app’s launcher resource. Clock shows the hands in the default image. Camera and Quick Share appear in the menu and share sheet. The Music shortcut uses the music action from Modes and Routines. Samsung Music was absent from the reference phone.

| File | Android package | Resource |
| --- | --- | --- |
| `settings.png` | `com.android.settings` | `drawable/sec_ic_launcher_settings` |
| `phone.png` | `com.samsung.android.dialer` | `mipmap/ic_launcher_phone` |
| `messages.png` | `com.samsung.android.messaging` | `mipmap/ic_launcher` |
| `health.png` | `com.sec.android.app.shealth` | `drawable/s_health_icon` |
| `notes.png` | `com.samsung.android.app.notes` | `mipmap/ic_launcher` |
| `gallery.png` | `com.sec.android.gallery3d` | `drawable/mainmenu_icon_gallery` |
| `my-files.png` | `com.sec.android.app.myfiles` | `mipmap/ic_launcher_my_files` |
| `contacts.png` | `com.samsung.android.app.contacts` | `mipmap/ic_launcher_contacts` |
| `clock.png` | `com.sec.android.app.clockpackage` | `mipmap/ic_launcher_clock` |
| `camera.png` | `com.sec.android.app.camera` | `drawable/ic_launcher` |
| `quick-share.png` | `com.samsung.android.app.sharelive` | `mipmap/ic_launcher` |
| `music.png` | `com.samsung.android.app.routines` | `drawable/ic_music_with_bg` |

## Verify changes

```sh
flutter analyze
flutter test
flutter test tool/viewport_matrix_test.dart
dart run tool/check_catalog_code.dart
```

The last command exercises the live examples in both languages and checks their displayed expressions with the Dart analyzer. It cleans up its temporary files automatically.

Run the device test on an already installed simulator or emulator. With the
device set to light mode, replace `DEVICE_ID` with its ID. Repeat with the
system in dark mode and `EXPECTED_BRIGHTNESS=dark`. Run one target at a time
because Flutter shares the generated test entry point across targets.

```sh
flutter test integration_test/gallery_device_test.dart -d DEVICE_ID --dart-define=EXPECTED_BRIGHTNESS=light
```

The test opens and exits all nine apps, changes Gallery's column count, hides
the photo controls, then returns through both nested screens. It reads the
platform's brightness, display scale and safe areas directly.

To check a live fold on an existing dual-display target, start with the device
open and add `--dart-define=FOLD_DURING_GALLERY=true`. Close the device at
`GALLERY_WAIT dialog` and reopen it at `GALLERY_WAIT photo`. Each step waits
up to 90 seconds for a change in display area. The test checks that the
selected column count survives and that the photo can still be dismissed
while its controls are hidden. The ordinary test needs no manual input.
