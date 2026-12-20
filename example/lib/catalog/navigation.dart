import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../gallery_l10n.dart';
import 'controls.dart';
import 'registry.dart';
import 'sample_panel.dart';

class NavigationExamples extends StatefulWidget {
  const NavigationExamples(this.sample, {super.key});
  final Sample sample;
  @override
  State<NavigationExamples> createState() => _NavigationExamplesState();
}

class _NavigationExamplesState extends State<NavigationExamples> {
  int index = 0;
  bool icons = true, clock = false, labels = true;
  bool legacy = false, expanded = false, transparent = false;
  OneUiNavigationBarStyle barStyle = OneUiNavigationBarStyle.appTabs;
  OneUiTopNavDesign design = OneUiTopNavDesign.pill;

  void select(int v) {
    if (index != v) setState(() => index = v);
  }

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    final style = l.t('Style', '스타일');
    final tabs = [
      l.t('Photos', '사진'),
      l.t('Albums', '앨범'),
      l.t('Stories', '스토리'),
    ];
    switch (widget.sample) {
      case Sample.navigation:
        return _bottom(l);
      case Sample.tabs:
        final names = tabs.take(2).toList();
        return SamplePanel(
          api: widget.sample.api,
          preview: OneUiConnectedTab(
            tabs: names,
            icons: icons ? const [OneUiIcons.image, OneUiIcons.grid] : null,
            selectedIndex: index,
            onSelected: select,
          ),
          options: [
            ToggleControl(
              l.t('Show icons', '아이콘 표시'),
              icons,
              (v) => setState(() => icons = v),
            ),
          ],
          code:
              '''OneUiConnectedTab(
  tabs: ${jsonEncodeLabels(names)},${icons ? '\n  icons: const [OneUiIcons.image, OneUiIcons.grid],' : ''}
  selectedIndex: $index,
  onSelected: (index) {},
)''',
        );
      case Sample.topNavigation:
        return SamplePanel(
          api: widget.sample.api,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          preview: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              OneUiTopNavBar(
                tabs: tabs,
                design: design,
                selectedIndex: index,
                onSelected: select,
              ),
              SizedBox(
                height: 90,
                child: OneUiTabView(
                  selectedIndex: index,
                  onSelected: select,
                  children: [
                    for (final title in tabs) Center(child: Text(title)),
                  ],
                ),
              ),
            ],
          ),
          options: [
            ChoiceControl(
              label: style,
              values: OneUiTopNavDesign.values,
              value: design,
              name: (v) => [
                l.t('Pill', '필'),
                l.t('Underline', '밑줄'),
                l.t('Category', '분류'),
              ][v.index],
              onChanged: (v) => setState(() => design = v),
            ),
          ],
          code:
              '''Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    OneUiTopNavBar(
      tabs: ${jsonEncodeLabels(tabs)},
      design: OneUiTopNavDesign.${design.name},
      selectedIndex: $index,
      onSelected: (index) {},
    ),
    SizedBox(
      height: 90,
      child: OneUiTabView(
        selectedIndex: $index,
        onSelected: (index) {},
        children: [
          for (final title in ${jsonEncodeLabels(tabs)})
            Center(child: Text(title)),
        ],
      ),
    ),
  ],
)''',
        );
      case Sample.slide:
        final names = [l.t('Day', '일간'), l.t('Week', '주간'), l.t('Month', '월간')];
        final navStyle = legacy
            ? OneUiSlideNavStyle.legacy
            : OneUiSlideNavStyle.modern;
        return SamplePanel(
          api: widget.sample.api,
          preview: OneUiSlideNav(
            items: [for (final name in names) OneUiSlideNavItem(label: name)],
            style: navStyle,
            selectedIndex: index,
            onSelected: select,
          ),
          options: [
            ToggleControl(
              l.t('Legacy style', '레거시 스타일'),
              legacy,
              (v) => setState(() => legacy = v),
            ),
          ],
          code:
              '''OneUiSlideNav(
  items: [
    for (final name in ${jsonEncodeLabels(names)})
      OneUiSlideNavItem(label: name),
  ],
  style: OneUiSlideNavStyle.${navStyle.name},
  selectedIndex: $index,
  onSelected: (index) {},
)''',
        );
      case Sample.rail:
        return _rail(l);
      case Sample.drawer:
        return _drawer(l);
      case Sample.carousel:
        final modes = [
          l.t('Portrait', '인물'),
          l.t('Photo', '사진'),
          l.t('Video', '동영상'),
          l.t('More', '더보기'),
        ];
        return SamplePanel(
          api: widget.sample.api,
          preview: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              OneUiCarouselNav(
                items: modes,
                selectedIndex: index,
                onSelected: select,
              ),
              const SizedBox(height: 14),
              OneUiPageIndicator(
                count: modes.length,
                currentIndex: index,
                onDotTapped: select,
              ),
            ],
          ),
          code:
              '''Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    OneUiCarouselNav(
      items: ${jsonEncodeLabels(modes)},
      selectedIndex: $index,
      onSelected: (index) {},
    ),
    OneUiPageIndicator(
      count: ${modes.length},
      currentIndex: $index,
      onDotTapped: (index) {},
    ),
  ],
)''',
        );
      default:
        throw ArgumentError.value(widget.sample);
    }
  }

  Widget _bottom(GalleryL10n l) {
    final items = clock
        ? [
            (
              l.t('Alarm', '알람'),
              'alarm',
              OneUiAppTabIcons.alarm,
              OneUiAppTabIcons.alarmSelected,
            ),
            (
              l.t('World clock', '세계시각'),
              'worldClock',
              OneUiAppTabIcons.worldClock,
              OneUiAppTabIcons.worldClockSelected,
            ),
            (
              l.t('Stopwatch', '스톱워치'),
              'stopwatch',
              OneUiAppTabIcons.stopwatch,
              OneUiAppTabIcons.stopwatchSelected,
            ),
            (
              l.t('Timer', '타이머'),
              'timer',
              OneUiAppTabIcons.timer,
              OneUiAppTabIcons.timerSelected,
            ),
          ]
        : [
            (
              l.t('Keypad', '키패드'),
              'keypad',
              OneUiAppTabIcons.keypad,
              OneUiAppTabIcons.keypadSelected,
            ),
            (
              l.t('Recents', '최근기록'),
              'recents',
              OneUiAppTabIcons.recents,
              OneUiAppTabIcons.recentsSelected,
            ),
            (
              l.t('Contacts', '연락처'),
              'contacts',
              OneUiAppTabIcons.contacts,
              OneUiAppTabIcons.contactsSelected,
            ),
          ];
    return SamplePanel(
      api: widget.sample.api,
      padding: const EdgeInsets.symmetric(vertical: 12),
      preview: OneUiNavigationBar(
        style: barStyle,
        showLabels: labels,
        destinations: [
          for (final (title, _, icon, selected) in items)
            OneUiNavigationDestination(
              label: title,
              icon: icon,
              selectedIcon: selected,
            ),
        ],
        selectedIndex: index,
        onDestinationSelected: select,
      ),
      options: [
        ChoiceControl(
          label: l.t('Style', '스타일'),
          values: OneUiNavigationBarStyle.values,
          value: barStyle,
          name: (v) => [
            l.t('Floating', '플로팅'),
            l.t('Legacy', '레거시'),
            l.t('App tabs', '앱 탭'),
          ][v.index],
          onChanged: (v) => setState(() => barStyle = v),
        ),
        ToggleControl(
          l.t('Clock tabs', '시계 탭'),
          clock,
          (v) => setState(() {
            clock = v;
            index = 0;
            labels = !clock;
          }),
        ),
        ToggleControl(
          l.t('Show labels', '라벨 표시'),
          labels,
          (v) => setState(() => labels = v),
        ),
      ],
      code:
          '''OneUiNavigationBar(
  style: OneUiNavigationBarStyle.${barStyle.name},
  showLabels: $labels,
  destinations: [
${items.map((e) => '''    OneUiNavigationDestination(
      label: ${literal(e.$1)},
      icon: OneUiAppTabIcons.${e.$2},
      selectedIcon: OneUiAppTabIcons.${e.$2}Selected,
    ),''').join('\n')}
  ],
  selectedIndex: $index,
  onDestinationSelected: (index) {},
)''',
    );
  }

  Widget _rail(GalleryL10n l) {
    final items = [
      OneUiNavigationRailItem(icon: OneUiIcons.home, label: l.t('Home', '홈')),
      OneUiNavigationRailItem(
        icon: OneUiIcons.star,
        label: l.t('Favorites', '즐겨찾기'),
      ),
    ];
    final style = legacy
        ? OneUiNavigationRailStyle.legacy
        : OneUiNavigationRailStyle.modern;
    final design = transparent
        ? OneUiNavigationRailDesign.transparent
        : OneUiNavigationRailDesign.solid;
    return SamplePanel(
      api: widget.sample.api,
      padding: EdgeInsets.zero,
      preview: SizedBox(
        height: 300,
        child: ClipRect(
          child: OneUiNavigationRailLayout(
            isPortrait: true,
            rail: OneUiNavigationRail(
              items: items,
              selectedIndex: index,
              onItemSelected: select,
              style: style,
              design: design,
              expanded: expanded,
              expandedWidth: 180,
              onExpandedChanged: (v) => setState(() => expanded = v),
            ),
            body: Center(
              child: Text(items[index].label, textAlign: TextAlign.center),
            ),
          ),
        ),
      ),
      options: [
        ToggleControl(
          l.t('Legacy rail', '레거시 레일'),
          legacy,
          (v) => setState(() => legacy = v),
        ),
        ToggleControl(
          l.t('Transparent rail', '투명 레일'),
          transparent,
          (v) => setState(() => transparent = v),
        ),
        ToggleControl(
          l.t('Expanded rail', '레일 펼치기'),
          expanded,
          (v) => setState(() => expanded = v),
        ),
      ],
      code:
          '''OneUiNavigationRailLayout(
  isPortrait: true,
  rail: OneUiNavigationRail(
    items: [
${items.map((i) => '      OneUiNavigationRailItem(icon: OneUiIcons.${i.icon.name}, label: ${literal(i.label)}),').join('\n')}
    ],
    selectedIndex: $index,
    onItemSelected: (index) {},
    style: OneUiNavigationRailStyle.${style.name},
    design: OneUiNavigationRailDesign.${design.name},
    expanded: $expanded,
    expandedWidth: 180,
    onExpandedChanged: (expanded) {},
  ),
  body: Center(child: Text(${literal(items[index].label)})),
)''',
    );
  }

  Widget _drawer(GalleryL10n l) {
    final destinations = [
      OneUiNavigationDestination(
        icon: OneUiIcons.home,
        label: l.t('Home', '홈'),
      ),
      OneUiNavigationDestination(
        icon: OneUiIcons.star,
        label: l.t('Favorites', '즐겨찾기'),
      ),
    ];
    final label = destinations[index].label;
    return SamplePanel(
      api: widget.sample.api,
      padding: EdgeInsets.zero,
      preview: SizedBox(
        height: 260,
        child: OneUiDrawer(
          drawer: OneUiNavigationDrawer(
            destinations: destinations,
            selectedIndex: index,
            onDestinationSelected: select,
          ),
          child: Builder(
            builder: (ctx) => Center(
              child: OneUiButton(
                label: label,
                icon: OneUiIcons.menu,
                onPressed: OneUiDrawer.of(ctx).open,
              ),
            ),
          ),
        ),
      ),
      code:
          '''SizedBox(
  height: 260,
  child: OneUiDrawer(
    drawer: OneUiNavigationDrawer(
      destinations: [
${destinations.map((d) => '        OneUiNavigationDestination(icon: OneUiIcons.${d.icon!.name}, label: ${literal(d.label)}),').join('\n')}
      ],
      selectedIndex: $index,
      onDestinationSelected: (index) {},
    ),
    child: Builder(builder: (ctx) => Center(
      child: OneUiButton(
        label: ${literal(label)},
        icon: OneUiIcons.menu,
        onPressed: OneUiDrawer.of(ctx).open,
      ),
    )),
  ),
)''',
    );
  }
}
