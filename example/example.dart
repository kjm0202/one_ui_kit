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
