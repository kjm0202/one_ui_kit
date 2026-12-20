import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

Widget _host(
  Widget child, {
  bool dark = false,
  bool fullDay = true,
  bool highContrast = false,
  bool blur = true,
  bool reduced = false,
  double width = 340,
  double scale = 1,
}) => OneUiApp(
  theme: OneUiThemeData.light(blurEnabled: blur),
  darkTheme: OneUiThemeData.dark(blurEnabled: blur),
  themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(360, 780),
      alwaysUse24HourFormat: fullDay,
      highContrast: highContrast,
      disableAnimations: reduced,
      textScaler: TextScaler.linear(scale),
    ),
    child: Center(
      child: SizedBox(width: width, child: child),
    ),
  ),
);

void main() {
  final day = DateTime.utc(2026, 12, 12, 17, 59);
  final night = day.add(const Duration(minutes: 1));
  final surface = find.byType(OneUiBlurSurface);
  Color? tint(WidgetTester tester) =>
      tester.widget<OneUiBlurSurface>(surface).color;

  testWidgets('city and time difference keep adjacent line boxes', (
    tester,
  ) async {
    for (final scale in [1.0, 1.5, 2.0]) {
      await tester.pumpWidget(
        _host(
          OneUiWorldClockCard(city: '서울', time: day, difference: '현지 시간대'),
          scale: scale,
        ),
      );
      final title = tester.getRect(find.text('서울'));
      final description = tester.getRect(find.text('현지 시간대'));
      if (scale == 1) {
        expect(tester.getSize(surface).height, 116);
      } else {
        expect(tester.getSize(surface).height, greaterThan(116));
      }
      expect(description.top, closeTo(title.bottom, .01));
      expect(description.left, closeTo(title.left, .01));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('nonoverlapping clocks can share a single backdrop', (
    tester,
  ) async {
    final group = BackdropKey();
    var taps = 0;
    await tester.pumpWidget(
      _host(
        Column(
          children: [
            OneUiWorldClockCard(
              city: 'London',
              time: day,
              backdropGroupKey: group,
              onTap: () => taps++,
            ),
            OneUiWorldClockCard(
              city: 'Berlin',
              time: night,
              difference: '1 hour ahead',
              weatherIcon: OneUiIcons.darkMode,
              temperature: '6°',
              weatherLabel: 'Clear sky, 6 degrees',
              backdropGroupKey: group,
            ),
          ],
        ),
        dark: true,
      ),
    );
    final layers = tester.widgetList<BackdropFilter>(
      find.byType(BackdropFilter),
    );
    expect(layers, hasLength(2));
    expect(layers.map((w) => w.backdropGroupKey), everyElement(same(group)));
    expect(
      tester.widgetList<OneUiBlurSurface>(surface).map((w) => w.color),
      const [Color(0x4DCBCBCB), Color(0x660B0B3D)],
    );
    expect(tester.getSize(surface.first), const Size(340, 116));
    expect(find.text('17:59'), findsOneWidget);
    expect(find.text('18:00'), findsOneWidget);
    expect(find.bySemanticsLabel('Clear sky, 6 degrees'), findsOneWidget);
    await tester.tap(find.text('London'));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  for (final reduced in [true, false]) {
    testWidgets('the local clock crosses 18:00, reduced=$reduced', (
      tester,
    ) async {
      Widget city(DateTime time) => _host(
        OneUiWorldClockCard.converter(city: 'Paris', time: time, isLocal: true),
        reduced: reduced,
      );
      await tester.pumpWidget(city(day));
      const light = Color(0xB3FCFCFF);
      const dark = Color(0x660B0B3D);
      expect(tint(tester), light);
      await tester.pumpWidget(city(night));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tint(tester), reduced ? dark : Color.lerp(light, dark, .5));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tint(tester), dark);
    });
  }

  testWidgets('night remains legible with transparency or contrast overrides', (
    tester,
  ) async {
    for (final highContrast in [false, true]) {
      await tester.pumpWidget(
        _host(
          OneUiWorldClockCard(city: 'London', time: night),
          blur: highContrast,
          highContrast: highContrast,
        ),
      );
      final ink = tester.widget<Text>(find.text('London')).style!.color!;
      expect(tint(tester)!.a, 1);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(
        (ink.computeLuminance() + .05) /
            (tint(tester)!.computeLuminance() + .05),
        greaterThan(7),
      );
    }
  });

  testWidgets(
    'large type stacks the clock, and period labels remain localized',
    (tester) async {
      await tester.pumpWidget(
        _host(
          OneUiWorldClockCard(
            city: '서울',
            time: night,
            dayPeriod: '오후',
            difference: '현지 시간대',
            temperature: '15°',
          ),
          fullDay: false,
          width: 230,
          scale: 1.8,
        ),
      );
      expect(
        tester.getTopLeft(find.text('오후 6:00')).dy,
        greaterThan(tester.getBottomLeft(find.text('현지 시간대')).dy),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the converter can mark the previous day and the local city', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        OneUiWorldClockCard.converter(
          city: 'Local time',
          time: night,
          isLocal: true,
          relativeDay: 'Previous day',
        ),
        fullDay: false,
      ),
    );
    expect(find.text('6:00 PM'), findsOneWidget);
    expect(find.text('Previous day'), findsOneWidget);
    final cityStyle = tester.widget<Text>(find.text('Local time')).style!;
    expect(cityStyle.fontSize, 17);
    expect(cityStyle.fontWeight, FontWeight.w600);
    final marker = find.byType(OneUiIcon);
    expect(tester.widget<OneUiIcon>(marker).icon, OneUiIcons.locationOutline);
    expect(tester.getSize(marker), const Size.square(20));
    expect(tester.widget<OneUiIcon>(marker).color, const Color(0xFFFCFCFF));
    expect(
      tester.widget<Text>(find.text('6:00 PM')).style!.fontWeight,
      FontWeight.w600,
    );
    await tester.pumpWidget(
      _host(
        OneUiClockReadout(
          time: DateTime.utc(2026, 12, 12, 0, 3, 9),
          seconds: true,
        ),
        fullDay: false,
      ),
    );
    expect(find.text('12:03:09 AM'), findsOneWidget);
  });
}
