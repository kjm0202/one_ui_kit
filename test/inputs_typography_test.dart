import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _host(Widget child, {OneUiThemeData? theme}) => OneUiApp(
  theme: theme ?? OneUiThemeData.light(fontFamily: 'Custom'),
  home: Center(child: SizedBox(width: 392, child: child)),
);

void _type(TextStyle? style, double size, FontWeight weight) {
  expect(style?.fontSize, size);
  expect(style?.fontWeight, weight);
  expect(style?.fontFamily, 'Custom');
}

void main() {
  for (final compact in [false, true]) {
    testWidgets('Search keeps hint and query in sync (compact $compact)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          OneUiSearchBar(
            compact: compact,
            hintText: '검색',
            style: OneUiSearchBarStyle.galaxyAi,
          ),
        ),
      );
      final size = compact ? 17.0 : 21.0;
      expect(tester.getSize(find.byType(OneUiSearchBar)).height, 52);
      _type(tester.widget<Text>(find.text('검색')).style, size, FontWeight.w600);
      final field = find.byType(EditableText);
      await tester.enterText(field, 'city');
      await tester.pump();
      _type(tester.widget<EditableText>(field).style, size, FontWeight.w600);
    });
  }

  testWidgets(
    'Expanded search uses the input size while the closed label stays large',
    (tester) async {
      await tester.pumpWidget(
        _host(const OneUiCollapsedSearch(hintText: 'Search')),
      );
      _type(
        tester.widget<Text>(find.text('Search')).style,
        21,
        FontWeight.w600,
      );
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      _type(
        tester.widget<EditableText>(find.byType(EditableText)).style,
        21,
        FontWeight.w600,
      );
    },
  );

  testWidgets(
    'A search override keeps the same shell, font family and text scale',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        _host(
          const OneUiSearchBar(
            hintText: 'Queries',
            textStyle: TextStyle(fontSize: 17, fontWeight: FontWeight.w400),
          ),
        ),
      );
      expect(tester.getSize(find.byType(OneUiSearchBar)), const Size(392, 52));
      _type(
        tester.widget<Text>(find.text('Queries')).style,
        17,
        FontWeight.w400,
      );
      final field = find.byType(EditableText);
      _type(tester.widget<EditableText>(field).style, 17, FontWeight.w400);
      expect(
        tester
            .state<EditableTextState>(field)
            .renderEditable
            .textScaler
            .scale(17),
        25.5,
      );
    },
  );

  testWidgets('Text, form and autocomplete fields share the 17sp input role', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        Column(
          children: [
            const OneUiTextField(
              label: 'Name',
              hintText: 'Example',
              helperText: 'Help',
            ),
            const OneUiTextField(
              style: OneUiTextFieldStyle.underlined,
              hintText: 'Alarm',
            ),
            OneUiTextFormField(hintText: 'Phone'),
            OneUiAutocomplete<String>(
              hintText: 'City',
              optionsBuilder: (_) => const <String>[],
            ),
          ],
        ),
      ),
    );
    expect(find.byType(EditableText), findsNWidgets(4));
    for (final field in tester.widgetList<EditableText>(
      find.byType(EditableText),
    )) {
      _type(field.style, 17, FontWeight.w400);
    }
    for (final hint in ['Example', 'Alarm', 'Phone', 'City']) {
      _type(tester.widget<Text>(find.text(hint)).style, 17, FontWeight.w400);
    }
    _type(tester.widget<Text>(find.text('Name')).style, 15, FontWeight.w600);
    _type(tester.widget<Text>(find.text('Help')).style, 12, FontWeight.w400);
    await tester.pumpWidget(
      _host(
        OneUiDropdownFormField<String>(
          hintText: 'Choose region',
          items: const [OneUiMenuItem(value: 'kr', label: 'Korea')],
          onChanged: (_) {},
        ),
      ),
    );
    _type(
      tester.widget<Text>(find.text('Choose region')).style,
      17,
      FontWeight.w400,
    );
  });

  testWidgets(
    'A themed body size and weight survive the default field styles',
    (tester) async {
      final theme = OneUiThemeData.light(fontFamily: 'Custom');
      await tester.pumpWidget(
        _host(
          const Column(children: [OneUiSearchBar(), OneUiTextField()]),
          theme: theme.copyWith(
            textTheme: theme.textTheme.copyWith(
              body: theme.textTheme.body.copyWith(
                fontSize: 19,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      );
      for (final field in tester.widgetList<EditableText>(
        find.byType(EditableText),
      )) {
        _type(field.style, 19, FontWeight.w500);
      }
    },
  );
}
