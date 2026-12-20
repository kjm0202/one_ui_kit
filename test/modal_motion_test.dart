import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _host = ValueKey('home');
const _body = ValueKey('dialog content');

Future<BuildContext> _mount(WidgetTester tester) async {
  await tester.pumpWidget(const OneUiApp(home: SizedBox.expand(key: _host)));
  return tester.element(find.byKey(_host));
}

Future<int?> _show(BuildContext context) => showOneUiDialog<int>(
  context: context,
  builder: (_) => const SizedBox(key: _body, width: 160, height: 80),
);

void main() {
  testWidgets('dialog moves a fixed distance while the scrim fades linearly', (
    tester,
  ) async {
    final context = await _mount(tester);
    final future = _show(context);
    await tester.pump();
    final content = find.byKey(_body);
    final target = tester.getBottomLeft(find.byKey(_host)).dy;
    double rise() => tester.getBottomLeft(content).dy - target;
    double opacity() => tester
        .widget<FadeTransition>(
          find
              .ancestor(of: content, matching: find.byType(FadeTransition))
              .first,
        )
        .opacity
        .value;
    double dim() => tester
        .widget<AnimatedModalBarrier>(find.byType(AnimatedModalBarrier).last)
        .color
        .value!
        .a;
    const curve = Cubic(.17, .17, .2, 1);
    final route = ModalRoute.of(tester.element(content))!;
    expect(route.transitionDuration, const Duration(milliseconds: 300));
    expect(route.reverseTransitionDuration, const Duration(milliseconds: 300));
    expect(rise(), closeTo(32, .01));
    expect(opacity(), 0);
    expect(dim(), 0);
    await tester.pump(const Duration(milliseconds: 33));
    expect(opacity(), closeTo(curve.transform(33 / 150), .001));
    expect(rise(), closeTo(32 * (1 - curve.transform(33 / 300)), .01));
    await tester.pump(const Duration(milliseconds: 117));
    expect(opacity(), 1);
    expect(dim(), closeTo(23 / 255, .004));
    expect(rise(), closeTo(32 * (1 - curve.transform(.5)), .01));
    expect(tester.getSize(content), const Size(160, 80));
    await tester.pump(const Duration(milliseconds: 151));
    expect(rise(), 0);
    expect(dim(), closeTo(46 / 255, .004));
    Navigator.of(context).pop(7);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(opacity(), closeTo(.5, .001));
    expect(rise(), closeTo(32 * curve.transform(50 / 300), .01));
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacity(), 0);
    expect(rise(), closeTo(32 * curve.transform(.5), .01));
    expect(dim(), closeTo(23 / 255, .004));
    await tester.pumpAndSettle();
    expect(await future, 7);
    expect(content, findsNothing);
  });

  testWidgets('dismissing mid-entry reverses at the visible position', (
    tester,
  ) async {
    final context = await _mount(tester);
    final future = _show(context);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 61));
    final content = find.byKey(_body);
    final before = tester.getTopLeft(content);
    Navigator.of(context).pop(9);
    await tester.pump();
    expect(tester.getTopLeft(content), before);
    await tester.pump(const Duration(milliseconds: 17));
    expect(tester.getTopLeft(content).dy, greaterThan(before.dy));
    await tester.pumpAndSettle();
    expect(await future, 9);
  });

  for (final (name, open, locate)
      in <(String, Future<Object?> Function(BuildContext), Finder)>[
        ('dialog', _show, find.byKey(_body)),
        (
          'bottom sheet',
          (context) => showOneUiBottomSheet<int>(
            context: context,
            builder: (_) => const SizedBox(height: 100),
          ),
          find.byType(OneUiBottomSheet),
        ),
        (
          'menu',
          (context) => showOneUiDropdownMenu<int>(
            context: context,
            position: const RelativeRect.fromLTRB(40, 40, 700, 520),
            items: const [OneUiMenuItem(value: 2, label: 'Two')],
          ),
          find.byType(OneUiDropdownMenu<int>),
        ),
        (
          'time picker',
          (context) => showOneUiTimePicker(
            context: context,
            initialTime: const OneUiTimeOfDay(hour: 6, minute: 0),
          ),
          find.byType(OneUiTimePicker),
        ),
        (
          'color picker',
          (context) => showOneUiColorPicker(
            context: context,
            initialColor: const Color(0xff112233),
          ),
          find.byType(OneUiColorPicker),
        ),
      ]) {
    testWidgets('$name responds to motion changes on entry and dismissal', (
      tester,
    ) async {
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      Future<void> reduced(bool enabled) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: enabled);
        await tester.pump();
        await tester.pump();
      }

      final context = await _mount(tester);
      final result = open(context);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 42));
      final route = ModalRoute.of(tester.element(locate))!;
      expect(route.animation!.isCompleted, isFalse);
      await reduced(true);
      expect(route.animation!.isCompleted, isTrue);
      await reduced(false);
      expect(route.reverseTransitionDuration, greaterThan(Duration.zero));
      Navigator.of(context).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 38));
      expect(route.animation!.status, AnimationStatus.reverse);
      await reduced(true);
      await tester.pump();
      expect(locate, findsNothing);
      expect(await result, isNull);
      expect(find.byType(AnimatedModalBarrier), findsNothing);
      // A modal opened with motion disabled must also honor re-enabling it.
      final next = open(context);
      await tester.pump();
      final second = ModalRoute.of(tester.element(locate))!;
      expect(second.animation!.isCompleted, isTrue);
      await reduced(false);
      Navigator.of(context).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 42));
      expect(second.animation!.status, AnimationStatus.reverse);
      await tester.pumpAndSettle();
      expect(await next, isNull);
    });
  }
}
