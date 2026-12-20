import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _host(
  Widget child, {
  TextDirection direction = TextDirection.ltr,
  bool reduced = false,
}) => OneUiApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: Directionality(
        textDirection: direction,
        child: Center(child: child),
      ),
    ),
  ),
);

Future<void> _checkBottomClear(
  WidgetTester tester,
  Finder clear,
  Color tint,
  int backgroundAlpha,
) async {
  final glyph = find.descendant(
    of: clear,
    matching: find.byWidgetPredicate(
      (w) => w is CustomPaint && w.size == const Size.square(24),
    ),
  );
  expect(tester.getSize(glyph), const Size.square(24));
  final painter = tester.widget<CustomPaint>(glyph).painter!;
  await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    painter.paint(Canvas(recorder)..scale(3), const Size.square(24));
    final picture = recorder.endRecording();
    final image = await picture.toImage(72, 72);
    try {
      final pixels = (await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      ))!;
      int rgba(int x, int y) => pixels.getUint32(4 * (72 * y + x));
      // sesl_ic_search_bottom_clear uses a 24dp plate and an inset 10dp X.
      final ink = ((tint.toARGB32() & 0xffffff) << 8) | 0xff;
      expect(rgba(36, 36), ink);
      expect(rgba(24, 24), ink);
      expect(rgba(36, 12) & 0xff, backgroundAlpha);
      expect(rgba(18, 18) & 0xff, backgroundAlpha);
      expect(rgba(0, 0), 0);
    } finally {
      image.dispose();
      picture.dispose();
    }
  });
}

