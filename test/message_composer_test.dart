import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _host(Widget child) => OneUiApp(
  home: Center(child: SizedBox(width: 360, child: child)),
);

void main() {
  testWidgets(
    'Messages SIM switcher inflates with end and bottom margins only',
    (t) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      for (final direction in TextDirection.values) {
        for (final label in ['SIM', '01234567890123456789']) {
          await t.pumpWidget(
            _host(
              Directionality(
                textDirection: direction,
                child: OneUiMessageComposer(
                  controller: controller,
                  onSend: () {},
                  simLabel: label,
                ),
              ),
            ),
          );
          final bar = t.getRect(find.byType(OneUiMessageComposer));
          final button = find.ancestor(
            of: find.text(label),
            matching: find.byType(OneUiTappable),
          );
          final rect = t.getRect(button);
          expect(rect.top, bar.top);
          expect(rect.height, 32);
          expect(
            rect.width,
            label == 'SIM' ? equals(120.0) : greaterThan(120.0),
          );
          final rtl = direction == TextDirection.rtl;
          expect(rtl ? rect.left - bar.left : bar.right - rect.right, 12);
          final sim = t.getRect(find.byType(OneUiMessageSimIcon));
          final text = t.getRect(find.text(label));
          expect(rtl ? sim.left - text.right : text.left - sim.right, 5);
          expect(
            rtl ? rect.right - sim.right : sim.left - rect.left,
            greaterThanOrEqualTo(16),
          );
          final surface = t.widget<DecoratedBox>(
            find
                .descendant(of: button, matching: find.byType(DecoratedBox))
                .first,
          );
          expect(
            (surface.decoration as ShapeDecoration).color,
            const Color(0xFFFCFCFC),
          );
        }
      }
    },
  );

  testWidgets(
    'SendButtonLayout and InputVoiceButtonLayout dim the drawable to 77',
    (t) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      for (final enabled in [false, true]) {
        for (final voice in [false, true]) {
          controller.text = voice ? '' : 'Test';
          await t.pumpWidget(
            _host(
              OneUiMessageComposer(
                controller: controller,
                onSend: enabled ? () {} : null,
                onVoice: enabled ? () {} : null,
              ),
            ),
          );
          await t.pumpAndSettle();
          final target = find.bySemanticsLabel(
            voice ? 'Record voice message' : 'Send',
          );
          final glyph = t.widget<OneUiIcon>(
            find.descendant(of: target, matching: find.byType(OneUiIcon)),
          );
          expect(glyph.color!.toARGB32() >> 24, enabled ? 255 : 77);
          expect(t.getSize(target), const Size.square(38));
        }
      }
    },
  );

  testWidgets(
    'tapping the same caret after Android Back reopens the keyboard',
    (tester) async {
      final focus = FocusNode();
      final input = TextEditingController();
      addTearDown(focus.dispose);
      addTearDown(input.dispose);
      await tester.pumpWidget(
        _host(
          OneUiMessageComposer(
            controller: input,
            focusNode: focus,
            onSend: () {},
          ),
        ),
      );
      final field = find.byType(EditableText);
      await tester.tap(field);
      await tester.pumpAndSettle();
      for (final text in ['', '기존 내용']) {
        await tester.enterText(field, text);
        await tester.pumpAndSettle();
        tester.testTextInput.hide();
        expect(focus.hasFocus, isTrue);
        expect(tester.testTextInput.isVisible, isFalse);
        await tester.tapAt(tester.getCenter(field));
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isTrue);
        expect(input.text, text);
      }
    },
  );

  testWidgets('reduced motion leaves no intermediate tools on a narrow phone', (
    tester,
  ) async {
    final input = TextEditingController();
    addTearDown(input.dispose);
    await tester.pumpWidget(
      _host(
        MediaQuery(
          data: const MediaQueryData(
            disableAnimations: true,
            textScaler: TextScaler.linear(1.5),
          ),
          child: Align(
            child: SizedBox(
              width: 280,
              child: OneUiMessageComposer(
                controller: input,
                onSend: () {},
                hintText: '문자 메시지',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(EditableText));
    await tester.pump();
    expect(find.bySemanticsLabel('Show attachments'), findsOneWidget);
    expect(find.bySemanticsLabel('Camera'), findsNothing);
    expect(find.text('문자 메시지'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      '240dp composer keeps tools and editor usable at scale $scale',
      (tester) async {
        final controller = TextEditingController();
        final focus = FocusNode();
        addTearDown(controller.dispose);
        addTearDown(focus.dispose);
        final taps = <String>[];
        Widget host(double width) => _host(
          MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: Center(
              child: SizedBox(
                width: width,
                child: OneUiMessageComposer(
                  controller: controller,
                  focusNode: focus,
                  onGallery: () => taps.add('Gallery'),
                  onCamera: () => taps.add('Camera'),
                  onAttach: () => taps.add('Add attachment'),
                  onSend: () => taps.add(controller.text),
                  hintText: '문자 메시지',
                  counterText: '155/160',
                ),
              ),
            ),
          ),
        );
        await tester.pumpWidget(host(240));
        final field = find.byType(EditableText);
        final state = tester.state<EditableTextState>(field);
        void checkEditor() {
          expect(tester.takeException(), isNull);
          expect(tester.getSize(field).width, greaterThanOrEqualTo(80));
          expect(tester.state<EditableTextState>(field), same(state));
        }

        checkEditor();
        await tester.tap(field);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        checkEditor();
        await tester.pumpAndSettle();
        checkEditor();
        await tester.enterText(field, '안녕');
        await tester.pump();
        await tester.tap(find.bySemanticsLabel('Show attachments'));
        await tester.pumpAndSettle();
        checkEditor();
        const actions = ['Gallery', 'Camera', 'Add attachment'];
        for (final action in actions) {
          await tester.tap(find.bySemanticsLabel(action));
        }
        expect(taps, actions);
        for (final width in [360.0, 240.0]) {
          await tester.pumpWidget(host(width));
          await tester.pumpAndSettle();
          checkEditor();
          expect(focus.hasFocus, isTrue);
          expect(controller.text, '안녕');
        }
        await tester.tap(find.bySemanticsLabel('Send'));
        expect(taps.last, '안녕');
      },
    );
  }

  testWidgets('attachment rail follows the measured 300ms opening and return', (
    tester,
  ) async {
    final input = TextEditingController();
    addTearDown(input.dispose);
    await tester.pumpWidget(
      _host(OneUiMessageComposer(controller: input, onSend: () {})),
    );
    final field = find.byType(EditableText);
    double left() =>
        tester.getTopLeft(field).dx -
        tester.getTopLeft(find.byType(OneUiMessageComposer)).dx -
        19;
    expect(left(), 151);
    await tester.tap(field);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    expect(left(), closeTo(135.48, .1));
    await tester.pump(const Duration(milliseconds: 75));
    expect(left(), closeTo(98, .1));
    await tester.pump(const Duration(milliseconds: 150));
    expect(left(), 45);
    await tester.tap(find.bySemanticsLabel('Show attachments'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(left(), closeTo(98, .1));
    await tester.pump(const Duration(milliseconds: 150));
    expect(left(), 151);
    await tester.tap(field);
    await tester.pumpAndSettle();
    expect(left(), 45);
  });

  testWidgets('S25 composer preserves the action centers and counter inset', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    Widget composer({String? counter}) => _host(
      OneUiMessageComposer(
        controller: controller,
        onSend: () {},
        simLabel: 'SIM 1',
        counterText: counter,
      ),
    );
    await tester.pumpWidget(composer());
    final bar = find.byType(OneUiMessageComposer);
    Offset position(String action) =>
        tester.getCenter(find.bySemanticsLabel(action)) -
        tester.getTopLeft(bar);
    expect(tester.getSize(bar), const Size(360, 102));
    expect(position('Gallery'), const Offset(36, 73));
    expect(position('Camera'), const Offset(78, 73));
    expect(position('Add attachment'), const Offset(120, 73));
    expect(position('Stickers'), const Offset(287, 73));
    expect(position('Record voice message'), const Offset(331, 73));
    controller.text = 'Hello';
    await tester.pumpWidget(composer(counter: '155/160'));
    await tester.pumpAndSettle();
    expect(tester.getSize(bar), const Size(360, 112));
    expect(position('Show attachments'), const Offset(26, 83));
    expect(position('Send'), const Offset(331, 83));
    expect(
      tester.getTopLeft(find.byType(EditableText)).dx -
          tester.getTopLeft(bar).dx,
      64,
    );
    final input = tester.widget<EditableText>(find.byType(EditableText)).style;
    expect(input.fontSize, 15);
    expect(input.fontWeight, FontWeight.w400);
    final counter = tester.widget<Text>(find.text('155/160')).style!;
    expect(counter.fontSize, 11);
    expect(counter.fontWeight, FontWeight.w400);
    expect(counter.letterSpacing, 0);
  });

  testWidgets('typing, expanding and sending preserve focus and the draft', (
    tester,
  ) async {
    final controller = TextEditingController();
    final focus = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);
    var sent = '';
    var gallery = 0;
    await tester.pumpWidget(
      _host(
        OneUiMessageComposer(
          controller: controller,
          focusNode: focus,
          hintText: '문자 메시지',
          onSend: () => sent = controller.text,
          onGallery: () => gallery++,
        ),
      ),
    );
    final field = find.byType(EditableText);
    await tester.tap(field);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    expect(find.bySemanticsLabel('Show attachments'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('문자 메시지'), findsOneWidget);
    expect(
      tester.widget<EditableText>(field).textInputAction,
      TextInputAction.newline,
    );
    await tester.enterText(field, '안녕\nHello');
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byType(OneUiMessageComposer)).height,
      greaterThan(58),
    );
    await tester.tap(find.bySemanticsLabel('Show attachments'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Gallery'));
    await tester.tap(find.bySemanticsLabel('Send'));
    await tester.pumpAndSettle();
    expect(gallery, 1);
    expect(sent, '안녕\nHello');
    expect(controller.text, sent);
    expect(focus.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.enterText(field, '   ');
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Send'));
    expect(sent, '안녕\nHello');
    controller.clear();
    await tester.pumpAndSettle();
    expect(find.text('문자 메시지'), findsOneWidget);
    expect(find.bySemanticsLabel('Record voice message'), findsOneWidget);
    expect(find.bySemanticsLabel('Show attachments'), findsOneWidget);
  });

  testWidgets('autofocus and external focus collapse an empty editor', (
    tester,
  ) async {
    final controller = TextEditingController();
    final focus = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);
    for (final autofocus in [false, true]) {
      await tester.pumpWidget(
        _host(
          OneUiMessageComposer(
            key: ValueKey(autofocus),
            controller: controller,
            onSend: null,
            autofocus: autofocus,
            focusNode: autofocus ? null : focus,
          ),
        ),
      );
      if (!autofocus) focus.requestFocus();
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Show attachments'), findsOneWidget);
      expect(find.bySemanticsLabel('Record voice message'), findsOneWidget);
      expect(tester.testTextInput.isVisible, isTrue);
    }
  });
}
