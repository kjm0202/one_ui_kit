import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit/src/inputs/one_ui_radio_indicator.dart';

void _window(WidgetTester t, [Size size = const Size(360, 780)]) {
  t.view.devicePixelRatio = 3;
  t.view.physicalSize = size * 3;
  addTearDown(t.view.reset);
}

Finder _action(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(OneUiTappable));

Finder _key(String key) => find.byKey(ValueKey(key));

class _Dots implements Canvas {
  final dots = <(Offset, double, Color)>[];
  @override
  void drawCircle(Offset c, double radius, Paint p) =>
      dots.add((c, radius, p.color));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  testWidgets(
    'Picker3 phone landscape uses two columns and sw600 returns to one',
    (t) async {
      _window(t, const Size(780, 360));
      await t.pumpWidget(const OneUiApp(home: Text('Open')));
      final result = showOneUiColorPicker(
        context: t.element(find.text('Open')),
        initialColor: const Color(0xff123456),
      );
      await t.pumpAndSettle();
      final surface = find.byType(OneUiColorPicker);
      Rect box(String key) =>
          t.getRect(_key(key)).shift(-t.getTopLeft(surface));
      expect(t.getSize(surface), const Size(600, 322)); // 6+56+216+36+8
      expect(box('one-ui-swatch-0').topLeft, const Offset(24.5, 74.5));
      final preview = box('one-ui-color-preview');
      final recent = box('one-ui-recent-0');
      expect(preview.center.dx, closeTo(238 + 28, .001));
      expect(preview.center.dy, closeTo(278 - 19 - 36 - 19 - 21, .001));
      expect(recent, const Rect.fromLTWH(238, 223, 36, 36));
      expect(box('one-ui-recent-6').right, 576);
      expect(_key('one-ui-brightness').hitTestable(), findsNothing);
      await t.tap(_key('one-ui-swatch-45'));
      await t.pumpAndSettle();
      await t.tap(find.text('Spectrum'));
      await t.pumpAndSettle();
      expect(box('one-ui-spectrum'), const Rect.fromLTWH(24, 74, 194, 188));
      expect(box('one-ui-brightness').height, 30);
      expect(box('one-ui-brightness').left, 238);
      expect(box('one-ui-brightness').bottom, 147);
      expect(box('one-ui-color-preview'), preview);
      expect(box('one-ui-recent-0'), recent);
      expect(t.getTopLeft(_action('Apply')).dy - t.getTopLeft(surface).dy, 278);

      // layout-sw600dp wins over layout-land. The 320dp editor and 24dp
      // side padding give the row a 272dp span. Do not assume a window width.
      for (final screen in [const Size(980, 600), const Size(600, 980)]) {
        t.view.physicalSize = screen * 3;
        await t.pumpAndSettle();
        final middle = t.getSize(surface).width / 2;
        expect(box('one-ui-spectrum').size, const Size(291, 248));
        expect(box('one-ui-spectrum').top, 84);
        expect(box('one-ui-spectrum').center.dx, middle - .5);
        expect(box('one-ui-recent-0').left, middle - 136);
        expect(box('one-ui-recent-5').right, middle + 136);
        expect(box('one-ui-recent-0').height, 40);
        expect(_key('one-ui-recent-6'), findsNothing);
        expect(
          box('one-ui-color-preview').top,
          greaterThan(box('one-ui-spectrum').bottom),
        );
        expect(t.takeException(), isNull);
      }
      await t.tap(find.text('Swatches'));
      await t.pumpAndSettle();
      expect(box('one-ui-swatch-0').top, 84.5);
      expect(
        box('one-ui-swatch-109').right - box('one-ui-swatch-0').left,
        closeTo(292, .01),
      );
      await t.tap(find.text('Apply'));
      await t.pumpAndSettle();
      expect(await result, const Color(0xffff0000));
    },
  );

