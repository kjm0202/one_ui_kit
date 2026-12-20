import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../../catalog/registry.dart';
import 'galaxy_clock.dart';
import 'galaxy_communication.dart';
import 'galaxy_demo_navigation.dart';
import 'galaxy_media.dart';
import 'galaxy_settings_health.dart';

export '../../catalog/registry.dart' show galaxyDemoIndexRoute;

Map<String, WidgetBuilder> buildGalaxyDemoRoutes({
  ValueChanged<OneUiThemeMode>? onMode,
}) {
  final phone = GalaxyPhoneSession();
  return {
    for (final app in GalaxyApp.values)
      app.launchRoute: (_) => GalaxyDemoNavigation(
        isLaunch: true,
        child: switch (app) {
          GalaxyApp.settings => GalaxySettingsDemo(onMode: onMode),
          GalaxyApp.phone => GalaxyPhoneDemo(session: phone),
          GalaxyApp.messages => const GalaxyMessagesDemo(),
          GalaxyApp.health => const GalaxyHealthDemo(),
          GalaxyApp.notes => const GalaxyNotesDemo(),
          GalaxyApp.gallery => const GalaxyPhotoDemo(),
          GalaxyApp.files => const GalaxyFilesDemo(),
          GalaxyApp.contacts => const GalaxyContactsDemo(),
          GalaxyApp.clock => const GalaxyClockDemo(),
        },
      ),
  };
}
