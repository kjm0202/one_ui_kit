import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

void _setView(WidgetTester tester, Size size, [double dpr = 1]) {
  tester.view.devicePixelRatio = dpr;
  tester.view.physicalSize = size * dpr;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets(
    'scaffold combines rotation cutout and keyboard while preserving gestures',
    (tester) async {
      _setView(tester, const Size(360, 780), 3);
      tester.view.padding = const FakeViewPadding(top: 72, bottom: 60);
      tester.view.viewPadding = const FakeViewPadding(top: 72, bottom: 60);
      tester.view.systemGestureInsets = const FakeViewPadding(
        left: 54,
        right: 54,
        bottom: 66,
      );
      late BuildContext body;
      late OneUiScaffoldGeometry geometry;
      await tester.pumpWidget(
        OneUiApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: OneUiScaffold(
              appBar: const SizedBox(key: ValueKey('top'), height: 44),
              bottomNavigationBar: const SizedBox(
                key: ValueKey('nav'),
                height: 56,
              ),
              navigationRail: const SizedBox(key: ValueKey('rail'), width: 80),
              floatingToolbar: const SizedBox(
                key: ValueKey('toolbar'),
                width: 100,
                height: 36,
              ),
              body: Builder(
                builder: (context) {
                  body = context;
                  geometry = OneUiScaffold.maybeOf(context)!;
                  return const Align(
                    alignment: AlignmentDirectional.topStart,
                    child: OneUiContainer(
                      key: ValueKey('container'),
                      useBlur: true,
                      width: 100,
                      height: 40,
                      padding: EdgeInsets.zero,
                      child: SizedBox.shrink(),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(const ValueKey('nav'))).bottom, 760);
      expect(geometry.bottomInset.value, 128);
      expect(
        MediaQuery.systemGestureInsetsOf(body),
        const EdgeInsets.fromLTRB(18, 0, 18, 22),
      );
      tester.view.physicalSize = const Size(2340, 1080);
      tester.view.padding = const FakeViewPadding(left: 117, top: 36);
      tester.view.viewPadding = const FakeViewPadding(
        left: 117,
        top: 36,
        bottom: 60,
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 600);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('nav')), findsNothing);
      expect(
        tester.getRect(find.byKey(const ValueKey('rail'))),
        const Rect.fromLTWH(700, 12, 80, 148),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('container'))).topRight,
        const Offset(700, 56),
      );
      expect(tester.getRect(find.byKey(const ValueKey('toolbar'))).bottom, 144);
      expect(MediaQuery.viewInsetsOf(body).bottom, 0);
      expect(
        MediaQuery.systemGestureInsetsOf(body),
        const EdgeInsets.fromLTRB(18, 0, 18, 22),
      );
      expect(geometry.bottomInset.value, 252);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'enlarged scaffold header has no overflow on rotation with keyboard',
    (tester) async {
      _setView(tester, const Size(360, 780), 3);
      tester.view.padding = const FakeViewPadding(top: 72, bottom: 60);
      var resets = 0;
      await tester.pumpWidget(
        OneUiApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: OneUiScaffold(
            appBar: OneUiEnlargedHeader(
              titleWidget: const Text('Display settings'),
              subtitleWidget: const Text(
                'Change the brightness and size of text',
              ),
              action: OneUiTappable(
                onTap: () => resets++,
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('Reset'),
                ),
              ),
            ),
            body: const SizedBox.shrink(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final title = find.text('Display settings');
      final reset = find.text('Reset');
      final portraitTitle = tester.getRect(title);
      expect(reset.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      tester.view.physicalSize = const Size(2340, 1080);
      tester.view.padding = const FakeViewPadding(left: 117, top: 36);
      tester.view.viewInsets = const FakeViewPadding(bottom: 690);
      await tester.pump();
      expect(tester.takeException(), isNull);
      final header = find.byType(OneUiEnlargedHeader);
      await tester.drag(header, const Offset(0, -240));
      await tester.pumpAndSettle();
      await tester.tap(reset.hitTestable());
      expect(resets, 1);

      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.padding = const FakeViewPadding(top: 72, bottom: 60);
      tester.view.viewInsets = const FakeViewPadding();
      await tester.pumpAndSettle();
      expect(tester.getRect(title), portraitTitle);
    },
  );

  testWidgets('section header keeps a trailing control in a narrow window', (
    tester,
  ) async {
    _setView(tester, const Size(360, 780));
    await tester.pumpWidget(
      OneUiApp(
        home: OneUiScaffold(
          body: ListView(
            children: const [
              OneUiSectionHeader(
                title: 'Network',
                trailing: SizedBox(
                  key: ValueKey('trailing'),
                  width: 176,
                  child: Text('More connection settings'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final title = find.text('Network');
    final trailing = find.byKey(const ValueKey('trailing'));
    final wide = tester.getRect(trailing);
    expect(wide.width, 176);
    expect(wide.center.dy, tester.getCenter(title).dy);
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(168, 540);
    await tester.pump();
    expect(
      tester.getRect(trailing).top,
      greaterThan(tester.getRect(title).bottom),
    );
    expect(trailing.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('theme background supports contrasting system bar glyphs', (
    tester,
  ) async {
    _setView(tester, const Size(360, 780));
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
    tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 20);
    const background = Color(0xFF111111);
    final light = OneUiThemeData.light();
    await tester.pumpWidget(
      OneUiApp(
        themeMode: OneUiThemeMode.light,
        theme: light.copyWith(
          colorScheme: light.colorScheme.copyWith(background: background),
        ),
        home: const OneUiScaffold(body: SizedBox.expand()),
      ),
    );
    await tester.pumpAndSettle();
    final layer = tester.binding.renderViews.single.debugLayer!;
    final top = layer.find<SystemUiOverlayStyle>(const Offset(180, 12));
    final bottom = layer.find<SystemUiOverlayStyle>(const Offset(180, 770));
    expect(top?.statusBarIconBrightness, Brightness.light);
    expect(bottom?.systemNavigationBarIconBrightness, Brightness.light);
    const custom = SystemUiOverlayStyle(
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarIconBrightness: Brightness.dark,
    );
    await tester.pumpWidget(
      OneUiApp(
        themeMode: OneUiThemeMode.light,
        theme: light.copyWith(
          colorScheme: light.colorScheme.copyWith(background: background),
        ),
        home: const AnnotatedRegion<SystemUiOverlayStyle>(
          value: custom,
          child: OneUiScaffold(body: SizedBox.expand()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final overridden = tester.binding.renderViews.single.debugLayer!;
    expect(
      overridden.find<SystemUiOverlayStyle>(const Offset(180, 12)),
      custom,
    );
    expect(
      overridden.find<SystemUiOverlayStyle>(const Offset(180, 770)),
      custom,
    );
  });
}