  testWidgets(
    'Picker3 narrows the viewport, preserving the 600dp editor and fixed actions',
    (t) async {
      _window(t, const Size(450, 360));
      await t.pumpWidget(const OneUiApp(home: Text('Open')));
      final result = showOneUiColorPicker(
        context: t.element(find.text('Open')),
        initialColor: const Color(0xff123456),
        recentColors: List.generate(7, (i) => Color(0xff010200 + i)),
      );
      await t.pumpAndSettle();
      final surface = t.getRect(find.byType(OneUiColorPicker));
      expect(surface.width, 430);
      final apply = t.getRect(_action('Apply'));
      expect(apply.right, surface.right - 24);
      final last = _key('one-ui-recent-6');
      expect(last.hitTestable(), findsNothing);
      final view = find.byWidgetPredicate(
        (w) =>
            w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      );
      expect(view, findsOneWidget);
      await t.drag(view, const Offset(-260, 0));
      await t.pumpAndSettle();
      expect(last.hitTestable(), findsOneWidget);
      expect(t.getRect(_action('Apply')), apply);
      await t.tap(last);
      await t.tap(find.text('Apply'));
      await t.pumpAndSettle();
      expect(await result, const Color(0xff010206));
    },
  );

  testWidgets(
    'Picker3 RTL landscape swaps the two columns, preserving physical swatch coordinates',
    (t) async {
      _window(t, const Size(780, 360));
      await t.pumpWidget(
        const OneUiApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Center(
              child: OneUiColorPicker(initialColor: Color(0xff123456)),
            ),
          ),
        ),
      );
      final surface = t.getRect(find.byType(OneUiColorPicker));
      final first = t.getRect(_key('one-ui-swatch-0'));
      final last = t.getRect(_key('one-ui-swatch-10'));
      expect(first.left - surface.left, 600 - 238 + 24.5);
      expect(last.left, greaterThan(first.left));
      expect(surface.right - t.getRect(_key('one-ui-recent-0')).right, 238);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'Confirmed plain choices share 32dp indicators and full list padding in RTL',
    (t) async {
      _window(t);
      const options = [OneUiSelectionOption(value: 1, label: 'Choice')];
      for (final multi in [true, false]) {
        await t.pumpWidget(
          OneUiApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: multi
                  ? const OneUiMultiChoiceDialog<int>(
                      style: OneUiDialogStyle.legacy,
                      title: 'Title',
                      options: options,
                      confirmLabel: 'OK',
                    )
                  : const OneUiSelectionDialog<int>(
                      style: OneUiDialogStyle.modern,
                      title: 'Title',
                      options: options,
                      confirmLabel: 'OK',
                    ),
            ),
          ),
        );
        final row = t.getRect(_action('Choice'));
        final frame = t.getRect(find.byType(OneUiBlurSurface));
        final indicator = multi
            ? find.byType(OneUiCheckbox)
            : find.byType(OneUiRadioIndicator);
        expect(frame.right - row.right, 20);
        expect(row.right - t.getCenter(indicator).dx, 14);
        expect(t.getRect(_action('OK')).top - row.bottom, closeTo(16, .01));
        await t.tap(find.text('Choice'));
        await t.pumpAndSettle();
        if (multi) {
          expect(t.widget<OneUiCheckbox>(indicator).value, isTrue);
        } else {
          expect(t.widget<OneUiRadioIndicator>(indicator).selected, isTrue);
        }
      }
    },
  );

  testWidgets('SESL spinner resolves the landscape alert button bar', (
    t,
  ) async {
    _window(t, const Size(780, 360));
    await t.pumpWidget(
      OneUiApp(
        home: Center(
          child: OneUiTimePicker(
            initialTime: const OneUiTimeOfDay(hour: 12, minute: 30),
            style: OneUiTimePickerStyle.sesl,
            onDone: (_) {},
          ),
        ),
      ),
    );
    expect(
      t.getRect(find.byType(OneUiTimePicker)).bottom -
          t.getRect(_action('Done')).bottom,
      closeTo(8, .01),
    );
  });

  testWidgets(
    'AlertController omits an absent buttonPanel and reserves customPanel minimum',
    (t) async {
      _window(t);
      for (final style in [OneUiDialogStyle.modern, OneUiDialogStyle.legacy]) {
        await t.pumpWidget(
          OneUiApp(
            home: OneUiDialog(style: style, description: 'Body'),
          ),
        );
        final surface = find.byType(OneUiBlurSurface);
        expect(
          t.getRect(surface).bottom - t.getRect(find.text('Body')).bottom,
          closeTo(16, .01),
        );
        await t.pumpWidget(
          OneUiApp(
            home: OneUiDialog(
              style: style,
              extraContent: const SizedBox(height: 12),
            ),
          ),
        );
        expect(t.getSize(surface).height, 48);
      }
    },
  );

  for (final (size, gap, bottom) in [
    (const Size(360, 780), 16, 20),
    (const Size(780, 360), 8, 8),
    (const Size(915, 412), 16, 20),
  ]) {
    testWidgets('ButtonBarLayout stacks wide actions at $size', (t) async {
      _window(t, size);
      await t.pumpWidget(
        const OneUiApp(
          home: OneUiDialog(
            title: 'Save',
            actions: [
              OneUiDialogAction(label: 'Discard unsaved changes'),
              OneUiDialogAction(label: 'Keep editing the draft'),
            ],
          ),
        ),
      );
      final first = t.getRect(_action('Discard unsaved changes'));
      final last = t.getRect(_action('Keep editing the draft'));
      final panel = t.getRect(find.byType(OneUiBlurSurface));
      expect(first.left - panel.left, 24);
      expect(panel.right - last.right, 24);
      expect(last.top - first.bottom, closeTo(gap, .01));
      expect(panel.bottom - last.bottom, closeTo(bottom, .01));
      expect(
        find.byWidgetPredicate(
          (w) => w is SizedBox && w.width == 1 && w.height == 16,
        ),
        findsNothing,
      );
    });
  }

  for (final (size, titleGap, listGap) in [
    (const Size(360, 780), 12, 16),
    (const Size(780, 360), 6, 12),
    (const Size(915, 412), 4, 26),
  ]) {
    testWidgets('RecycleListView with and without a button at $size', (
      t,
    ) async {
      _window(t, size);
      for (final cancel in [null, 'Cancel']) {
        await t.pumpWidget(
          OneUiApp(
            home: OneUiSelectionDialog<int>(
              title: 'Choose',
              cancelLabel: cancel,
              selectedValue: 1,
              options: const [OneUiSelectionOption(value: 1, label: 'Option')],
            ),
          ),
        );
        final panel = t.getRect(find.byType(OneUiBlurSurface));
        final row = t.getRect(_action('Option'));
        expect(row.left - panel.left, 20);
        expect(panel.right - row.right, 20);
        expect(
          row.top - t.getRect(find.text('Choose')).bottom,
          closeTo(titleGap, .01),
        );
        expect(row.height, greaterThanOrEqualTo(52));
        expect(
          row.height - t.getSize(find.text('Option')).height,
          greaterThanOrEqualTo(27.99),
        );
        expect(t.getCenter(find.byType(OneUiRadioIndicator)).dx - row.left, 14);
        final next = cancel == null
            ? panel.bottom
            : t.getRect(_action(cancel)).top;
        expect(next - row.bottom, closeTo(cancel == null ? 20 : listGap, .01));
      }
    });
  }

  testWidgets(
    'Picker3 uses a 307dp swatch frame and its own AlertDialog buttons',
    (t) async {
      _window(t);
      await t.pumpWidget(const OneUiApp(home: Text('Open')));
      final result = showOneUiColorPicker(
        context: t.element(find.text('Open')),
        initialColor: const Color(0xff123456),
      );
      await t.pumpAndSettle();
      final panel = t.getRect(find.byType(OneUiColorPicker));
      final swatch = t.getRect(_key('one-ui-swatch-0'));
      // SeslColorSwatchView uses 4.5 physical pixels after sesl_swatch_rect_*.
      expect((swatch.left - panel.left) * 3, closeTo(23 * 3 + 4.5, .001));
      expect(
        (swatch.top - panel.top) * 3,
        closeTo((12 + 56 + 15) * 3 + 4.5, .001),
      );
      expect(_key('one-ui-swatch-selection'), findsNothing);
      final preview = t.getRect(_key('one-ui-color-preview'));
      expect(
        preview.center.dy - panel.top,
        closeTo(12 + 56 + 307 + 20 + 21, .001),
      );
      expect(_key('one-ui-recent-5'), findsOneWidget);
      expect(find.bySemanticsLabel('Eyedropper'), findsNothing);
      final recent = t.getRect(_key('one-ui-recent-0'));
      expect(recent.top - preview.center.dy, closeTo(21 + 36, .001));
      final button = t.getRect(_action('Apply'));
      expect(button.top - recent.bottom, closeTo(16, .01));
      expect(button.height, 36);
      expect(panel.bottom - button.bottom, 20);
      expect(panel.right - button.right, 24);
      expect(
        t.getSize(
          find.byWidgetPredicate(
            (w) => w is ColoredBox && w.color.toARGB32() == 0x3b848487,
          ),
        ),
        const Size(1, 16),
      );
      await t.tap(find.text('Spectrum'));
      await t.pumpAndSettle();
      final picker = t.getRect(find.byType(OneUiColorPicker));
      expect(
        t.getRect(_key('one-ui-spectrum')).shift(-picker.topLeft),
        const Rect.fromLTRB(24, 84, 316, 332),
      );
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(await result, isNull);
    },
  );

  testWidgets(
    'Picker3 interprets right and bottom as coordinates in every qualifier',
    (t) async {
      _window(t);
      for (final (window, rect) in [
        (const Size(340, 780), const Rect.fromLTRB(24, 16, 289, 264)),
        (const Size(360, 780), const Rect.fromLTRB(24, 16, 316, 264)),
        (const Size(384, 800), const Rect.fromLTRB(36, 16, 328, 264)),
        (const Size(411, 830), const Rect.fromLTRB(49, 16, 340, 264)),
        (const Size(475, 890), const Rect.fromLTRB(54, 16, 345, 264)),
        (const Size(780, 340), const Rect.fromLTRB(24, 12, 218, 190)),
        (const Size(780, 360), const Rect.fromLTRB(24, 12, 218, 200)),
        (const Size(980, 600), const Rect.fromLTRB(54, 16, 345, 264)),
      ]) {
        t.view.physicalSize = window * 3;
        await t.pumpWidget(
          const OneUiApp(
            home: SingleChildScrollView(
              child: OneUiColorPicker(
                initialColor: Color(0xff123456),
                initialMode: OneUiColorPickerMode.spectrum,
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(
          t.getSize(_key('one-ui-spectrum')),
          rect.size,
          reason: window.toString(),
        );
      }
    },
  );

  testWidgets('SeslMenuDivider distributes integer pixels between the dots', (
    t,
  ) async {
    _window(t);
    await t.pumpWidget(
      const OneUiApp(
        home: Center(
          child: OneUiDropdownMenu<int>(
            compact: true,
            maxWidth: 168,
            items: [
              OneUiMenuItem(value: 1, label: 'A'),
              OneUiMenuItem(value: 2, label: 'B', dividerBefore: true),
            ],
          ),
        ),
      ),
    );
    final box = find.byWidgetPredicate(
      (w) => w is SizedBox && w.height == 5 / 3 && w.child is CustomPaint,
    );
    final content = t.widget<Padding>(
      find.ancestor(of: find.text('A'), matching: find.byType(Padding)).first,
    );
    expect(
      content.padding,
      const EdgeInsets.symmetric(horizontal: 24, vertical: 35 / 3),
    );
    final size = t.getSize(box);
    expect(size.width, 144);
    final rowPadding = t.widget<Padding>(
      find.ancestor(of: box, matching: find.byType(Padding)).first,
    );
    expect(
      rowPadding.padding,
      const EdgeInsets.symmetric(horizontal: 12, vertical: 22 / 3),
    );
    final dots = _Dots();
    final paint = t.widget<CustomPaint>(
      find.descendant(of: box, matching: find.byType(CustomPaint)),
    );
    paint.painter!.paint(dots, size);
    // width 432, diameter 4, pitch 13 → 32 intervals, 12 with an extra pixel.
    expect(dots.dots.length, 33);
    expect(dots.dots.first.$2 * 3, 2);
    expect(dots.dots.first.$3.toARGB32(), 0xffa6a6a9);
    expect(dots.dots.map((d) => (d.$1.dx * 3).round()), [
      for (int i = 0; i < 33; i++) 2 + i * 13 + (i < 12 ? i : 12),
    ]);
  });
}
