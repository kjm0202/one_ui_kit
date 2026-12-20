part of 'galaxy_settings_health.dart';

List<double>? _evenStops(int count) => count == 2
    ? null
    : List.generate(count, (index) => index / (count - 1), growable: false);

// The services in Discover are local previews. Opening one never launches a
// provider, subscribes the user or reads a health record from the device.
extension _HealthDiscover on _GalaxyHealthDemoState {
  Widget _discover(EdgeInsets insets) {
    final theme = OneUiTheme.of(context);
    // layout-w300dp uses fixed 70dp previews. The base layout shares the
    // remaining space after four 18dp spacers equally among the previews.
    final fixedPreviews = MediaQuery.sizeOf(context).width >= 300;
    final section = theme.textTheme.subheadingEmphasised.copyWith(
      fontSize: 16,
      height: 22 / 16,
      fontWeight: FontWeight.w600,
    );
    return ListView(
      key: const PageStorageKey('health-discover'),
      controller: _services,
      padding: EdgeInsets.fromLTRB(
        10,
        insets.top + 64 + 20,
        10,
        insets.bottom + 106,
      ),
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 10),
          child: Text('일상을 더 건강하게', style: section),
        ),
        const SizedBox(height: 18),
        _ServiceCard(
          painter: const _ServiceScreensPainter(),
          onTap: _weeklyReport,
          child: const Padding(
            padding: EdgeInsets.fromLTRB(18, 18, 18, 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsetsDirectional.only(end: 56, bottom: 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '활동 분석',
                        style: TextStyle(
                          fontSize: 14,
                          height: 4 / 3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Samsung Health 예제',
                        style: TextStyle(
                          fontSize: 12,
                          height: 4 / 3,
                          color: Color(0xccffffff),
                        ),
                      ),
                    ],
                  ),
                ),
                _DiscoverHeading(
                  title: '주간 활동 리포트',
                  description:
                      '가장 많이 움직인 날은 언제였나요?\n요일별 활동 시간과 목표 달성일을 확인해 보세요.',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        _ServiceCard(
          painter: const _MistFlowerPainter(),
          child: Padding(
            padding: const EdgeInsets.only(top: 24, bottom: 18),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 238),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(47, 0, 47, 16),
                      child: _DiscoverHeading(
                        title: '편안하게 쉬어 볼까요?',
                        description: '짧은 명상으로 마음을 가라앉히고\n오늘 하루를 정리해 보세요.',
                        centered: true,
                      ),
                    ),
                    Column(
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: fixedPreviews ? 0 : 18,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: fixedPreviews ? 246 : double.infinity,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (final (i, name) in const [
                                  '깊은 휴식',
                                  '고요한 밤',
                                  '아침 햇살',
                                ].indexed) ...[
                                  if (i > 0) const SizedBox(width: 18),
                                  Expanded(
                                    child: _MindPreview(
                                      index: i,
                                      name: name,
                                      onTap: () => _showInfo(
                                        name,
                                        i < 2 ? '잠금 표시가 있는 명상은 미리보기만 제공해요.' : '어깨에 힘을 빼고 눈을 감아 보세요. 편안하게 숨을 들이쉬고 천천히 내쉬세요.',
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Padding(
                          padding: EdgeInsetsDirectional.only(end: 46.69),
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: Text(
                              '마음챙김',
                              style: TextStyle(
                                fontSize: 12,
                                height: 4 / 3,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        OneUiTappable(
          onTap: () => _allWorkouts('이벤트', _walks),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 15),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(child: Text('이벤트', style: section)),
                      const Padding(
                        padding: EdgeInsetsDirectional.only(
                          start: 2,
                          bottom: 12,
                        ),
                        child: OneUiBadge(backgroundColor: Color(0xffef5e16)),
                      ),
                    ],
                  ),
                ),
                OneUiChevron(size: 22, color: theme.colorScheme.onSurface),
              ],
            ),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 30).clamp(1.0, 310.0);
            return SingleChildScrollView(
              key: const PageStorageKey('health-event-strip'),
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: width,
                    child: _EventPreview(
                      title: '산책으로 시작한 하루',
                      period: '이번 주 월요일부터 일요일까지',
                      onTap: () => _workout(_walks.first),
                      child: const _HealthArtwork(
                        painter: _MovementBannerPainter(),
                        child: _EventCaption(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: width,
                    child: _EventPreview(
                      title: '친구와 함께 걷기',
                      period: '12월 1일부터 31일까지',
                      onTap: _challenge,
                      child: const _HealthArtwork(painter: _WorkoutPainter(1)),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  void _weeklyReport() {
    final theme = OneUiTheme.of(context);
    pushGalaxyScreen<void>(
      context,
      GalaxyScreen(
        title: '주간 활동 리포트',
        body: GalaxyList(
          children: [
            OneUiCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '4일',
                    style: theme.textTheme.subtitle.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text('활동 목표를 달성한 날', style: theme.textTheme.body),
                  const SizedBox(height: 20),
                  const _WeekMinutes(),
                  const SizedBox(height: 20),
                  Text(
                    '이번 주에는 수요일에 가장 오래 움직였어요. 걷기 챌린지에서 누적 걸음 수도 확인해 보세요.',
                    style: theme.textTheme.body,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            OneUiButton(label: '걷기 챌린지', onPressed: _challenge),
          ],
        ),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.painter, required this.child, this.onTap});
  final CustomPainter painter;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(22));
    final contrast = MediaQuery.highContrastOf(context);
    final card = ClipRRect(
      borderRadius: radius,
      child: Stack(
        children: [
          Positioned.fill(child: _HealthArtwork(painter: painter)),
          if (contrast)
            const Positioned.fill(child: ColoredBox(color: Color(0x99000000))),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 280),
            child: DefaultTextStyle(
              style: OneUiTheme.of(context).textTheme.body
                  .copyWith(color: const Color(0xffffffff)),
              child: child,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return card;
    return OneUiTappable(
      onTap: onTap,
      shape: const RoundedRectangleBorder(borderRadius: radius),
      child: card,
    );
  }
}

class _DiscoverHeading extends StatelessWidget {
  const _DiscoverHeading({
    required this.title,
    required this.description,
    this.centered = false,
  });
  final String title;
  final String description;
  final bool centered;
  @override
  Widget build(BuildContext context) {
    final align = centered ? TextAlign.center : TextAlign.start;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          textAlign: align,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            height: 4 / 3,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          description,
          textAlign: align,
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xffeaeaeb),
            height: 4 / 3,
          ),
        ),
      ],
    );
  }
}

class _MindPreview extends StatelessWidget {
  const _MindPreview({
    required this.index,
    required this.name,
    required this.onTap,
  });
  final int index;
  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OneUiTappable(
    onTap: onTap,
    semanticsLabel: index < 2 ? '$name, 잠김' : name,
    child: ExcludeSemantics(
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: AspectRatio(
              aspectRatio: 1,
              child: _HealthArtwork(
                painter: _MindScenePainter(index),
                child: index < 2
                    ? const Align(
                        alignment: AlignmentDirectional.bottomEnd,
                        child: Padding(
                          padding: EdgeInsets.all(6),
                          child: OneUiIcon(
                            OneUiIcons.lock,
                            color: Color(0xffffffff),
                            size: 16,
                          ),
                        ),
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              height: 46 / 33,
              color: Color(0xffeaeaeb),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    ),
  );
}

class _EventPreview extends StatelessWidget {
  const _EventPreview({
    required this.title,
    required this.period,
    required this.child,
    required this.onTap,
  });
  final String title;
  final String period;
  final Widget child;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    return OneUiTappable(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AspectRatio(
              aspectRatio: 310 / 175,
              child: RepaintBoundary(child: child),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: theme.textTheme.labelLarge.copyWith(
              fontSize: 15,
              height: 21 / 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            period,
            style: theme.textTheme.caption.copyWith(
              fontSize: 13,
              height: 18 / 13,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 11),
        ],
      ),
    );
  }
}

class _EventCaption extends StatelessWidget {
  const _EventCaption();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsetsDirectional.only(start: 18, end: 124),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '함께 걷고, 함께 웃어요!\n가볍게 산책해 보세요.',
          style: TextStyle(
            color: Color(0xffffffff),
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
        ),
      ),
    ),
  );
}
