import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit/src/foundation/device_font_loader.dart';

void main() {
  const families = {
    'Text': 'text.ttf',
    'Hangul': 'ko.ttf',
    'Digits': 'numbers.ttf',
  };

  test(
    'a device without the primary face keeps the normal font stack',
    () async {
      final reads = <String>[];
      final loader = DeviceFontLoader(
        families: families,
        read: (name) async {
          reads.add(name);
          return null;
        },
        register: (_, {fontFamily}) async => fail('Unexpected registration'),
      );
      expect(await loader.load(), isFalse);
      expect(reads, ['text.ttf']);
      expect(OneUiTypography.body.fontFamilyFallback, contains('sec'));
    },
  );

  test('Hangul tuning leaves Latin labels and custom families alone', () {
    expect(
      OneUiTypography.usesNarrowHangul(
        OneUiTypography.body,
        text: 'Display 06',
      ),
      isFalse,
    );
    final custom = OneUiTypography.body.copyWith(fontFamily: 'Custom');
    expect(OneUiTypography.usesNarrowHangul(custom, text: '디스플레이'), isFalse);
    expect(OneUiTypography.forHangul(custom), same(custom));
  });

  test('overlapping requests load each installed face only once', () async {
    final reads = <String>[];
    final registrations = <String>[];
    final loader = DeviceFontLoader(
      families: families,
      read: (name) async {
        reads.add(name);
        return Uint8List.fromList(name.codeUnits);
      },
      register: (bytes, {fontFamily}) async {
        registrations.add(fontFamily!);
        expect(String.fromCharCodes(bytes), families[fontFamily]);
      },
    );
    final pending = loader.load();
    expect(loader.load(), same(pending));
    expect(await pending, isTrue);
    expect(await loader.load(), isTrue);
    expect(reads, unorderedEquals(families.values));
    expect(registrations, unorderedEquals(families.keys));
  });

  test('an unavailable companion font leaves the other faces usable', () async {
    final loaded = <String>[];
    final loader = DeviceFontLoader(
      families: families,
      read: (name) async => Uint8List(4),
      register: (_, {fontFamily}) async {
        if (fontFamily == 'Hangul') throw const FormatException();
        loaded.add(fontFamily!);
      },
    );
    expect(await loader.load(), isTrue);
    expect(loaded, ['Text', 'Digits']);
    final theme = OneUiThemeData.light(fontFamily: 'Example Family');
    expect(theme.textTheme.heading.fontFamily, 'Example Family');
    expect(
      OneUiTypography.forHangul(theme.textTheme.body),
      theme.textTheme.body,
    );
  });

  test('a rejected text face stops loading without breaking startup', () async {
    final loader = DeviceFontLoader(
      families: families,
      read: (name) async => Uint8List(4),
      register: (_, {fontFamily}) async {
        expect(fontFamily, 'Text');
        throw const FormatException();
      },
    );
    expect(await loader.load(), isFalse);
  });
}
