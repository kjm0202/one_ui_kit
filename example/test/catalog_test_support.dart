import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';
import 'package:one_ui_kit_example/gallery_l10n.dart';
import 'package:one_ui_kit_example/gallery_page.dart';
import 'package:one_ui_kit_example/main.dart';

Finder keyed(String id) => find.byKey(ValueKey(id));

Future<void> launch(
  WidgetTester tester, {
  Size size = const Size(360, 780),
  String? route,
  GalleryLanguage language = GalleryLanguage.system,
  Locale locale = const Locale('en', 'US'),
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  tester.platformDispatcher.localeTestValue = locale;
  tester.platformDispatcher.localesTestValue = [locale];
  addTearDown(tester.platformDispatcher.clearLocaleTestValue);
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    OneUiGalleryApp(initialLanguage: language, initialRoute: route),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Future<void> tap(WidgetTester tester, Finder target) async {
  if (target.hitTestable().evaluate().isEmpty && target.evaluate().isNotEmpty) {
    await Scrollable.ensureVisible(tester.element(target), alignment: .3);
    await tester.pumpAndSettle();
  }
  await tester.tap(target);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Future<void> revealRelatedApp(WidgetTester tester, String slug) async {
  await tester.scrollUntilVisible(
    keyed('related-$slug'),
    280,
    scrollable: find
        .ancestor(
          of: find.byType(OneUiSliverAppBar),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

Future<void> openTab(
  WidgetTester tester,
  String label, {
  bool korean = false,
}) => tap(
  tester,
  find.byWidgetPredicate(
    (w) =>
        w is OneUiTappable &&
        w.semanticsLabel == (korean ? '$label 열기' : 'Open $label'),
  ),
);

Future<void> back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

// Exercise a deep link over the current detail without switching tabs.
Future<void> pushPreviewSettings(WidgetTester tester) async {
  openGalleryRoute(
    tester.element(find.byType(GalleryPage)),
    '/preview-settings',
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  expect(
    ModalRoute.settingsOf(tester.element(find.byType(GalleryPage)))?.name,
    '/preview-settings',
  );
}

String code(WidgetTester tester) =>
    tester.widget<Text>(keyed('sample-code')).data!;
