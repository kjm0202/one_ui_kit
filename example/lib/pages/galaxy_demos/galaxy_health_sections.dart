part of 'galaxy_settings_health.dart';

typedef _Workout = ({String name, int minutes, String note});
const _walks = <_Workout>[
  (name: '오전 산책', minutes: 32, note: '공원 산책로를 따라 가볍게 걸은 기록이에요.'),
  (name: '팔과 어깨 풀기', minutes: 8, note: '어깨와 팔을 중심으로 움직이는 짧은 스트레칭이에요.'),
  (name: '한낮의 빠른 걷기', minutes: 20, note: '점심시간에 조금 빠른 걸음으로 걸은 기록이에요.'),
  (name: '저녁 스트레칭', minutes: 12, note: '하루를 마치며 몸을 천천히 풀어 주는 동작이에요.'),
];
const _classes = <_Workout>[
  (name: '가볍게 시작하는 전신 운동', minutes: 15, note: '걷기와 팔 뻗기 등 온몸을 사용하는 동작을 모았어요.'),
  (name: '어깨를 펴는 아침 스트레칭', minutes: 10, note: '팔을 양옆으로 천천히 펼치는 동작부터 시작해요.'),
  (name: '리듬을 타며 제자리 걷기', minutes: 18, note: '박자에 맞춰 팔과 다리를 번갈아 움직이는 운동이에요.'),
];

// A short local catalogue keeps the alternating square and landscape rows
// usable without network access or a Samsung account.
const _training = <(String, bool, List<_Workout>)>[
  (
    '추천 모음',
    false,
    [
      (name: '오늘의 인기 운동', minutes: 25, note: '짧은 근력 운동 두 가지를 모았어요.'),
      (name: '처음 시작하는 운동', minutes: 12, note: '천천히 따라 하는 기초 동작 모음이에요.'),
      (name: '기분 좋은 아침', minutes: 8, note: '가벼운 움직임으로 하루를 시작해요.'),
    ],
  ),
  (
    '집에서 하는 전신 운동',
    true,
    [
      (name: '서서 하는 복부 운동', minutes: 10, note: '바닥에 눕지 않고 따라 하는 동작이에요.'),
      (name: '균형 잡기', minutes: 7, note: '자세를 천천히 바꾸는 연습이에요.'),
      (name: '한 걸음씩 옆으로', minutes: 15, note: '좌우로 움직이는 실내 운동이에요.'),
    ],
  ),
  (
    '스포츠 스타의 운동 노하우',
    true,
    [
      (name: '짧은 덤벨 운동', minutes: 10, note: '상체를 움직이는 덤벨 동작 모음이에요.'),
      (name: '어깨 근력 운동', minutes: 14, note: '양팔을 함께 올리고 내리는 운동이에요.'),
      (name: '전신 근력 운동', minutes: 18, note: '상체와 하체 동작을 번갈아 해요.'),
    ],
  ),
  (
    '달리기 전후 스트레칭',
    false,
    [
      (name: '달리기 전 스트레칭', minutes: 5, note: '달리기 전에 몸을 가볍게 풀어 보세요.'),
      (name: '달리기 후 스트레칭', minutes: 6, note: '달리고 난 뒤 천천히 숨을 고르는 시간이에요.'),
      (name: '공원에서 몸 풀기', minutes: 8, note: '푸른 잔디 위에서 하는 준비 운동이에요.'),
    ],
  ),
  (
    '일상에서 가볍게 움직이기',
    true,
    [
      (name: '점심시간 가벼운 운동', minutes: 12, note: '짧은 휴식 시간에 할 수 있는 동작이에요.'),
      (name: '오후의 제자리걸음', minutes: 10, note: '편안한 속도로 제자리에서 걸어 보세요.'),
      (name: '저녁에 몸 풀기', minutes: 9, note: '하루를 마무리하는 스트레칭이에요.'),
    ],
  ),
  (
    '리듬을 따라 하는 댄스',
    true,
    [
      (name: '음악과 함께 댄스', minutes: 20, note: '신나는 리듬에 맞춰 함께 움직여요.'),
      (name: '기초 스텝 배우기', minutes: 15, note: '한 박자씩 기초 스텝을 익혀 보세요.'),
      (name: '가볍게 뛰는 댄스', minutes: 18, note: '좋아하는 곡에 맞춰 춤춰 보세요.'),
    ],
  ),
];

