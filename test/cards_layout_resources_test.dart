import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('Clock temperature has a separate text role (dark=$dark)', (
      tester,
    ) async {
      for (final (hour, contrast, color, weight) in [
        (12, false, dark ? 0xFFFAFAFA : 0xFF252525, FontWeight.w300),
        (23, false, 0xFFE9E9EC, FontWeight.w300),
        (12, true, dark ? 0xFFFAFAFA : 0xFF010102, FontWeight.w400),
      ]) {
        await tester.pumpWidget(
          OneUiApp(
            themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(360, 780),
                highContrast: contrast,
                disableAnimations: true,
              ),
              child: Center(
                child: SizedBox(
                  width: 340,
                  child: OneUiWorldClockCard(
                    city: '서울',
                    time: DateTime.utc(2026, 12, 12, hour),
                    difference: '현지 시간대',
                    temperature: '6°',
                  ),
                ),
              ),
            ),
          ),
        );
        final temperature = tester.widget<Text>(find.text('6°')).style!;
        expect(temperature.color, Color(color));
        expect(temperature.fontSize, 16);
        expect(temperature.fontWeight, weight);
        final difference = tester.widget<Text>(find.text('현지 시간대')).style!;
        expect(difference.fontWeight, FontWeight.w400);
        expect(difference.fontSize, 13);
        if (hour == 12 && !contrast) {
          expect(difference.color, Color(dark ? 0xFF99999E : 0xFF8C8C91));
        }
      }
    });

    testWidgets(
      'Refresh surface respects SESL and custom colors (dark=$dark)',
      (tester) async {
        final defaults = dark ? OneUiThemeData.dark() : OneUiThemeData.light();
        for (final override in [null, const Color(0xFF304050)]) {
          final theme = defaults.copyWith(
            colorScheme: defaults.colorScheme.copyWith(
              containerBackground: override,
            ),
          );
          final key = GlobalKey<OneUiRefreshIndicatorState>();
          final finish = Completer<void>();
          await tester.pumpWidget(
            OneUiApp(
              theme: theme,
              darkTheme: theme,
              themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
              home: OneUiRefreshIndicator(
                key: key,
                onRefresh: () => finish.future,
                child: ListView(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final refresh = key.currentState!.show();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          final surface = find.ancestor(
            of: find.byType(OneUiCircularProgressIndicator),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is DecoratedBox &&
                  widget.decoration is BoxDecoration &&
                  (widget.decoration as BoxDecoration).shape == BoxShape.circle,
            ),
          );
          expect(tester.getSize(surface), const Size.square(40));
          final decoration =
              tester.widget<DecoratedBox>(surface).decoration as BoxDecoration;
          expect(
            decoration.color,
            override ??
                (dark ? const Color(0xFF252528) : const Color(0xFFFAFAFF)),
          );
          finish.complete();
          await tester.pumpAndSettle();
          await refresh;
        }
      },
    );
  }
}