void main() {
  for (final (direction, mode, tint, alpha) in const [
    (TextDirection.ltr, OneUiThemeMode.light, Color(0xFF252528), 13),
    (TextDirection.rtl, OneUiThemeMode.dark, Color(0xFFE9E9EC), 26),
  ]) {
    testWidgets('My Files swaps one bottom action in ${direction.name}', (
      tester,
    ) async {
      var clears = 0;
      var voices = 0;
      final changes = <String>[];
      await tester.pumpWidget(
        OneUiApp(
          themeMode: mode,
          home: Directionality(
            textDirection: direction,
            child: Center(
              child: SizedBox(
                width: 340,
                child: OneUiSearchBar(
                  compact: true,
                  actionStyle: OneUiSearchActionStyle.myFiles,
                  trailing: const SizedBox.square(
                    dimension: 36,
                    child: Center(child: OneUiIcon(OneUiIcons.toolbarMore)),
                  ),
                  onClear: () => clears++,
                  onVoicePressed: () => voices++,
                  onChanged: changes.add,
                ),
              ),
            ),
          ),
        ),
      );
      final mic = find.bySemanticsLabel('Voice search');
      final clear = find.bySemanticsLabel('Clear search');
      final field = tester.getRect(find.byType(OneUiSearchBar));
      final slot = tester.getRect(mic);
      expect(slot.size, const Size.square(36));
      expect(
        slot.center - field.topLeft,
        Offset(direction == TextDirection.ltr ? 272 : 68, 26),
      );
      expect(clear, findsNothing);
      await tester.tap(mic);
      expect(voices, 1);
      await tester.enterText(find.byType(EditableText), ' ');
      await tester.pumpAndSettle();
      expect(mic, findsNothing);
      expect(tester.getRect(clear), slot);
      await _checkBottomClear(tester, clear, tint, alpha);
      await tester.tap(clear);
      await tester.pumpAndSettle();
      expect(changes, [' ', '']);
      expect(clears, 1);
      expect(tester.getRect(mic), slot);
      expect(tester.testTextInput.isVisible, isTrue);
    });
  }

  // End gaps are relative to the visible 52dp plate. Messages combines a
  // 5dp outer inset with the cancel button's 5dp margin. Contacts adds a
  // 10dp button margin to the 2dp SESL end padding.
  for (final (style, height, gap, darkInk) in const [
    (OneUiSearchActionStyle.bottom, 52.0, 10.0, Color(0xffe9e9ec)),
    (OneUiSearchActionStyle.contacts, 52.0, 12.0, Color(0xffeaeaeb)),
    (OneUiSearchActionStyle.notes, 52.0, 2.0, Color(0xfffafaff)),
    (OneUiSearchActionStyle.messages, 36.0, 10.0, Color(0xfffcfcff)),
  ]) {
    testWidgets('bottom clear geometry and ink for ${style.name}', (
      tester,
    ) async {
      await tester.pumpWidget(
        OneUiApp(
          themeMode: OneUiThemeMode.dark,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Center(
              child: SizedBox(
                width: 340,
                child: OneUiSearchBar(actionStyle: style, showVoiceIcon: false),
              ),
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(EditableText), 'A');
      await tester.pumpAndSettle();
      final clear = find.bySemanticsLabel('Clear search');
      final plate = tester.getRect(find.byType(OneUiSearchBar));
      final slot = tester.getRect(clear);
      expect(slot.size, Size(36, height));
      expect(slot.left - plate.left, gap);
      expect(slot.center.dy, plate.center.dy);
      await _checkBottomClear(tester, clear, darkInk, 26);
      await tester.tap(clear);
      await tester.pumpAndSettle();
      expect(clear, findsNothing);
      expect(find.bySemanticsLabel('Voice search'), findsNothing);
    });
  }

  testWidgets('bottom search preserves an explicit icon tint', (tester) async {
    const ink = Color(0xFF336633);
    final query = TextEditingController(text: 'PDF');
    addTearDown(query.dispose);
    await tester.pumpWidget(
      _host(
        OneUiIconTheme(
          data: const OneUiIconThemeData(color: ink),
          child: OneUiSearchBar(
            compact: true,
            actionStyle: OneUiSearchActionStyle.myFiles,
            controller: query,
          ),
        ),
      ),
    );
    await _checkBottomClear(
      tester,
      find.bySemanticsLabel('Clear search'),
      ink,
      13,
    );
    query.clear();
    await tester.pump();
    expect(tester.widget<OneUiIcon>(find.byType(OneUiIcon)).color, ink);
  });

  testWidgets('only the compact home trigger uses the My Files microphone', (
    tester,
  ) async {
    for (final (field, voice) in const [
      (OneUiCollapsedSearch(compact: true), OneUiIcons.searchHomeVoice),
      (OneUiCollapsedSearch(), OneUiIcons.mic),
      (OneUiSearchBar(compact: true), OneUiIcons.searchVoice),
      (OneUiSearchBar(), OneUiIcons.mic),
    ]) {
      await tester.pumpWidget(_host(field, direction: TextDirection.rtl));
      expect(
        find.byWidgetPredicate((w) => w is OneUiIcon && w.icon == voice),
        findsOneWidget,
      );
    }
  });

  testWidgets(
    'compact search announces the trigger once and names its actions',
    (tester) async {
      await tester.pumpWidget(
        _host(
          OneUiCollapsedSearch(
            compact: true,
            hintText: '검색',
            clearLabel: '검색어 지우기',
            voiceLabel: '음성 검색',
            onVoicePressed: () {},
          ),
        ),
      );
      expect(find.bySemanticsLabel('검색'), findsOneWidget);
      expect(find.bySemanticsLabel('음성 검색'), findsOneWidget);
      await tester.tap(find.text('검색'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), '파일');
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('검색어 지우기'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('음성 검색'), findsOneWidget);
      expect(find.bySemanticsLabel('검색어 지우기'), findsNothing);
      expect(tester.testTextInput.isVisible, isTrue);
    },
  );

  testWidgets('compact search leaves room for all actions in a narrow field', (
    tester,
  ) async {
    var count = 0;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 140,
          child: OneUiSearchBar(
            compact: true,
            showLeadingIcon: true,
            style: OneUiSearchBarStyle.galaxyAi,
            trailing: const SizedBox.square(dimension: 36),
            onVoicePressed: () => count++,
          ),
        ),
        direction: TextDirection.rtl,
      ),
    );
    await tester.enterText(find.byType(EditableText), 'Photos');
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(OneUiSearchBar)), const Size(140, 52));
    await tester.tap(find.bySemanticsLabel('Voice search'));
    expect(count, 1);
    await tester.tap(find.bySemanticsLabel('Clear search'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final direction in TextDirection.values) {
    testWidgets(
      'underlined field keeps the caret and clears with the keyboard open in ${direction.name}',
      (tester) async {
        final controller = TextEditingController();
        final focus = FocusNode();
        addTearDown(controller.dispose);
        addTearDown(focus.dispose);
        final changes = <String>[];
        await tester.pumpWidget(
          _host(
            SizedBox(
              width: 304,
              child: OneUiTextField(
                style: OneUiTextFieldStyle.underlined,
                controller: controller,
                focusNode: focus,
                hintText: 'Alarm name',
                showClearButton: true,
                clearLabel: 'Clear alarm name',
                onChanged: changes.add,
              ),
            ),
            direction: direction,
          ),
        );
        final field = find.byType(OneUiTextField);
        final editor = find.byType(EditableText);
        final stroke = find.descendant(
          of: field,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).border is Border,
          ),
        );
        BorderSide underline() =>
            ((tester.widget<DecoratedBox>(stroke).decoration as BoxDecoration)
                        .border!
                    as Border)
                .bottom;

        expect(tester.getSize(field), const Size(304, 47));
        expect(underline(), const BorderSide(color: Color(0xFF8C8C8C)));
        final unfocused = tester.getTopLeft(editor);
        await tester.tap(editor);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        expect(underline().width, inExclusiveRange(1, 2));
        expect(tester.getTopLeft(editor), unfocused);
        await tester.pumpAndSettle();
        expect(
          underline(),
          const BorderSide(width: 2, color: Color(0xFF6F6F71)),
        );
        expect(focus.hasFocus, isTrue);
        expect(tester.testTextInput.isVisible, isTrue);

        await tester.enterText(editor, 'Weekday');
        await tester.pumpAndSettle();
        final clear = find.byWidgetPredicate(
          (widget) =>
              widget is OneUiTappable &&
              widget.semanticsLabel == 'Clear alarm name',
        );
        final clearDelta =
            tester.getCenter(clear).dx - tester.getCenter(editor).dx;
        expect(clearDelta > 0, direction == TextDirection.ltr);
        expect(tester.getSize(field), const Size(304, 47));
        await tester.tap(clear);
        await tester.pumpAndSettle();
        expect(changes, ['Weekday', '']);
        expect(controller.text, isEmpty);
        expect(tester.testTextInput.isVisible, isTrue);
        expect(focus.hasFocus, isTrue);
        expect(find.text('Alarm name'), findsOneWidget);
      },
    );
  }

  testWidgets('search morph reverses continuously and honors reduced motion', (
    tester,
  ) async {
    final query = TextEditingController(text: 'Photo');
    final focus = FocusNode();
    addTearDown(query.dispose);
    addTearDown(focus.dispose);
    Widget bar(bool expanded, {bool reduced = false}) => _host(
      SizedBox(
        width: 360,
        child: OneUiCollapsedSearch(
          compact: true,
          expanded: expanded,
          controller: query,
          focusNode: focus,
        ),
      ),
      reduced: reduced,
    );
    final track = find.byKey(const ValueKey('one-ui-collapsed-search-track'));
    await tester.pumpWidget(bar(false));
    expect(tester.getSize(track), const Size(245, 53));
    await tester.pumpWidget(bar(true));
    expect(tester.getSize(track), const Size(245, 53));
    await tester.pump(const Duration(milliseconds: 64));
    final moving = tester.getSize(track);
    expect(moving.width, closeTo(323.8, 1));
    expect(moving.height, closeTo(53 - (moving.width - 245) / 115, .001));
    expect(focus.hasFocus, isTrue);

    await tester.pumpWidget(bar(false));
    expect(tester.getSize(track), moving);
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.getSize(track).width, lessThan(moving.width));
    await tester.pumpWidget(bar(true, reduced: true));
    expect(tester.getSize(track), const Size(360, 52));
    expect(query.text, 'Photo');
    await tester.pump();
    expect(focus.hasFocus, isTrue);
  });

  testWidgets('a narrow expanded search keeps clear, voice and IME submit', (
    tester,
  ) async {
    final values = <String>[];
    var voice = 0;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 112,
          child: OneUiCollapsedSearch(
            compact: true,
            expanded: true,
            trailing: const SizedBox(width: 40, height: 28),
            onVoicePressed: () => voice++,
            onSubmitted: values.add,
          ),
        ),
        direction: TextDirection.rtl,
      ),
    );
    final editor = find.byType(EditableText);
    await tester.enterText(editor, 'Photos');
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(values, ['Photos']);
    Finder action(String label) => find.byWidgetPredicate(
      (widget) => widget is OneUiTappable && widget.semanticsLabel == label,
    );
    await tester.tap(action('Voice search'));
    expect(voice, 1);
    await tester.tap(action('Clear search'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(editor).controller.text, isEmpty);
    expect(tester.testTextInput.isVisible, isTrue);
    expect(tester.takeException(), isNull);
  });
}
