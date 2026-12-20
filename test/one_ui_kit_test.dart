import 'package:flutter_test/flutter_test.dart';

import 'package:one_ui_kit/one_ui_kit.dart';

void main() {
  test('single public library exposes all ten domains', () {
    expect(OneUiThemeData.light().colorScheme.primary, OneUiColors.primary);
    expect(OneUiIcons.home, isA<OneUiIconData>());
    // Each reference must resolve using only the unified package import.
    final domains = <String, List<Type>>{
      'foundation': [OneUiTheme, OneUiThemeData, OneUiTappable],
      'icons': [OneUiIcon, OneUiBadge, OneUiIconTheme],
      'app': [OneUiApp, OneUiScaffold, OneUiPageRoute<void>],
      'layout': [OneUiContainer, OneUiEnlargedHeader, OneUiPanel],
      'cards': [OneUiCard, OneUiCardGroup, OneUiListTile],
      'navigation': [
        OneUiSliverAppBar,
        OneUiNavigationBar,
        OneUiNavigationRail,
      ],
      'buttons': [OneUiButton, OneUiChip, OneUiFloatingActionButton],
      'inputs': [OneUiSwitch, OneUiSlider, OneUiTextField, OneUiSearchBar],
      'pickers': [OneUiColorPicker, OneUiTimePicker, OneUiTimeOfDay],
      'overlays': [
        OneUiDialog,
        OneUiBottomSheet,
        OneUiToast,
        OneUiCircularProgressIndicator,
      ],
    };
    expect(domains, hasLength(10));
    final types = domains.values.expand((types) => types).toList();
    expect(types.toSet(), hasLength(types.length));
    expect(showOneUiDialog, isA<Function>());
    expect(showOneUiSelectionDialog, isA<Function>());
    expect(showOneUiBottomSheet, isA<Function>());
    expect(showOneUiDropdownMenu, isA<Function>());
    expect(showOneUiPopoutMenu, isA<Function>());
    expect(showOneUiColorPicker, isA<Function>());
    expect(showOneUiTimePicker, isA<Function>());
    expect(showOneUiToast, isA<Function>());
  });
}
