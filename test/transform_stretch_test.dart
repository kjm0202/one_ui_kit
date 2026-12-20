import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _list({
  Axis axis = Axis.vertical,
  bool reverse = false,
  bool reduced = false,
  bool suppress = false,
  bool useTransform = true,
  ScrollController? controller,
}) => OneUiApp(
  scrollBehavior: OneUiScrollBehavior(useTransformStretch: useTransform),
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: NotificationListener<OverscrollIndicatorNotification>(
        onNotification: (notification) {
          if (suppress) notification.disallowIndicator();
          return false;
        },
        child: ListView(
          controller: controller,
          scrollDirection: axis,
          reverse: reverse,
          children: const [SizedBox(width: 1800, height: 1800)],
        ),
      ),
    ),
  ),
);

void main() {
  final stretch = find.descendant(
    of: find.byType(ListView),
    matching: find.byType(Transform),
  );
  for (final axis in Axis.values) {
    for (final reverse in [false, true]) {
      testWidgets(
        '$axis reversed=$reverse stretches only the scroll axis and settles',
        (t) async {
          final controller = ScrollController();
          addTearDown(controller.dispose);
          await t.pumpWidget(
            _list(axis: axis, reverse: reverse, controller: controller),
          );
          final vertical = axis == Axis.vertical;
          final sign = reverse ? -1.0 : 1.0;
          final pull = vertical ? Offset(0, sign * 160) : Offset(sign * 160, 0);
          for (final start in [true, false]) {
            final end = controller.position.maxScrollExtent;
            controller.jumpTo(start ? 0 : end);
            await t.pumpAndSettle();
            final drag = await t.startGesture(
              t.getCenter(find.byType(ListView)),
            );
            await drag.moveBy(start ? pull : -pull);
            await t.pump();
            final transform = t.widget<Transform>(stretch);
            final lower = start == reverse;
            expect(
              transform.alignment,
              vertical
                  ? (lower ? Alignment.bottomCenter : Alignment.topCenter)
                  : (lower ? Alignment.centerRight : Alignment.centerLeft),
            );
            expect(
              transform.transform.entry(vertical ? 1 : 0, vertical ? 1 : 0),
              inExclusiveRange(1, 1.033),
            );
            expect(
              transform.transform.entry(vertical ? 0 : 1, vertical ? 0 : 1),
              1,
            );
            await drag.up();
            await t.pumpAndSettle();
            expect(t.widget<Transform>(stretch).transform.isIdentity(), isTrue);
            expect(controller.offset, start ? 0 : end);
          }
        },
      );
    }
  }
  testWidgets('suppression and reduced motion prevent the transform', (
    t,
  ) async {
    await t.pumpWidget(_list(suppress: true));
    await t.drag(find.byType(ListView), const Offset(0, 175));
    await t.pump();
    expect(t.widget<Transform>(stretch).transform.isIdentity(), isTrue);
    await t.pumpWidget(_list(reduced: true));
    expect(stretch, findsNothing);
    expect(find.byType(StretchEffect), findsNothing);
  });
  testWidgets('an interrupted pull can immediately scroll into the list', (
    t,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await t.pumpWidget(_list(controller: controller));
    await t.drag(find.byType(ListView), const Offset(0, 200));
    await t.pump();
    await t.pump(const Duration(milliseconds: 32));
    expect(t.widget<Transform>(stretch).transform.isIdentity(), isFalse);
    await t.fling(find.byType(ListView), const Offset(0, -120), 1000);
    await t.pumpAndSettle();
    expect(controller.offset, greaterThan(100));
    expect(t.widget<Transform>(stretch).transform.isIdentity(), isTrue);
  });

  testWidgets(
    'a residual fling only starts edge stretch at visible physical speeds',
    (t) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await t.pumpWidget(_list(controller: controller, useTransform: false));
      final context = controller.position.context.notificationContext!;
      final effect = find.byType(StretchEffect);
      for (final ratio in [1.0, 3.0]) {
        OverscrollNotification(
          metrics: controller.position.copyWith(devicePixelRatio: ratio),
          context: context,
          overscroll: -0.1,
          velocity: -120,
        ).dispatch(context);
        await t.pump();
        await t.pump(const Duration(milliseconds: 40));
        final strength = t.widget<StretchEffect>(effect).stretchStrength;
        if (ratio == 1) {
          expect(strength, 0);
        } else {
          expect(strength, greaterThan(0));
        }
        await t.pumpAndSettle();
        expect(t.widget<StretchEffect>(effect).stretchStrength, 0);
        expect(controller.offset, 0);
      }
    },
  );

  testWidgets(
    'a fling into the trailing edge recoils without moving the list',
    (t) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await t.pumpWidget(_list(controller: controller));
      final end = controller.position.maxScrollExtent;
      controller.jumpTo(end - 180);
      await t.fling(find.byType(ListView), const Offset(0, -100), 2000);
      await t.pump();
      await t.pump(const Duration(milliseconds: 120));
      await t.pump(const Duration(milliseconds: 32));
      expect(controller.offset, end);
      final effect = t.widget<Transform>(stretch);
      expect(effect.alignment, Alignment.bottomCenter);
      expect(effect.transform.entry(1, 1), greaterThan(1));
      await t.pumpAndSettle();
      expect(controller.offset, end);
      expect(t.widget<Transform>(stretch).transform.isIdentity(), isTrue);
    },
  );
}
