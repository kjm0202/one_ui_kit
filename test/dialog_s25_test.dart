import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit/src/inputs/one_ui_radio_indicator.dart';

Future<BuildContext> _openHost(
  WidgetTester tester, {
  Size logicalSize = const Size(360, 780),
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = logicalSize * 3;
  tester.view.padding = const FakeViewPadding(top: 103);
  tester.view.viewPadding = const FakeViewPadding(top: 103);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  const host = ValueKey('dialog host');
  await tester.pumpWidget(const OneUiApp(home: SizedBox.expand(key: host)));
  return tester.element(find.byKey(host));
}

Finder _dialogChild(Finder matching) =>
    find.descendant(of: find.byType(OneUiDialog), matching: matching);

void main() {
  for (final (size, inset, top, titleBottom, messageBottom, actionsBottom) in [
    (const Size(360, 780), 10, 24, 12, 16, 20),
    (const Size(780, 360), 10, 12, 6, 8, 8),
    (const Size(900, 412), 10, 24, 4, 26, 20),
    (const Size(1920, 411), 10, 24, 18, 24, 20),
    (const Size(1920, 412), 10, 24, 4, 26, 20),
    (const Size(361, 399), 16, 12, 6, 16, 8),
    (const Size(361, 400), 10, 24, 12, 16, 20),
    (const Size(362, 399), 10, 24, 12, 16, 20),
    (const Size(399, 441), 10, 12, 6, 16, 8),
    (const Size(399, 442), 10, 24, 12, 16, 20),
    (const Size(400, 441), 10, 24, 12, 16, 20),
  ]) {
    testWidgets('SESL alert padding at $size', (tester) async {
      final context = await _openHost(tester, logicalSize: size);
      final result = showOneUiDialog<void>(
        context: context,
        builder: (_) => const OneUiDialog(
          title: 'Title',
          description: 'Message',
          actions: [OneUiDialogAction(label: 'OK')],
        ),
      );
      await tester.pumpAndSettle();
      final surface = _dialogChild(find.byType(OneUiBlurSurface));
      final frame = tester.getRect(surface);
      final title = tester.getRect(find.text('Title'));
      final message = tester.getRect(find.text('Message'));
      final button = tester.getRect(_dialogChild(find.byType(OneUiTappable)));
      if (size.width <= 400) expect(frame.left, inset);
      expect(title.top - frame.top, closeTo(top, .01));
      expect(message.top - title.bottom, closeTo(titleBottom, .01));
      expect(button.top - message.bottom, closeTo(messageBottom, .01));
      expect(frame.bottom - button.bottom, closeTo(actionsBottom, .01));
      Navigator.of(tester.element(surface)).pop();
      await tester.pumpAndSettle();
      await result;
    });
  }

  for (final width in [450.0, 700.0]) {
    testWidgets('SESL dialog width cap at viewport $width', (tester) async {
      final context = await _openHost(tester, logicalSize: Size(width, 780));
      final result = showOneUiDialog<void>(
        context: context,
        builder: (_) => const OneUiDialog(title: 'Title', description: 'Body'),
      );
      await tester.pumpAndSettle();
      final surface = _dialogChild(find.byType(OneUiBlurSurface));
      expect(tester.getSize(surface).width, width < 600 ? 380 : 420);
      Navigator.of(tester.element(surface)).pop();
      await tester.pumpAndSettle();
      await result;
    });
  }

  for (final style in [OneUiDialogStyle.modern, OneUiDialogStyle.legacy]) {
    testWidgets('S25 ${style.name} message without a title', (tester) async {
      final context = await _openHost(tester);
      final result = showOneUiDialog<void>(
        context: context,
        builder: (_) => OneUiDialog(
          style: style,
          description: 'Message',
          actions: const [OneUiDialogAction(label: 'OK')],
        ),
      );
      await tester.pumpAndSettle();
      final surface = _dialogChild(find.byType(OneUiBlurSurface));
      final message = tester.getRect(find.text('Message'));
      expect(message.top - tester.getRect(surface).top, closeTo(24, .01));
      Navigator.of(tester.element(surface)).pop();
      await tester.pumpAndSettle();
      await result;
    });

    testWidgets('S25 ${style.name} dialog frame and backdrop', (tester) async {
      final context = await _openHost(tester);
      final result = showOneUiDialog<void>(
        context: context,
        builder: (_) => OneUiDialog(style: style, title: '알림'),
      );
      await tester.pumpAndSettle();

      final surface = _dialogChild(find.byType(OneUiBlurSurface));
      final rect = tester.getRect(surface);
      expect(rect.width, 340);
      expect(rect.left, 10);
      expect(rect.bottom, 772);
      final color = tester.widget<OneUiBlurSurface>(surface).color!;
      if (style == OneUiDialogStyle.legacy) {
        expect(color, const Color(0xFFFCFCFF));
      } else {
        expect(color.a, lessThan(1.0));
      }
      expect(
        _dialogChild(find.byType(BackdropFilter)),
        style == OneUiDialogStyle.modern ? findsOneWidget : findsNothing,
      );

      Navigator.of(tester.element(surface)).pop();
      await tester.pumpAndSettle();
      await result;
    });

    testWidgets('S25 ${style.name} actions stay tappable while body scrolls', (
      tester,
    ) async {
      final context = await _openHost(tester);
      Future<String?> showDialog() => showOneUiDialog<String>(
        context: context,
        builder: (context) => OneUiDialog(
          style: style,
          title: 'Window title',
          extraContent: const Column(
            children: [
              Text('First line'),
              SizedBox(height: 1200),
              Text('Last line'),
            ],
          ),
          actions: [
            OneUiDialogAction(
              label: 'Cancel',
              onPressed: () => Navigator.of(context).pop('cancelled'),
            ),
            OneUiDialogAction(
              label: 'Apply',
              onPressed: () => Navigator.of(context).pop('applied'),
            ),
          ],
        ),
      );

      final result = showDialog();
      await tester.pumpAndSettle();
      final cancel = find.text('Cancel').hitTestable();
      final apply = find.text('Apply').hitTestable();
      final lastLine = find.text('Last line');
      expect(cancel, findsOneWidget);
      expect(apply, findsOneWidget);
      expect(find.text('First line').hitTestable(), findsOneWidget);
      expect(lastLine.hitTestable(), findsNothing);
      final actionRects = [tester.getRect(cancel), tester.getRect(apply)];

      await tester.scrollUntilVisible(
        lastLine,
        220,
        scrollable: find.ancestor(
          of: lastLine,
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      expect(lastLine.hitTestable(), findsOneWidget);
      expect(find.text('First line').hitTestable(), findsNothing);
      expect(tester.getRect(cancel), actionRects.first);
      expect(tester.getRect(apply), actionRects.last);
      await tester.tap(apply);
      await tester.pumpAndSettle();
      expect(find.byType(OneUiDialog), findsNothing);
      expect(await result, 'applied');

      final cancelled = showDialog();
      await tester.pumpAndSettle();
      await tester.tap(cancel);
      await tester.pumpAndSettle();
      expect(find.byType(OneUiDialog), findsNothing);
      expect(await cancelled, 'cancelled');
    });
  }

  for (final highContrast in [false, true]) {
    testWidgets('Modern opaque fallback with highContrast=$highContrast', (
      tester,
    ) async {
      const surfaceColor = Color(0xFFEBE8E4);
      final theme = OneUiThemeData.light(blurEnabled: highContrast);
      await tester.pumpWidget(
        OneUiApp(
          theme: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              containerBackground: surfaceColor,
            ),
          ),
          home: MediaQuery(
            data: MediaQueryData(highContrast: highContrast),
            child: const OneUiDialog(title: 'Opaque'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final surface = _dialogChild(find.byType(OneUiBlurSurface));
      expect(tester.widget<OneUiBlurSurface>(surface).color, surfaceColor);
      expect(_dialogChild(find.byType(BackdropFilter)), findsNothing);
    });
  }

  testWidgets('different label lengths keep equal space around each action', (
    tester,
  ) async {
    final context = await _openHost(tester);
    final result = showOneUiDialog<void>(
      context: context,
      builder: (context) => OneUiDialog(
        title: 'Save changes?',
        actions: [
          OneUiDialogAction(
            label: 'Cancel',
            onPressed: () => Navigator.of(context).pop(),
          ),
          OneUiDialogAction(
            label: 'OK',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    double space(String label) {
      final text = find.text(label);
      final target = find.ancestor(
        of: text,
        matching: find.byType(OneUiTappable),
      );
      return tester.getSize(target).width - tester.getSize(text).width;
    }

    expect(space('Cancel'), closeTo(space('OK'), 1));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await result;
  });

  for (final showDividers in [null, true, false]) {
    testWidgets('S25 ordinary selection leads with radios ($showDividers)', (
      tester,
    ) async {
      final context = await _openHost(tester);
      final result = showOneUiSelectionDialog<int>(
        context: context,
        title: 'Choose',
        showDividers: showDividers,
        selectedValue: 1,
        options: const [
          OneUiSelectionOption(value: 1, label: 'First'),
          OneUiSelectionOption(value: 2, label: 'Second'),
        ],
      );
      await tester.pumpAndSettle();

      Finder option(String label) => find.ancestor(
        of: find.text(label),
        matching: find.byType(OneUiTappable),
      );

      final first = option('First');
      final second = option('Second');
      expect(
        tester.getRect(second).top - tester.getRect(first).bottom,
        closeTo(showDividers == true ? 1 / 3 : 0, .001),
      );
      for (final (label, row, selected) in [
        ('First', first, true),
        ('Second', second, false),
      ]) {
        final icon = find.descendant(
          of: row,
          matching: find.byType(OneUiRadioIndicator),
        );
        expect(tester.widget<OneUiRadioIndicator>(icon).selected, selected);
        expect(
          tester.getRect(icon).right,
          lessThan(tester.getRect(find.text(label)).left),
        );
      }

      await tester.tap(find.text('Second'));
      await tester.pumpAndSettle();
      expect(find.byType(OneUiDialog), findsNothing);
      expect(await result, 2);
    });
  }

  testWidgets('text input actions stay accessible above IME at 200% text', (
    tester,
  ) async {
    final context = await _openHost(
      tester,
      logicalSize: const Size(280, 600),
      textScale: 2,
    );
    final result = showOneUiTextInputDialog(
      context: context,
      title: '이름 변경',
      description:
          'Choose a name to identify this item. You can edit the name later.',
      cancelLabel: '취소',
      confirmLabel: '저장',
    );
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);

    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    final cancel = find.text('취소').hitTestable();
    final save = find.text('저장').hitTestable();
    expect(cancel, findsOneWidget);
    expect(save, findsOneWidget);
    expect(tester.getRect(cancel).bottom, lessThan(300));
    expect(tester.getRect(save).bottom, lessThan(300));

    await tester.enterText(find.byType(EditableText), '새 이름');
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.byType(OneUiDialog), findsNothing);
    expect(await result, '새 이름');
    expect(tester.takeException(), isNull);
  });
}
