part of 'galaxy_settings_health.dart';

const _healthCardShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(22)),
);

const _healthTopicCardShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(26)),
);

class _DashboardTile extends StatelessWidget {
  const _DashboardTile({
    required this.title,
    required this.child,
    this.color,
    this.background,
    required this.onTap,
    this.bottomPadding = 18,
    this.compact = false,
    this.shape = _healthCardShape,
  });

  final String title;
  final Widget child;
  final Color? color;
  final Widget? background;
  final VoidCallback onTap;
  final double bottomPadding;
  final bool compact;
  final OutlinedBorder shape;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final ink = color != null
        ? const Color(0xfffcfcff)
        : theme.isDark
        ? const Color(0xffe9e9ec)
        : const Color(0xff252528);
    // Each colored tile sits on the dashboard tile surface. Compositing
    // directly over the sky makes translucent cards change hue on scroll.
    final surface = _metricSurface(theme);
    final card = OneUiContainer(
      shape: shape,
      color: color == null ? surface : Color.alphaBlend(color!, surface),
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          if (background != null) Positioned.fill(child: background!),
          DefaultTextStyle(
            style: theme.textTheme.body.copyWith(color: ink, height: 19 / 14),
            child: Container(
              constraints: const BoxConstraints(minHeight: 162),
              padding: compact
                  ? const EdgeInsets.all(16)
                  : EdgeInsets.fromLTRB(18, 18, 18, bottomPadding),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontSize: compact ? 16 : 13, height: 1.4),
                  ),
                  child,
                ],
              ),
            ),
          ),
        ],
      ),
    );
    return OneUiTappable(shape: shape, onTap: onTap, child: card);
  }
}

class _DashboardPair extends StatelessWidget {
  const _DashboardPair(this.left, this.right);

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 310 ||
          MediaQuery.textScalerOf(context).scale(14) > 18) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [left, const SizedBox(height: 12), right],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: left),
          const SizedBox(width: 12),
          Expanded(child: right),
        ],
      );
    },
  );
}