extension _HealthSections on _GalaxyHealthDemoState {
  Widget _together() {
    final theme = OneUiTheme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        // The onboarding scroll area reserves 10 dp at the trailing edge.
        return SingleChildScrollView(
          key: const PageStorageKey('health-together'),
          padding: const EdgeInsetsDirectional.only(end: 10, bottom: 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 8).clamp(0, double.infinity),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  height: (constraints.maxHeight - 550).clamp(16.0, 100.0),
                ),
                Text(
                  '친구와 함께 걸어 보세요',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.subheadingEmphasised.copyWith(
                    height: 25 / 18,
                  ),
                ),
                const SizedBox(height: 32),
                FractionallySizedBox(
                  widthFactor: .75,
                  child: Text(
                    '걸음 수를 비교하며 함께\n걷기 챌린지에 도전해요.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.body.copyWith(
                      fontSize: 16,
                      height: 71 / 48,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: CustomPaint(
                    size: Size.square(228),
                    painter: _PodiumPainter(),
                  ),
                ),
                const SizedBox(height: 52),
                SizedBox(
                  width: 240,
                  child: OneUiButton(
                    label: '시작',
                    labelStyle: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                    minHeight: 52,
                    variant: OneUiButtonVariant.tonal,
                    backgroundColor: Color(
                      theme.isDark ? 0xff2d2d30 : 0xffe4e4e7,
                    ),
                    foregroundColor: theme.colorScheme.onSurface,
                    onPressed: _challenge,
                  ),
                ),
                const SizedBox(height: 100),
              ],
            ),
          ),
        );
      },
    );
  }

  void _challenge() => pushGalaxyScreen<void>(
    context,
    const GalaxyScreen(
      title: '12월 걷기 챌린지',
      body: GalaxyList(
        children: [
          _HealthMetric(
            title: '함께 걸어요',
            titleStyle: TextStyle(fontSize: 16),
            value: _HealthValue('28,400', '걸음', size: 22, unitSize: 12),
            detail: '목표 50,000걸음',
            detailStyle: TextStyle(fontSize: 13),
            icon: OneUiIcons.flag,
            accent: Color(0xff16805f),
            progress: 28400 / 50000,
          ),
        ],
      ),
    ),
  );

  Widget _fitness(EdgeInsets insets) {
    final theme = OneUiTheme.of(context);
    final surface = Color(theme.isDark ? 0xff171717 : 0xfffcfcfc);
    return ListView(
      key: const PageStorageKey('health-fitness'),
      controller: _programs,
      padding: EdgeInsets.fromLTRB(
        10,
        insets.top + 64,
        10,
        insets.bottom + 110,
      ),
      children: [
        OneUiCard(
          color: Color(theme.isDark ? 0xff5a5a5a : 0xfffcfcff),
          padding: EdgeInsets.zero,
          onTap: () => _showInfo(
            '신체 체력 지수',
            '활동량과 운동 기록을 바탕으로 체력의 변화를 살펴볼 수 있어요. 이 화면의 그래프는 예시입니다.',
          ),
          child: Container(
            constraints: const BoxConstraints(minHeight: 135),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
            alignment: Alignment.center,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '신체 체력 지수',
                        style: theme.textTheme.subheadingEmphasised.copyWith(
                          fontSize: 16,
                          height: 22 / 16,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '관심사에 맞는 운동 목표와 프로그램을 찾아보세요.',
                        style: theme.textTheme.body.copyWith(height: 19 / 14),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const CustomPaint(
                  size: Size.square(90),
                  painter: _FitnessRadar(),
                ),
              ],
            ),
          ),
        ),
        for (final (heading, items, wide, series) in [
          ('운동 프로그램', _walks, false, null),
          ('오늘 추천하는 운동 클래스', _classes, true, null),
          for (final (i, (label, wide, workouts)) in _training.indexed)
            (label, workouts, wide, i),
        ]) ...[
          const SizedBox(height: 20),
          OneUiCard(
            color: surface,
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OneUiTappable(
                  onTap: () => _allWorkouts(heading, items),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  heading,
                                  style: theme.textTheme.subheadingEmphasised
                                      .copyWith(fontSize: 16, height: 22 / 16),
                                ),
                              ),
                              if (series == null)
                                const Padding(
                                  padding: EdgeInsetsDirectional.fromSTEB(
                                    2,
                                    0,
                                    2,
                                    12,
                                  ),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0xffef5e16),
                                    ),
                                    child: SizedBox.square(dimension: 6),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (series != 0)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: 10,
                            ),
                            child: SizedBox.square(
                              dimension: 22,
                              child: Center(
                                child: OneUiChevron(
                                  size: 20,
                                  color: MediaQuery.highContrastOf(context)
                                      ? theme.colorScheme.onSurface
                                      : Color(
                                          theme.isDark
                                              ? 0xfffafafa
                                              : 0xff252525,
                                        ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SingleChildScrollView(
                  key: PageStorageKey(heading),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (index, item) in items.indexed)
                        OneUiTappable(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => _workout(item),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: _WorkoutPreview(
                              item: item,
                              index: index,
                              wide: wide,
                              series: series,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  void _allWorkouts(String heading, List<_Workout> items) =>
      pushGalaxyScreen<void>(
        context,
        GalaxyScreen(
          title: heading,
          body: GalaxyList(
            children: [
              OneUiCardGroup(
                children: [
                  for (final workout in items)
                    OneUiListTile(
                      title: workout.name,
                      subtitle: '${workout.minutes}분',
                      trailing: const OneUiChevron(),
                      onTap: () => _workout(workout),
                    ),
                ],
              ),
            ],
          ),
        ),
      );

  Widget _workoutCover(_Workout workout) {
    for (final (i, (_, _, items)) in _training.indexed) {
      final index = items.indexOf(workout);
      if (index >= 0) return _TrainingCover(i, index);
    }
    final items = _walks.contains(workout) ? _walks : _classes;
    return CustomPaint(painter: _WorkoutPainter(items.indexOf(workout)));
  }

  void _workout(_Workout workout) => pushGalaxyScreen<void>(
    context,
    GalaxyScreen(
      title: workout.name,
      body: GalaxyList(
        children: [
          OneUiCard(
            padding: EdgeInsets.zero,
            child: SizedBox(
              height: 188,
              width: double.infinity,
              child: _workoutCover(workout),
            ),
          ),
          const SizedBox(height: 12),
          _HealthMetric(
            title: '${workout.minutes}분',
            value: workout == _walks.first
                ? const _HealthValue(
                    '2.4',
                    'km',
                    size: 34,
                    weight: FontWeight.w700,
                    unitWeight: FontWeight.w400,
                  )
                : const Text('운동 소개'),
            detail: workout.note,
            icon: OneUiIcons.video,
            accent: const Color(0xff16805f),
          ),
        ],
      ),
    ),
  );
}

class _WeekMinutes extends StatelessWidget {
  const _WeekMinutes();

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (day, minutes) in const [
          ('월', 32),
          ('화', 14),
          ('수', 58),
          ('목', 26),
          ('금', 40),
          ('토', 19),
          ('일', 42),
        ])
          Expanded(
            child: Semantics(
              label: '$day요일 $minutes분',
              excludeSemantics: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('$minutes', style: theme.textTheme.caption),
                  const SizedBox(height: 4),
                  Container(
                    height: minutes * 1.4,
                    width: 14,
                    decoration: BoxDecoration(
                      color: minutes >= 30
                          ? const Color(0xff35b887)
                          : theme.colorScheme.onSurface.withValues(alpha: .17),
                      borderRadius: OneUiRadius.pillBorder,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(day, style: theme.textTheme.caption),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _TrainingCover extends StatelessWidget {
  const _TrainingCover(this.series, this.index);
  final int series;
  final int index;

  @override
  Widget build(BuildContext context) {
    // The poster lettering is part of the art. The localized, scalable name
    // and duration appear directly under each thumbnail.
    final title = switch (series) {
      0 => const ['TOP\nPICKS', 'FIRST\nSTEPS', 'START\nFRESH'][index],
      1 => const ['CORE\nTRAINING', 'BALANCE', 'STEP\nBY STEP'][index],
      2 => const ['POWER\nIN 10', 'SHOULDER\nWORKOUT', 'FULL\nBODY'][index],
      4 => const ['Move\nwith ease', 'Keep\nmoving', 'Wind\ndown'][index],
      _ => null,
    };
    // New rows enter the viewport in groups. Paint these small vector
    // posters directly to avoid queuing a texture upload for every cover.
    return RepaintBoundary(
      child: CustomPaint(
        isComplex: true,
        painter: _TrainingPainter(series, index),
        child: title == null
            ? null
            : ExcludeSemantics(
                child: Align(
                  alignment: const Alignment(-.8, -.1),
                  child: FractionallySizedBox(
                    widthFactor: series == 0 ? .48 : .41,
                    heightFactor: .55,
                    child: FittedBox(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        title,
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          height: .96,
                          letterSpacing: -.3,
                          fontWeight: series == 4
                              ? FontWeight.w600
                              : FontWeight.w900,
                          color: Color(switch (series) {
                            1 when index == 0 => 0xff7546df,
                            2 => 0xff07573f,
                            _ => 0xfffdfcff,
                          }),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _WorkoutPreview extends StatelessWidget {
  const _WorkoutPreview({
    required this.item,
    required this.index,
    required this.wide,
    this.series,
  });
  final _Workout item;
  final int index;
  final bool wide;
  final int? series;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final caption = theme.textTheme.caption.copyWith(
      fontSize: 12,
      height: 17 / 12,
      color: theme.colorScheme.onSurfaceVariant,
    );
    return SizedBox(
      width: wide ? 272 : 130,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: OneUiRadius.mdBorder,
            child: SizedBox(
              height: wide ? 154 : 130,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (series case final group?)
                    _TrainingCover(group, index)
                  else
                    _HealthArtwork(painter: _WorkoutPainter(index)),
                  // discover_content_image_background is a foreground frame.
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(19.5),
                      border: Border.all(
                        width: .5,
                        color: Color(theme.isDark ? 0xff3d3d3d : 0xffe6e6e6),
                      ),
                    ),
                  ),
                  if (series == null && index < 2)
                    PositionedDirectional(
                      top: 11,
                      end: 15,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xffe65b17),
                          borderRadius: BorderRadius.circular(8.5),
                        ),
                        child: const SizedBox(
                          width: 34,
                          height: 17,
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'NEW',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: OneUiColors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  scaler.scale(16) *
                  (wide ? 1 : 2) *
                  (series == 0 ? 61 : 65) /
                  48,
            ),
            child: Text(
              item.name,
              style: theme.textTheme.subheadingEmphasised.copyWith(
                fontSize: 16,
                height: 65 / 48,
              ),
            ),
          ),
          if (series != 0)
            if (wide)
              Text('${item.minutes}분  Samsung Health', style: caption)
            else ...[
              Text('${item.minutes}분', style: caption),
              Text('Samsung Health', style: caption),
            ],
        ],
      ),
    );
  }
}

class _FitnessRadar extends CustomPainter {
  const _FitnessRadar();

  @override
  void paint(Canvas canvas, Size size) {
    const axes = [
      Offset(0, -41),
      Offset(39, -13),
      Offset(24, 33),
      Offset(-24, 33),
      Offset(-39, -13),
    ];
    final paint = Paint()
      ..color = const Color(0x665f9aff)
      ..style = PaintingStyle.stroke;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    for (final extent in [.33, .67, 1.0]) {
      canvas.drawPath(
        Path()..addPolygon([for (final point in axes) point * extent], true),
        paint,
      );
    }
    for (final axis in axes) {
      canvas.drawLine(Offset.zero, axis, paint);
    }
    final scores = [
      for (final (i, value) in [.82, .70, .94, .57, .88].indexed)
        axes[i] * value,
    ];
    final polygon = Path()..addPolygon(scores, true);
    canvas.drawPath(
      polygon,
      paint
        ..style = PaintingStyle.fill
        ..color = const Color(0x77717cff),
    );
    canvas.drawPath(
      polygon,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xff69acff),
    );
    for (final point in scores) {
      canvas.drawCircle(
        point,
        3,
        paint
          ..style = PaintingStyle.fill
          ..color = const Color(0xff7becdf),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FitnessRadar oldDelegate) => false;
}
