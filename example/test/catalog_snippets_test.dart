import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/catalog/controls.dart';
import 'package:one_ui_kit_example/catalog/registry.dart';
import 'package:one_ui_kit_example/catalog/sample_panel.dart';
import 'package:one_ui_kit_example/gallery_l10n.dart';

import 'catalog_test_support.dart';

/// Run tool/check_catalog_code.dart to also analyze every captured expression.
void main() {
  const output = String.fromEnvironment('CATALOG_SNIPPETS');
  final examples = <String, String>{};

  if (output.isNotEmpty) {
    tearDownAll(() {
      final source = StringBuffer()
        ..writeln("import 'package:flutter/widgets.dart';")
        ..writeln("import 'package:one_ui_kit/one_ui_kit.dart';");
      for (final (i, entry) in examples.entries.indexed) {
        source
          ..writeln('\n// ${entry.value}')
          ..writeln('Object example$i(BuildContext context) => ${entry.key};');
      }
      File(output).writeAsStringSync(source.toString());
    });
  }

  test('Dart source escapes interpolation, quotes and line breaks', () {
    const text = '앨범 "Night"\\메모\n\$value \u2028 나들이';
    expect(literal(text), r'"앨범 \"Night\"\\메모\n\$value \u2028 나들이"');
    examples['Text(${literal(text)})'] = 'escaped input';
  });

  for (final sample in Sample.values) {
    testWidgets('Live example and code for ${sample.name}', (tester) async {
      const narrow = bool.fromEnvironment('CATALOG_NARROW');
      if (narrow) {
        tester.platformDispatcher.textScaleFactorTestValue = 2.5;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      }
      await launch(
        tester,
        route: sample.route,
        size: narrow ? const Size(320, 568) : const Size(360, 780),
        language: const bool.fromEnvironment('CATALOG_KO')
            ? GalleryLanguage.ko
            : GalleryLanguage.en,
      );
      expect(keyed('live-preview'), findsOneWidget);
      expect(keyed('copy-code'), findsOneWidget);
      String collect(String description) {
        final source = code(tester);
        final api = tester.widget<Text>(keyed('preview-api')).data!;
        expect(source, contains(api), reason: '${sample.name} / $description');
        expect(source, isNot(contains('Instance of ')));
        examples[source] = '${sample.name} / $description';
        return source;
      }

      collect('initial');
      // Loading and indeterminate progress intentionally keep scheduling frames.
      for (final toggle
          in tester
              .widgetList<ToggleControl>(find.byType(ToggleControl))
              .toList()) {
        final tile = find.byWidgetPredicate(
          (w) => w is ToggleControl && w.title == toggle.title,
        );
        final target = find.descendant(
          of: tile,
          matching: find.byType(OneUiSwitch),
        );
        await Scrollable.ensureVisible(tester.element(target), alignment: .35);
        await tester.pumpAndSettle();
        final previous = code(tester);
        await tester.tap(target);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(collect(toggle.title), isNot(previous), reason: toggle.title);
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      final choices = find.byWidgetPredicate((w) => w is ChoiceControl);
      // Earlier options can remove later controls (e.g. a dialog's action layout).
      for (final group
          in tester.widgetList<ChoiceControl>(choices).toList().reversed) {
        final control = find.byWidgetPredicate(
          (w) => w is ChoiceControl && w.label == group.label,
        );
        for (final label in group.labels) {
          final current = tester.widget<ChoiceControl>(control);
          if (current.labels.indexOf(label) ==
              current.values.indexOf(current.value)) {
            continue;
          }
          final target = find.descendant(
            of: control,
            matching: find.text(label),
          );
          final previous = code(tester);
          await tap(tester, target);
          expect(
            collect('${group.label} $label'),
            isNot(previous),
            reason: '$label left the code unchanged',
          );
        }
      }
    });
  }
}