extension _HealthFavorites on _GalaxyHealthDemoState {
  List<Widget> _favorites() {
    void energy() => pushGalaxyScreen<void>(
      context,
      const GalaxyScreen(
        title: '에너지 점수',
        body: GalaxyList(children: [_EnergyMetricCard()]),
      ),
    );

    Widget guide(
      String title,
      String message,
      int tint,
      _HealthArt art, {
      int? category,
      VoidCallback? action,
    }) => _DashboardTile(
      title: title,
      color: Color(tint),
      background: _FavoriteArtwork(art),
      compact: art == _HealthArt.training,
      onTap:
          action ??
          (category == null
              ? () => _showInfo(title, message)
              : () => _openCategory(category)),
      child: Text(message),
    );

    final rows = <String, Widget>{
      '에너지 점수': guide(
        '에너지 점수',
        '오늘의 에너지 점수를 확인하고 내 몸에 맞는 하루를 계획해 보세요.',
        0xcc3776fc,
        _HealthArt.energy,
        action: energy,
      ),
      '일일 활동과 수면': _DashboardPair(
        _DashboardTile(
          title: '일일 활동',
          bottomPadding: 15,
          onTap: () => _openCategory(1),
          child: const Center(child: _GalaxyHealthDemoState._activity),
        ),
        guide(
          '수면',
          '어젯밤 수면을\n기록해 보세요.',
          0xff2b2d7a,
          _HealthArt.sleep,
          category: 2,
        ),
      ),
      '음식과 마음챙김': _DashboardPair(
        guide(
          '음식',
          '오늘 먹은 음식을\n기록해 보세요.',
          0xccff7327,
          _HealthArt.food,
          category: 5,
        ),
        _MindShortcuts(onMore: () => _openCategory(4), onInfo: _showInfo),
      ),
      '심장 건강': guide(
        '심장 건강',
        '평소 심박수와 활동 중 심박수를 비교하고 시간에 따른 변화를 살펴보세요.',
        0xccd77ce8,
        _HealthArt.heart,
        category: 3,
      ),
      '생리 주기': guide(
        '생리 주기',
        '생리 주기와 몸의 변화를 기록해 보세요.',
        0xccff79c3,
        _HealthArt.cycle,
      ),
      '약과 건강 기록': _DashboardPair(
        guide('약', '복용하는 약을\n등록해 보세요.', 0xcc5bb844, _HealthArt.meds),
        guide(
          '건강 기록',
          '병원 방문 내역과\n검사 결과를 모아\n필요할 때 바로\n확인해 보세요.',
          0xcc505e6a,
          _HealthArt.records,
        ),
      ),
      '청력과 걸음': _DashboardPair(
        guide(
          '청력',
          '이어폰을 사용할 때\n소리 크기와 듣는\n시간을 확인해\n보세요.',
          0xccd9956f,
          _HealthArt.hearing,
        ),
        _DashboardTile(
          title: '걸음',
          onTap: () => _openCategory(1),
          child: const _StepProgress(),
        ),
      ),
      '생체 징후와 일일 유산소 부하': _DashboardPair(
        guide(
          '생체 징후',
          '수면 중 기록된\n생체 징후를\n살펴보세요.',
          0xff00a2c7,
          _HealthArt.vitals,
          category: 3,
        ),
        guide(
          '일일 유산소 부하',
          '운동 중 기록한\n심박수로 하루의\n유산소 운동량을\n확인해 보세요.',
          0xcc0676d2,
          _HealthArt.training,
          category: 1,
        ),
      ),
    };
    return [
      _HealthTips(onCategory: _openCategory, onEnergy: energy),
      for (final entry in rows.entries)
        if (!_hiddenTiles.contains(entry.key)) ...[
          const SizedBox(height: 12),
          KeyedSubtree(key: ValueKey(entry.key), child: entry.value),
        ],
      const SizedBox(height: 12),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Text(
          _sampleCaption,
          style: OneUiTheme.of(context).textTheme.caption,
        ),
      ),
      const SizedBox(height: 12),
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 298 / 3),
          child: OneUiButton(
            label: '홈 편집',
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            variant: OneUiButtonVariant.tonal,
            labelStyle: const TextStyle(fontSize: 14),
            minHeight: 41,
            onPressed: () => _editDashboard(rows.keys),
          ),
        ),
      ),
    ];
  }

  Future<void> _editDashboard(Iterable<String> labels) async {
    final hidden = {..._hiddenTiles};
    final save = await pushGalaxyScreen<bool>(
      context,
      GalaxyScreen(
        title: '홈 편집',
        body: StatefulBuilder(
          builder: (context, refresh) => GalaxyList(
            children: [
              OneUiCardGroup(
                children: [
                  for (final label in labels)
                    OneUiListTile(
                      title: label,
                      trailing: OneUiSwitch(
                        semanticsLabel: label,
                        value: !hidden.contains(label),
                        onChanged: (visible) => refresh(() {
                          if (visible) {
                            hidden.remove(label);
                          } else {
                            hidden.add(label);
                          }
                        }),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              OneUiButton(
                label: '완료',
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted && save == true) {
      _saveHiddenTiles(hidden);
    }
  }
}

class _StepProgress extends StatelessWidget {
  const _StepProgress();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '6,420',
          style: TextStyle(
            fontSize: 34,
            height: 1.37,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      Text(
        '8,000 걸음',
        style: TextStyle(
          color: OneUiTheme.of(context).colorScheme.onSurface
              .withValues(alpha: .75),
        ),
      ),
      const SizedBox(height: 18),
      // StepHBarChart(context, 0), before the daily goal is met.
      OneUiLinearProgressIndicator(
        value: 6420 / 8000,
        minHeight: 12,
        color: Color(OneUiTheme.of(context).isDark ? 0xff46cd12 : 0xff3cb50d),
        trackColor: Color(
          OneUiTheme.of(context).isDark ? 0xff4d4d52 : 0xffededf0,
        ),
        semanticsLabel: '걸음 목표',
      ),
    ],
  );
}

class _MindShortcuts extends StatelessWidget {
  const _MindShortcuts({required this.onMore, required this.onInfo});
  final VoidCallback onMore;
  final void Function(String, String) onInfo;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    Widget shortcut(String name, _HealthArt art, String message) =>
        OneUiTappable(
          semanticsLabel: name,
          borderRadius: OneUiRadius.pillBorder,
          onTap: art == _HealthArt.more ? onMore : () => onInfo(name, message),
          child: Container(
            width: 60,
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.colorScheme.onSurface.withValues(alpha: .12),
            ),
            child: CustomPaint(
              size: const Size.square(40),
              painter: _HealthPainter(art),
            ),
          ),
        );
    return OneUiContainer(
      shape: _healthCardShape,
      color: _metricSurface(theme),
      height: 162,
      padding: EdgeInsets.zero,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  shortcut('기분', _HealthArt.mood, '오늘의 기분을 떠올려 보세요.'),
                  const SizedBox(width: 6),
                  shortcut('호흡', _HealthArt.breath, '천천히 숨을 들이쉬고 내쉬어 보세요.'),
                ],
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  shortcut('명상', _HealthArt.meditation, '잠시 주변의 소리에 집중해 보세요.'),
                  const SizedBox(width: 6),
                  shortcut('마음챙김 더보기', _HealthArt.more, ''),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HealthTips extends StatefulWidget {
  const _HealthTips({required this.onCategory, required this.onEnergy});
  final ValueChanged<int> onCategory;
  final VoidCallback onEnergy;

  @override
  State<_HealthTips> createState() => _HealthTipsState();
}

class _HealthTipsState extends State<_HealthTips> {
  static const _pages = [
    (
      '식사 후 속이 어땠나요?\n기록으로 돌아보세요',
      '무엇을 먹었는지,\n식사 후에는 속이\n어땠는지 적어 보세요.\n매일 남긴 기록을\n돌아보면 나의 식습관을\n알 수 있어요.',
      _HealthArt.digestion,
      5,
    ),
    (
      '나의 수면 패턴을\n확인해 보세요',
      '몇 시에 잠들고\n언제 일어났나요?\n매일 수면 시간을\n기록하고 지난주와\n비교해 보세요.',
      _HealthArt.sleep,
      2,
    ),
    (
      '오늘의 에너지 점수는\n몇 점일까요?',
      '지난밤 수면과\n어제의 활동을 바탕으로\n달라지는 점수를\n살펴보세요.',
      _HealthArt.energy,
      0,
    ),
    (
      '오늘은 얼마나\n걸었나요?',
      '매일 걷는 걸음 수를\n확인해 보세요.\n목표까지 얼마나\n남았는지 알 수 있어요.',
      _HealthArt.heart,
      1,
    ),
    (
      '지금 내 마음은\n어떤가요?',
      '잠시 쉬어 가며\n지금의 기분을\n기록해 보세요.\n내 마음의 변화를\n돌아볼 수 있어요.',
      _HealthArt.meditation,
      4,
    ),
  ];
  // A recycled row must restore its indicator and its page together.
  static const _positionKey = ValueKey('health-tips');
  late int _page;
  late final PageController _controller;

  @override
  void initState() {
    super.initState();
    _page =
        PageStorage.maybeOf(context)
                ?.readState(context, identifier: _positionKey)
            as int? ??
        0;
    _controller = PageController(initialPage: _page, keepPage: false);
  }

  void _pageChanged(int page) {
    PageStorage.maybeOf(context)
        ?.writeState(context, page, identifier: _positionKey);
    setState(() => _page = page);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _select(int index) {
    if (OneUiMotion.reduceMotionOf(context)) {
      _controller.jumpToPage(index);
    } else {
      _controller.animateToPage(
        index,
        duration: OneUiMotion.medium,
        curve: OneUiMotion.standard,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final dark = theme.isDark;
    final ink = dark ? const Color(0xfffcfcff) : const Color(0xff4d4d52);
    final title = theme.textTheme.heading.copyWith(
      fontSize: 22,
      height: 67 / 44,
      fontWeight: FontWeight.w600,
      color: ink,
    );
    final summary = theme.textTheme.body.copyWith(
      fontSize: 15,
      height: 26 / 15,
      color: ink.withValues(alpha: .9),
    );
    final side = Color(dark ? 0x15ffffff : 0x52ffffff);
    final end = Color(dark ? 0x0cffffff : 0x3dffffff);
    const clear = Color(0x00ffffff);
    return OneUiContainer(
      // home_wide_header_tile_glass_border and the recoil mask both use 26dp.
      shape: _healthTopicCardShape,
      padding: EdgeInsets.zero,
      color: Color(dark ? 0x03ffffff : 0x0affffff),
      border: BorderSide(color: Color(dark ? 0x1affffff : 0x6bffffff)),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [side, clear, clear, side],
            stops: const [0, .03, .97, 1],
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [end, clear, dark ? clear : const Color(0x1fffffff), end],
              stops: const [0, .04, .96, 1],
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth - 40;
              final scaler = MediaQuery.textScalerOf(context);
              final stacked = width < 260 || scaler.scale(15) > 18;
              // Give every page the same extent even when the system font
              // wraps. Changing pages must not move the dashboard below it.
              final painter = TextPainter(
                textDirection: Directionality.of(context),
                textScaler: scaler,
                locale: Localizations.maybeLocaleOf(context),
              );
              double measure(String text, TextStyle style, double width) {
                painter.text = TextSpan(text: text, style: style);
                painter.layout(maxWidth: width);
                return painter.height;
              }

              var height = 971 / 3;
              for (final (headline, copy, _, _) in _pages) {
                final intro = measure(headline, title, width);
                final body = measure(
                  copy,
                  summary,
                  stacked ? width : width - 98,
                );
                final required =
                    26 + intro + 17 + body + 54 + (stacked ? 98 : 0);
                if (required > height) height = required;
              }
              painter.dispose();
              return SizedBox(
                height: height,
                child: Stack(
                  children: [
                    PageView.builder(
                      key: _positionKey,
                      controller: _controller,
                      onPageChanged: _pageChanged,
                      itemCount: _pages.length,
                      itemBuilder: (context, index) {
                        final (headline, copy, art, category) = _pages[index];
                        final graphic = CustomPaint(
                          size: const Size.square(98),
                          painter: _HealthPainter(art),
                        );
                        final text = Text(copy, style: summary);
                        return OneUiTappable(
                          onTap: category == 0
                              ? widget.onEnergy
                              : () => widget.onCategory(category),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 26, 20, 48),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(headline, style: title),
                                const SizedBox(height: 17),
                                if (stacked) ...[
                                  text,
                                  Center(child: graphic),
                                ] else
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: text),
                                      graphic,
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    Positioned(
                      bottom: 10,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: OneUiPageIndicator(
                          count: _pages.length,
                          currentIndex: _page,
                          dotSize: 8,
                          activeDotWidth: 19,
                          spacing: 11,
                          activeColor: dark ? OneUiColors.white : ink,
                          inactiveColor: Color(dark ? 0xff69696c : 0xffc9c9cc),
                          onDotTapped: _select,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
