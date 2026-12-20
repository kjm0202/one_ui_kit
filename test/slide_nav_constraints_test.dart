import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _host(
  Widget child, {
  required double width,
  TextDirection direction = TextDirection.ltr,
  double scale = 1,
  bool reduced = false,
}) => OneUiApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(scale),
        disableAnimations: reduced,
      ),
      child: Directionality(
        textDirection: direction,
        child: Center(
          child: SizedBox(width: width, child: child),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('interactive page dots use the selected Korean page label', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => Localizations.override(
            context: context,
            locale: const Locale('ko'),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: OneUiPageIndicator(
                count: 3,
                currentIndex: 1,
                onDotTapped: (_) {},
              ),
            ),
          ),
        ),
        width: 100,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('3페이지 중 2페이지')),
      matchesSemantics(
        label: '3페이지 중 2페이지',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        isFocusable: true,
        hasFocusAction: true,
        hasTapAction: true,
        hasEnabledState: true,
        isEnabled: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('zero-duration page changes swap the resting dots in one frame', (
    tester,
  ) async {
    const first = OneUiPageIndicator(
      count: 2,
      currentIndex: 0,
      dotSize: 7,
      activeDotWidth: 7,
      spacing: 12,
      animationDuration: Duration.zero,
    );
    const second = OneUiPageIndicator(
      count: 2,
      currentIndex: 1,
      dotSize: 7,
      activeDotWidth: 7,
      spacing: 12,
      animationDuration: Duration.zero,
    );
    final dots = find.descendant(
      of: find.byType(OneUiPageIndicator),
      matching: find.byType(AnimatedContainer),
    );
    Color? color(int index) {
      final decoration = tester
          .renderObject<RenderDecoratedBox>(
            find.descendant(
              of: dots.at(index),
              matching: find.byType(DecoratedBox),
            ),
          )
          .decoration;
      return (decoration as BoxDecoration).color;
    }

    await tester.pumpWidget(_host(first, width: 200));
    final selected = color(0);
    final idle = color(1);
    expect(selected, isNot(idle));
    expect(
      tester.getCenter(dots.last).dx - tester.getCenter(dots.first).dx,
      19,
    );
    await tester.pumpWidget(_host(second, width: 200));
    expect(color(0), idle);
    expect(color(1), selected);
  });

  testWidgets('412 dp carousel presents five labels in the design preview', (
    tester,
  ) async {
    const labels = ['One', 'Two', 'Mid', 'Four', 'Five'];
    await tester.pumpWidget(
      OneUiApp(
        themeMode: OneUiThemeMode.dark,
        home: Center(
          child: SizedBox(
            width: 412,
            child: OneUiCarouselNav(
              items: labels,
              selectedIndex: 2,
              onSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    final viewport = tester.getRect(find.byType(OneUiCarouselNav));
    final targets = find.byType(OneUiTappable);
    expect(tester.getSize(targets.at(2)).width, closeTo(98.4, .01));
    expect(tester.getCenter(targets.at(2)).dx, viewport.center.dx);
    for (final label in labels) {
      expect(find.text(label).hitTestable(), findsOneWidget);
      expect(
        tester.widget<Text>(find.text(label)).style!.color,
        Color(label == 'Mid' ? 0xFFFCFCFF : 0xFFA3A3A7),
      );
    }
  });

  for (final direction in TextDirection.values) {
    testWidgets(
      'narrow carousel uses visible keyboard focus in ${direction.name}',
      (tester) async {
        const labels = ['One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven'];
        var selected = 3;
        var accept = false;
        final calls = <int>[];
        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (context, setState) => OneUiCarouselNav(
                items: labels,
                selectedIndex: selected,
                onSelected: (index) {
                  calls.add(index);
                  if (accept) setState(() => selected = index);
                },
              ),
            ),
            width: 80,
            direction: direction,
          ),
        );
        FocusNode focusOf(String label) =>
            Focus.of(tester.element(find.text(label)));
        final forward = direction == TextDirection.ltr
            ? LogicalKeyboardKey.arrowRight
            : LogicalKeyboardKey.arrowLeft;
        final backward = direction == TextDirection.ltr
            ? LogicalKeyboardKey.arrowLeft
            : LogicalKeyboardKey.arrowRight;

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(focusOf('Four').hasPrimaryFocus, isTrue);
        expect(find.text('Four').hitTestable(), findsOneWidget);
        expect(focusOf('Two').canRequestFocus, isFalse);

        await tester.sendKeyEvent(forward);
        await tester.pump();
        expect(calls, [4]);
        expect(focusOf('Four').hasPrimaryFocus, isTrue);
        accept = true;
        await tester.sendKeyEvent(forward);
        await tester.pump();
        await tester.pump();
        expect(focusOf('Five').hasPrimaryFocus, isTrue);
        expect(find.text('Five').hitTestable(), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        expect(calls, [4, 4, 4]);

        await tester.sendKeyEvent(backward);
        await tester.pump();
        await tester.pump();
        expect(focusOf('Four').hasPrimaryFocus, isTrue);
        expect(calls, [4, 4, 4, 3]);
      },
    );

    testWidgets(
      'a second carousel tap retargets smoothly in ${direction.name}',
      (tester) async {
        const labels = ['One', 'Two', 'Mid', 'Four', 'Five'];
        var selected = 2;
        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (context, setState) => OneUiCarouselNav(
                items: labels,
                selectedIndex: selected,
                onSelected: (i) => setState(() => selected = i),
              ),
            ),
            width: 412,
            direction: direction,
          ),
        );
        final viewport = tester.getRect(find.byType(OneUiCarouselNav));
        final middle = find.text(labels[2]);
        await tester.tap(find.text(labels[3]));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));
        final inFlight = tester.getCenter(middle).dx;
        expect(inFlight, isNot(viewport.center.dx));
        await tester.tap(find.text(labels[1]));
        await tester.pump();
        expect(tester.getCenter(middle).dx, closeTo(inFlight, .01));
        await tester.pumpAndSettle();
        expect(selected, 1);
        expect(
          tester.getCenter(find.text(labels[1])).dx,
          closeTo(viewport.center.dx, .01),
        );
      },
    );

    for (final interactive in [false, true]) {
      testWidgets(
        'page dots reveal their selected capsule in ${direction.name}, interactive=$interactive',
        (tester) async {
          final calls = <int>[];
          Widget indicator(int index, {bool reduced = false}) => _host(
            OneUiPageIndicator(
              count: 9,
              currentIndex: index,
              activeDotWidth: 18,
              onDotTapped: interactive ? calls.add : null,
            ),
            width: 54,
            direction: direction,
            reduced: reduced,
          );
          final dots = find.descendant(
            of: find.byType(OneUiPageIndicator),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is AnimatedContainer &&
                  widget.constraints?.maxHeight == 6,
            ),
          );
          final viewport = find.byType(SingleChildScrollView);
          void expectVisible(int index) {
            final dot = tester.getRect(dots.at(index));
            final clip = tester.getRect(viewport);
            expect(dot.width, 18);
            expect(dot.left, greaterThanOrEqualTo(clip.left));
            expect(dot.right, lessThanOrEqualTo(clip.right));
          }

          await tester.pumpWidget(indicator(7));
          await tester.pump();
          expectVisible(7);
          if (interactive) {
            await tester.tap(dots.at(7));
            expect(calls, [7]);
          }

          await tester.pumpWidget(indicator(0));
          await tester.pump(const Duration(milliseconds: 40));
          expect(tester.getSize(dots.at(0)).width, inExclusiveRange(6, 18));
          await tester.pumpWidget(indicator(0, reduced: true));
          await tester.pump();
          expectVisible(0);
          expect(tester.getSize(dots.at(7)).width, 6);
        },
      );
    }

    testWidgets(
      'carousel selection stays vertically readable in ${direction.name}',
      (tester) async {
        const label = 'Selected destination with a longer name';
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          _host(
            OneUiCarouselNav(
              items: const ['First', label, 'Last'],
              selectedIndex: 1,
              onSelected: (_) {},
            ),
            width: 170,
            scale: 2,
            direction: direction,
          ),
        );
        final selected = find.text(label);
        final paragraph = tester.renderObject<RenderParagraph>(selected);
        final rect = tester.getRect(selected);
        final viewport = tester.getRect(find.byType(OneUiCarouselNav));
        expect(rect.height, paragraph.getMaxIntrinsicHeight(rect.width));
        expect(viewport.top, lessThan(rect.top));
        expect(viewport.bottom, greaterThan(rect.bottom));
        expect(paragraph.didExceedMaxLines, isTrue);
        expect(find.bySemanticsLabel(label), findsOneWidget);
        expect(tester.takeException(), isNull);
        semantics.dispose();
      },
    );
  }
}
