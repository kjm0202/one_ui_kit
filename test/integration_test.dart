import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _destinations = [
  OneUiNavigationDestination(icon: OneUiIcons.home, label: 'Home'),
  OneUiNavigationDestination(icon: OneUiIcons.search, label: 'Explore'),
];
const _railItems = [
  OneUiNavigationRailItem(icon: OneUiIcons.home, label: 'Home'),
  OneUiNavigationRailItem(icon: OneUiIcons.search, label: 'Explore'),
];

void _window(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _icon(OneUiIconData icon) => find.byWidgetPredicate(
  (widget) => widget is OneUiIcon && widget.icon == icon,
);

void main() {
  testWidgets(
    'settings: theme, independent row controls, collapse, tabs, FAB and back',
    (tester) async {
      _window(tester, const Size(400, 800));
      var dark = false;
      var wifi = false;
      var volume = .25;
      var selected = 0;
      var fabTaps = 0;
      var rowTaps = 0;
      var headerTaps = 0;
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, rebuildApp) => OneUiApp(
            themeMode: dark ? OneUiThemeMode.dark : OneUiThemeMode.light,
            home: StatefulBuilder(
              builder: (context, rebuildPage) => OneUiScaffold(
                body: selected == 0
                    ? CustomScrollView(
                        controller: scroll,
                        slivers: [
                          OneUiSliverAppBar(
                            title: 'Settings',
                            actions: [
                              OneUiIconButton(
                                icon: OneUiIcons.search,
                                onPressed: () => headerTaps++,
                              ),
                              OneUiIconButton(
                                icon: OneUiIcons.menu,
                                onPressed: () => headerTaps++,
                              ),
                            ],
                          ),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: OneUiCardGroup(
                                children: [
                                  OneUiListTile(
                                    title: 'Wi-Fi',
                                    onTap: () => rowTaps++,
                                    showVerticalDivider: true,
                                    trailing: OneUiSwitch(
                                      value: wifi,
                                      onChanged: (value) =>
                                          rebuildPage(() => wifi = value),
                                    ),
                                  ),
                                  OneUiListTile(
                                    title: 'Dark appearance',
                                    onTap: () => rebuildApp(() => dark = !dark),
                                  ),
                                  OneUiListTile(
                                    title: 'Volume',
                                    subtitleWidget: OneUiSlider(
                                      value: volume,
                                      onChanged: (value) =>
                                          rebuildPage(() => volume = value),
                                    ),
                                  ),
                                  OneUiListTile(
                                    title: 'Network details',
                                    onTap: () {
                                      Navigator.of(context).push(
                                        OneUiPageRoute<void>(
                                          builder: (_) => const OneUiScaffold(
                                            appBar: OneUiTopAppBar(
                                              title: 'Network',
                                            ),
                                            body: Center(
                                              child: Text(
                                                'Network detail page',
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SliverToBoxAdapter(
                            child: SizedBox(height: 1000),
                          ),
                        ],
                      )
                    : const Center(child: Text('Explore page')),
                bottomNavigationBar: OneUiNavigationBar(
                  destinations: _destinations,
                  selectedIndex: selected,
                  onDestinationSelected: (index) =>
                      rebuildPage(() => selected = index),
                  fabIcon: OneUiIcons.add,
                  onFabPressed: () => fabTaps++,
                  fabSemanticLabel: 'Create',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final header = find.byType(OneUiSliverAppBar);
      final headerBox = find
          .descendant(of: header, matching: find.byType(SizedBox))
          .first;
      final glass = find.descendant(
        of: header,
        matching: find.byType(OneUiBlurSurface),
      );
      expect(
        tester.getSize(headerBox).height,
        OneUiSpacing.enlargedHeaderHeight,
      );
      expect(glass, findsNothing);
      expect(find.byType(OneUiVerticalDivider), findsOneWidget);
      expect(
        OneUiTheme.of(tester.element(find.byType(OneUiCardGroup))).isDark,
        isFalse,
      );
      await _tap(tester, find.byType(OneUiSwitch));
      expect(wifi, isTrue);
      expect(rowTaps, 0);
      await _tap(tester, find.text('Wi-Fi'));
      expect(rowTaps, 1);
      await _tap(tester, find.text('Dark appearance'));
      expect(
        OneUiTheme.of(tester.element(find.byType(OneUiCardGroup))).isDark,
        isTrue,
      );
      await _tap(tester, find.text('Dark appearance'));
      expect(
        OneUiTheme.of(tester.element(find.byType(OneUiCardGroup))).isDark,
        isFalse,
      );
      final slider = tester.getRect(find.byType(OneUiSlider));
      await tester.tapAt(
        Offset(slider.left + slider.width * .8, slider.center.dy),
      );
      await tester.pumpAndSettle();
      expect(volume, greaterThan(.65));
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -350));
      await tester.pumpAndSettle();
      expect(
        scroll.offset,
        greaterThan(
          OneUiSpacing.enlargedHeaderHeight - OneUiSpacing.topBarHeight,
        ),
      );
      expect(
        tester.getSize(headerBox).height,
        closeTo(OneUiSpacing.topBarHeight, 1),
      );
      expect(glass, findsOneWidget);
      await _tap(
        tester,
        find.descendant(of: header, matching: _icon(OneUiIcons.menu)),
      );
      expect(headerTaps, 1);
      await _tap(tester, find.text('Explore'));
      expect(find.text('Explore page'), findsOneWidget);
      expect(
        tester
            .widget<OneUiNavigationBar>(find.byType(OneUiNavigationBar))
            .selectedIndex,
        1,
      );
      await _tap(tester, _icon(OneUiIcons.add));
      expect(fabTaps, 1);
      await _tap(tester, find.text('Home'));
      expect(find.byType(OneUiCardGroup), findsOneWidget);
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      expect(
        tester.widget<OneUiSwitch>(find.byType(OneUiSwitch)).value,
        isTrue,
      );
      expect(
        tester.widget<OneUiSlider>(find.byType(OneUiSlider)).value,
        volume,
      );
      await tester.ensureVisible(find.text('Network details'));
      await _tap(tester, find.text('Network details'));
      expect(find.text('Network detail page'), findsOneWidget);
      expect(
        ModalRoute.of(tester.element(find.text('Network detail page'))),
        isA<OneUiPageRoute<void>>(),
      );
      await _tap(tester, _icon(OneUiIcons.back));
      expect(find.text('Network detail page'), findsNothing);
      expect(find.byType(OneUiSliverAppBar), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'scaffold overlay actions return selections and toast follows bottom geometry',
    (tester) async {
      _window(tester, const Size(400, 800));
      final results = <Object?>[];
      final anchor = GlobalKey();
      late OneUiToastHandle toast;
      late OneUiScaffoldGeometry geometry;
      var bottomHeight = 64.0;
      late StateSetter resize;
      await tester.pumpWidget(
        OneUiApp(
          themeMode: OneUiThemeMode.dark,
          home: StatefulBuilder(
            builder: (_, setState) {
              resize = setState;
              return OneUiScaffold(
                bottomNavigationBar: SizedBox(
                  height: bottomHeight,
                  child: OneUiNavigationBar(
                    destinations: _destinations,
                    selectedIndex: 0,
                    onDestinationSelected: (_) {},
                  ),
                ),
                body: Builder(
                  builder: (context) {
                    geometry = OneUiScaffold.maybeOf(context)!;
                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        OneUiButton(
                          label: 'Open dialog',
                          onPressed: () async {
                            results.add(
                              await showOneUiDialog<String>(
                                context: context,
                                builder: (dialogContext) => OneUiDialog(
                                  title: 'Confirm settings',
                                  actions: [
                                    OneUiDialogAction(
                                      label: 'Confirm',
                                      onPressed: () =>
                                          Navigator.of(dialogContext)
                                              .pop('confirmed'),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        OneUiButton(
                          label: 'Open selection',
                          onPressed: () async {
                            results.add(
                              await showOneUiSelectionDialog<int>(
                                context: context,
                                title: 'Choose profile',
                                selectedValue: 1,
                                options: const [
                                  OneUiSelectionOption(
                                    value: 1,
                                    label: 'Normal',
                                  ),
                                  OneUiSelectionOption(
                                    value: 2,
                                    label: 'Silent',
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        OneUiButton(
                          label: 'Open sheet',
                          onPressed: () async {
                            results.add(
                              await showOneUiBottomSheet<String>(
                                context: context,
                                builder: (sheetContext) => OneUiBottomSheet(
                                  title: 'Sheet settings',
                                  child: OneUiButton(
                                    label: 'Save sheet',
                                    onPressed: () =>
                                        Navigator.of(sheetContext).pop('saved'),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        OneUiButton(
                          key: anchor,
                          label: 'Open dropdown',
                          onPressed: () async {
                            final box =
                                anchor.currentContext!.findRenderObject()!
                                    as RenderBox;
                            final overlay =
                                Navigator.of(context).overlay!.context
                                        .findRenderObject()!
                                    as RenderBox;
                            final rect =
                                box.localToGlobal(
                                  Offset.zero,
                                  ancestor: overlay,
                                ) &
                                box.size;
                            results.add(
                              await showOneUiDropdownMenu<String>(
                                context: context,
                                position: RelativeRect.fromSize(
                                  rect,
                                  overlay.size,
                                ),
                                items: const [
                                  OneUiMenuItem(
                                    value: 'rename',
                                    label: 'Rename',
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        OneUiButton(
                          label: 'Open popout',
                          onPressed: () async {
                            results.add(
                              await showOneUiPopoutMenu<String>(
                                context: context,
                                gridItems: const [
                                  OneUiMenuItem(
                                    value: 'share',
                                    label: 'Share',
                                    icon: OneUiIcons.add,
                                  ),
                                ],
                                listItems: const [
                                  OneUiMenuItem(
                                    value: 'history',
                                    label: 'History',
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        OneUiButton(
                          label: 'Open color',
                          onPressed: () async {
                            results.add(
                              await showOneUiColorPicker(
                                context: context,
                                initialColor: const Color(0xFF3396FF),
                                recentColors: const [Color(0xFFFF0000)],
                              ),
                            );
                          },
                        ),
                        OneUiButton(
                          label: 'Open time',
                          onPressed: () async {
                            results.add(
                              await showOneUiTimePicker(
                                context: context,
                                initialTime: const OneUiTimeOfDay(
                                  hour: 9,
                                  minute: 17,
                                ),
                                minuteInterval: 15,
                                title: 'Choose time',
                              ),
                            );
                          },
                        ),
                        OneUiButton(
                          label: 'Show feedback',
                          onPressed: () {
                            toast = showOneUiToast(
                              context: context,
                              message: 'Settings saved',
                              duration: const Duration(seconds: 3),
                            );
                          },
                        ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Open dialog'));
      expect(
        OneUiTheme.of(tester.element(find.byType(OneUiDialog))).isDark,
        isTrue,
      );
      await _tap(tester, find.text('Confirm'));
      expect(results.last, 'confirmed');
      expect(find.byType(OneUiDialog), findsNothing);
      await _tap(tester, find.text('Open selection'));
      await _tap(tester, find.text('Silent'));
      expect(results.last, 2);
      expect(find.byType(OneUiSelectionDialog<int>), findsNothing);
      await _tap(tester, find.text('Open sheet'));
      await _tap(tester, find.text('Save sheet'));
      expect(results.last, 'saved');
      expect(find.byType(OneUiBottomSheet), findsNothing);
      await _tap(tester, find.text('Open dropdown'));
      await _tap(tester, find.text('Rename'));
      expect(results.last, 'rename');
      await _tap(tester, find.text('Open popout'));
      await _tap(tester, find.text('Share'));
      expect(results.last, 'share');
      await _tap(tester, find.text('Open color'));
      await _tap(tester, find.byKey(const ValueKey('one-ui-recent-0')));
      await _tap(tester, find.text('Apply'));
      expect(results.last, const Color(0xFFFF0000));
      await _tap(tester, find.text('Open time'));
      await _tap(tester, find.text('pm'));
      await _tap(tester, find.text('Done'));
      expect(results.last, const OneUiTimeOfDay(hour: 21, minute: 15));
      await _tap(tester, find.text('Open time'));
      await _tap(tester, find.text('Cancel'));
      expect(results.last, isNull);
      expect(results, hasLength(8));
      await tester.tap(find.text('Show feedback'));
      await tester.pump();
      final toastFinder = find.byType(OneUiToast);
      expect(find.text('Settings saved'), findsOneWidget);
      expect(geometry.bottomInset.value, 64);
      expect(
        tester.getRect(toastFinder).bottom,
        closeTo(800 - geometry.bottomInset.value - 16, .1),
      );
      resize(() => bottomHeight = 100);
      await tester.pump();
      await tester.pump();
      expect(geometry.bottomInset.value, 100);
      expect(tester.getRect(toastFinder).bottom, closeTo(684, .1));
      await tester.pump(const Duration(milliseconds: 3100));
      await tester.pump();
      expect(toast.isDismissed, isTrue);
      expect(toastFinder, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'responsive shell preserves selection and transparent portrait rail overlays body',
    (tester) async {
      _window(tester, const Size(400, 800));
      var selected = 0;
      var expanded = false;
      var bodyTaps = 0;
      const bodyKey = ValueKey('responsive body');
      await tester.pumpWidget(
        OneUiApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              final compact = OneUiBreakpoints.isCompact(context);
              final body = GestureDetector(
                key: bodyKey,
                behavior: HitTestBehavior.opaque,
                onTap: () => bodyTaps++,
                child: Center(child: Text('Page $selected')),
              );
              return OneUiScaffold(
                bottomNavigationBar: compact
                    ? OneUiNavigationBar(
                        destinations: _destinations,
                        selectedIndex: selected,
                        onDestinationSelected: (index) =>
                            setState(() => selected = index),
                      )
                    : null,
                body: compact
                    ? body
                    : OneUiNavigationRailLayout(
                        rail: OneUiNavigationRail(
                          items: _railItems,
                          selectedIndex: selected,
                          onItemSelected: (index) =>
                              setState(() => selected = index),
                          expanded: expanded,
                          onExpandedChanged: (value) =>
                              setState(() => expanded = value),
                          design: OneUiNavigationRailDesign.transparent,
                        ),
                        body: body,
                      ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(OneUiNavigationBar), findsOneWidget);
      expect(find.byType(OneUiNavigationRail), findsNothing);
      await _tap(tester, find.text('Explore'));
      expect(find.text('Page 1'), findsOneWidget);
      tester.view.physicalSize = const Size(1000, 700);
      await tester.pumpAndSettle();
      expect(find.byType(OneUiNavigationBar), findsNothing);
      expect(find.byType(OneUiNavigationRail), findsOneWidget);
      expect(
        tester
            .widget<OneUiNavigationRail>(find.byType(OneUiNavigationRail))
            .selectedIndex,
        1,
      );
      final bodyFinder = find.byKey(bodyKey);
      final landscape = tester.getRect(bodyFinder);
      expect(landscape.left, 88);
      await _tap(tester, _icon(OneUiIcons.menu));
      expect(tester.getRect(bodyFinder).left, 361);
      await _tap(tester, find.text('Home'));
      expect(find.text('Page 0'), findsOneWidget);
      await _tap(tester, _icon(OneUiIcons.menu));
      tester.view.physicalSize = const Size(900, 1200);
      await tester.pumpAndSettle();
      final portrait = tester.getRect(bodyFinder);
      expect(portrait.left, 88);
      await _tap(tester, _icon(OneUiIcons.menu));
      expect(tester.getRect(bodyFinder), portrait);
      expect(tester.getSize(find.byType(OneUiNavigationRail)).width, 361);
      await tester.tapAt(Offset(portrait.right - 20, portrait.center.dy));
      await tester.pumpAndSettle();
      expect(expanded, isFalse);
      expect(bodyTaps, 0);
      await tester.tapAt(Offset(portrait.right - 20, portrait.center.dy));
      await tester.pumpAndSettle();
      expect(bodyTaps, 1);
      tester.view.physicalSize = const Size(400, 800);
      await tester.pumpAndSettle();
      expect(find.byType(OneUiNavigationBar), findsOneWidget);
      expect(
        tester
            .widget<OneUiNavigationBar>(find.byType(OneUiNavigationBar))
            .selectedIndex,
        0,
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets('standalone widgets use $brightness without app or theme', (
      tester,
    ) async {
      _window(tester, const Size(400, 900));
      var enabled = false;
      var value = .25;
      var chosen = false;
      var pressed = 0;
      final search = TextEditingController();
      final text = TextEditingController();
      addTearDown(search.dispose);
      addTearDown(text.dispose);
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: const Size(400, 900),
            platformBrightness: brightness,
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: StatefulBuilder(
              builder: (_, setState) => Center(
                child: SizedBox(
                  width: 360,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OneUiCardGroup(
                        children: [
                          OneUiListTile(
                            title: 'Enable',
                            trailing: OneUiSwitch(
                              value: enabled,
                              onChanged: (v) => setState(() => enabled = v),
                            ),
                          ),
                          OneUiSlider(
                            value: value,
                            onChanged: (v) => setState(() => value = v),
                          ),
                        ],
                      ),
                      OneUiButton(label: 'Run', onPressed: () => pressed++),
                      OneUiSearchBar(controller: search),
                      OneUiTextField(label: 'Name', controller: text),
                      OneUiChip(
                        label: 'Filter',
                        selected: chosen,
                        onSelected: (v) => setState(() => chosen = v),
                      ),
                      OneUiCircularProgressIndicator(
                        value: value,
                        semanticsLabel: 'Progress',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(OneUiApp), findsNothing);
      expect(find.byType(OneUiTheme), findsNothing);
      final context = tester.element(find.byType(OneUiCardGroup));
      expect(OneUiTheme.of(context).colorScheme.brightness, brightness);
      final color = brightness == Brightness.dark
          ? OneUiColors.darkContainerBackground
          : OneUiColors.lightContainerBackground;
      expect(
        tester
            .widgetList<Container>(
              find.descendant(
                of: find.byType(OneUiCardGroup),
                matching: find.byType(Container),
              ),
            )
            .any(
              (container) =>
                  (container.decoration is ShapeDecoration &&
                  (container.decoration! as ShapeDecoration).color == color),
            ),
        isTrue,
      );
      await _tap(tester, find.byType(OneUiSwitch));
      expect(enabled, isTrue);
      await _tap(tester, find.byType(OneUiButton));
      expect(pressed, 1);
      await _tap(tester, find.byType(OneUiChip));
      expect(chosen, isTrue);
      final slider = tester.getRect(find.byType(OneUiSlider));
      await tester.tapAt(slider.center);
      await tester.pumpAndSettle();
      expect(value, closeTo(.5, .02));
      expect(
        tester
            .widget<OneUiCircularProgressIndicator>(
              find.byType(OneUiCircularProgressIndicator),
            )
            .value,
        value,
      );
      // The plain host deliberately has no Navigator/Overlay. Verify the
      // editable widgets render and react to externally supplied controllers.
      expect(find.byType(EditableText), findsNWidgets(2));
      search.text = 'Galaxy';
      text.text = 'Samsung';
      await tester.pump();
      expect(find.text('Galaxy'), findsOneWidget);
      expect(find.text('Samsung'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
