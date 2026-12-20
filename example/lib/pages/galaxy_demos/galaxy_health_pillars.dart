part of 'galaxy_settings_health.dart';

extension _HealthPillars on _GalaxyHealthDemoState {
  List<Widget> _pillarContents(int index, {Animation<double>? summaryOpacity}) {
    final theme = OneUiTheme.of(context);
    final heading = _GalaxyHealthDemoState._categories[index].label;
    final description = switch (index) {
      1 => '오늘 얼마나 움직였나요?\n걸음과 운동 시간을 함께 살펴보세요.',
      2 => '잠든 시간과 일어난 시간을 비교해\n나의 수면 습관을 알아보세요.',
      3 => '하루 동안 달라지는 심박수와\n잠든 사이의 호흡 기록을 모아\n평소와 다른 점을 살펴보세요.',
      4 => '지금 기분을 짧게 남기고\n잠시 숨을 고르는 시간을 가져보세요.',
      5 => '오늘 먹고 마신 음식을 돌아보고\n물은 몇 잔 마셨는지 기록해 보세요.',
      _ => throw RangeError.range(index, 1, 5),
    };
    final tiles = switch (index) {
      1 => [
        if (summaryOpacity != null)
          FadeTransition(opacity: summaryOpacity, child: _dailyActivity())
        else
          _dailyActivity(),
        _pillarTile(
          '이번 주 운동',
          0xff076350,
          const _PillarPainter(_PillarArt.watch),
          '운동 3회 · 1시간 25분',
          '월요일 산책 25분\n수요일 자전거 40분\n금요일 달리기 20분',
        ),
        _pillarTile(
          '운동 부하',
          0xcc0676d2,
          const _HealthPainter(_HealthArt.training),
          '지난주보다 15분 더 운동했어요.',
          '지난주 70분 · 이번 주 85분',
        ),
        _DashboardTile(
          shape: _healthTopicCardShape,
          title: '걸음 수',
          onTap: () => _showInfo('걸음 수', '오늘 6,420걸음\n하루 목표 8,000걸음'),
          child: const _StepProgress(),
        ),
      ],
      2 => [
        _DashboardTile(
          shape: _healthTopicCardShape,
          title: '수면',
          color: const Color(0xff2b2d7a),
          background: const CustomPaint(
            painter: _HealthPainter(_HealthArt.sleep),
          ),
          onTap: () =>
              _showInfo('어젯밤 수면', '오후 11:40부터 오전 7:00까지\n총 7시간 20분 잤어요.'),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [_SleepDuration(wide: true), Text('수면 점수 88')],
          ),
        ),
        _pillarTile(
          '수면 코칭',
          0xff2b2d7a,
          const _PillarPainter(_PillarArt.star),
          '지난 일주일 동안 잠자리에 든 시각을\n비교해 보세요.',
          '평일 평균 오후 11:35\n주말 평균 오전 12:10',
        ),
        _quietMoment(evening: true),
      ],
      3 => [
        _pillarTile(
          '심장 건강',
          0xccd77ce8,
          const _HealthPainter(_HealthArt.heart),
          '앉아 있을 때와 걸을 때의 심박수를\n한눈에 비교해 보세요.',
          '휴식 중 68bpm\n걷는 동안 평균 96bpm',
        ),
        _pillarTile(
          '생체 징후',
          0xff00a2c7,
          const _HealthPainter(_HealthArt.vitals),
          '어젯밤 잠든 동안의 심박수와\n호흡수를 확인해 보세요.',
          '수면 중 평균 심박수 62bpm\n평균 호흡수 분당 15회',
        ),
        _pillarTile(
          '심박수',
          0xffda4e6c,
          const _PillarPainter(_PillarArt.pulse),
          '72bpm · 오전 8:40',
          '오늘의 심박수 범위는 57~112bpm이에요.',
        ),
      ],
      4 => [
        _mindActivities(),
        _quietMoment(evening: false),
        _pillarTile(
          '스트레스',
          0xffce8929,
          const _PillarPainter(_PillarArt.spiral),
          '오늘의 기분을 돌아보세요.',
          '아침에는 편안했고 오후에는 조금 긴장했어요.',
        ),
      ],
      5 => [
        _pillarTile(
          '음식',
          0xccff7327,
          const _HealthPainter(_HealthArt.food),
          '아침과 점심에 먹은 음식 1,150kcal',
          '아침 430kcal · 점심 720kcal',
        ),
        _pillarTile(
          '영양소',
          0xff0e95d9,
          const _PillarPainter(_PillarArt.nutrients),
          '탄수화물과 단백질, 지방의 비율',
          '탄수화물 50% · 단백질 20% · 지방 30%',
        ),
        _DashboardTile(
          shape: _healthTopicCardShape,
          title: '물',
          color: const Color(0xff0c98d5),
          background: const CustomPaint(
            painter: _PillarPainter(_PillarArt.glass),
          ),
          onTap: _addRecord,
          child: Wrap(
            spacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const OneUiIcon(
                _GalaxyHealthDemoState._water,
                size: 22,
                color: OneUiColors.white,
              ),
              Text(
                '$_recordedWater잔',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text('${_recordedWater * 250}mL'),
              const OneUiIcon(
                OneUiIcons.add,
                size: 20,
                color: OneUiColors.white,
              ),
            ],
          ),
        ),
      ],
      _ => throw RangeError.range(index, 1, 5),
    };
    return [
      if (index == 2) const SizedBox(height: 12),
      DefaultTextStyle.merge(
        maxLines: 2,
        child: OneUiSectionHeader(
          title: heading,
          padding: const EdgeInsetsDirectional.fromSTEB(18, 0, 14, 9),
          titleStyle: TextStyle(
            fontSize: 20,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: MediaQuery.highContrastOf(context)
                ? theme.colorScheme.onSurface
                : theme.isDark
                ? const Color(0xffccccce)
                : const Color(0xff4d4d52),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(18, 0, 14, 10),
        child: Text(
          description,
          style: theme.textTheme.body.copyWith(
            fontSize: 15,
            height: 20 / 15,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ),
      for (final tile in tiles) ...[const SizedBox(height: 12), tile],
      const SizedBox(height: 12),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Text(_sampleCaption, style: theme.textTheme.caption),
      ),
    ];
  }

  Widget _pillarTile(
    String title,
    int color,
    CustomPainter painter,
    String summary,
    String detail,
  ) => _DashboardTile(
    shape: _healthTopicCardShape,
    title: title,
    color: Color(color),
    background: CustomPaint(painter: painter),
    onTap: () => _showInfo(title, detail),
    child: Text(summary),
  );

  Widget _dailyActivity() {
    final theme = OneUiTheme.of(context);
    final dark = theme.isDark;
    final contrast = MediaQuery.highContrastOf(context);
    final ink = contrast
        ? theme.colorScheme.onSurface
        : dark
        ? const Color(0xFFE9E9EC)
        : const Color(0xFF252528);
    final units = contrast
        ? ink
        : dark
        ? const Color(0xFFB7B7BB)
        : const Color(0xFF636368);
    Widget stat(OneUiIconData icon, Color tint, String value, String unit) =>
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 28),
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(shape: BoxShape.circle, color: tint),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: SizedBox.square(
                    dimension: 18,
                    // The 18 dp image view includes transparent margins.
                    child: Center(
                      child: OneUiIcon(
                        icon,
                        size: icon == OneUiIcons.time ? 13 : 11.5,
                        color: dark
                            ? const Color(0xFF17171A)
                            : const Color(0xFFFCFCFF),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: _HealthValue(
                  value,
                  ' $unit',
                  size: 20,
                  color: ink,
                  unitColor: units,
                ),
              ),
            ],
          ),
        );
    return _DashboardTile(
      shape: _healthTopicCardShape,
      title: '일일 활동',
      bottomPadding: 20,
      onTap: () =>
          _showInfo('일일 활동', '오늘 목표는 8,000걸음, 활동 시간 60분, 활동 칼로리 300kcal예요.'),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.only(top: 28 / 3),
              child: Column(
                children: [
                  stat(
                    _GalaxyHealthDemoState._steps,
                    const Color(0xff66b800),
                    '6,420',
                    '걸음',
                  ),
                  const SizedBox(height: 6),
                  stat(OneUiIcons.time, const Color(0xff12aeea), '42', '분'),
                  const SizedBox(height: 6),
                  stat(
                    _GalaxyHealthDemoState._energy,
                    const Color(0xff901fdc),
                    '171',
                    'kcal',
                  ),
                ],
              ),
            ),
          ),
          const Flexible(
            flex: 2,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _GalaxyHealthDemoState._activity,
            ),
          ),
        ],
      ),
    );
  }

  Widget _mindActivities() {
    final theme = OneUiTheme.of(context);
    return _DashboardTile(
      shape: _healthTopicCardShape,
      title: '마음챙김',
      bottomPadding: 50 / 3,
      background: const Align(
        alignment: AlignmentDirectional.topEnd,
        child: Padding(
          padding: EdgeInsets.all(18),
          child: OneUiIcon(OneUiIcons.chevronRight, size: 18),
        ),
      ),
      onTap: () => _showInfo('마음챙김', '이번 주에 기분 기록 3회, 호흡 2회, 명상 1회를 마쳤어요.'),
      child: Row(
        children: [
          for (final (label, art, detail) in const [
            ('기분 기록', _HealthArt.mood, '오늘 아침 기분은 편안함이었어요.'),
            ('호흡', _HealthArt.breath, '지난 호흡 연습은 2분 동안 진행했어요.'),
            ('명상', _HealthArt.meditation, '마지막으로 5분 동안 짧은 명상을 했어요.'),
          ]) ...[
            if (art != _HealthArt.mood) const SizedBox(width: 10),
            Expanded(
              child: OneUiTappable(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _showInfo(label, detail),
                child: OneUiContainer(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  color: theme.colorScheme.onSurface.withValues(alpha: .12),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minHeight: 97),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: AlignmentDirectional.topEnd,
                        child: CustomPaint(
                          size: const Size.square(60),
                          painter: _HealthPainter(art),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          10,
                          4,
                          4,
                          12,
                        ),
                        child: Text(
                          label,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _quietMoment({required bool evening}) {
    final name = evening ? '해 질 무렵' : '숲속 산책';
    final message = evening
        ? '노을이 지는 바닷가에서 파도 소리를 상상해 보세요.'
        : '나무 사이로 부는 바람과 발아래 낙엽 소리를 떠올려 보세요.';
    return _DashboardTile(
      shape: _healthTopicCardShape,
      title: '오늘의 명상',
      onTap: () => _showInfo(name, message),
      bottomPadding: 50 / 3,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: CustomPaint(
              painter: _PillarPainter(
                evening ? _PillarArt.sunset : _PillarArt.forest,
              ),
              child: Container(
                width: 97,
                height: 97,
                alignment: Alignment.bottomLeft,
                padding: const EdgeInsets.all(10),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: OneUiColors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}

enum _PillarArt { watch, star, pulse, spiral, nutrients, glass, sunset, forest }

class _PillarPainter extends CustomPainter {
  const _PillarPainter(this.art);
  final _PillarArt art;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..strokeCap = StrokeCap.round;
    void shade(int light, int dark, {double width = 0}) {
      ink
        ..style = width > 0 ? PaintingStyle.stroke : PaintingStyle.fill
        ..strokeWidth = width
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(light), Color(dark)],
        ).createShader(const Rect.fromLTWH(0, 0, 96, 88));
    }

    void rings(Offset center, double radius) {
      ink
        ..color = const Color(0x26ffffff)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      for (final r in [radius, radius + 22]) {
        canvas.drawCircle(center, r, ink);
      }
      ink.color = OneUiColors.white;
    }

    canvas.save();
    canvas.translate((size.width - 108).clamp(0, double.infinity), 0);
    switch (art) {
      case _PillarArt.sunset:
      case _PillarArt.forest:
        final evening = art == _PillarArt.sunset;
        final bounds = Offset.zero & size;
        ink.shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: evening
              ? const [Color(0xff273868), Color(0xffed9d6c), Color(0xff14273d)]
              : const [Color(0xffb3cb85), Color(0xff719748), Color(0xff153833)],
        ).createShader(bounds);
        canvas.drawRect(bounds, ink);
        ink.shader = null;
        if (evening) {
          _glow(canvas, const Rect.fromLTWH(0, 10, 107, 51), 0xfffec879);
          for (var i = 0; i < 32; i++) {
            final x = i * 37 % 98.0;
            final y = 12 + i * 29 % 23.0;
            _glow(canvas, Rect.fromLTWH(x - 12, y, 32, 4), 0x55494165);
          }
          canvas.drawCircle(
            const Offset(58, 40),
            5,
            ink..color = const Color(0xffffe4a2),
          );
          canvas.drawRect(
            const Rect.fromLTWH(0, 42, 97, 55),
            ink..color = const Color(0xff283451),
          );
          for (var i = 0; i < 90; i++) {
            final x = i * 73 % 97.0;
            final y = 42 + i * 13 % 48.0;
            canvas.drawLine(
              Offset(x, y),
              Offset(x + 8, y),
              ink
                ..color = (x - 57).abs() < 8
                    ? const Color(0x88f1b470)
                    : const Color(0x445c6d92),
            );
          }
        } else {
          // The dark bridge and its reflection separate the layered canopy
          // from the water. Tiny flecks break up the silhouettes.
          for (var i = 0; i < 34; i++) {
            final x = i * 31 % 107.0;
            final y = i * 17 % 28.0;
            canvas.drawLine(
              Offset(x, 0),
              Offset(x - 5, 57),
              ink
                ..color = const Color(0x99523b23)
                ..strokeWidth = 1 + i % 3.0,
            );
            canvas.drawOval(
              Rect.fromLTWH(x - 7, y - 16, 15, 34),
              ink
                ..color = i.isEven
                    ? const Color(0xc930621a)
                    : const Color(0x99568822),
            );
          }
          _grain(canvas, const Rect.fromLTWH(0, 0, 97, 40), 650, [
            0x99508822,
            0x997f9b26,
            0x553d5b0f,
            0x88cfdd5f,
          ], 2.2);
          for (var i = 0; i < 17; i++) {
            final x = i * 47 % 100.0;
            final y = 10 + i * 13 % 31.0;
            canvas.drawLine(
              Offset(x, 0),
              Offset(x - 3, y),
              ink
                ..color = const Color(0x77568822)
                ..strokeWidth = 2,
            );
            _grain(canvas, Rect.fromLTWH(x - 4, 0, 5, y), 20, [
              0xaac3cd34,
              0xaaa9c345,
            ], 1.5);
          }
          canvas.drawRect(
            const Rect.fromLTWH(0, 58, 97, 39),
            ink..color = const Color(0xff59671e),
          );
          for (var i = 0; i < 65; i++) {
            final x = i * 57 % 98.0;
            final y = 59 + i * 19 % 25.0;
            canvas.drawLine(
              Offset(x, y),
              Offset(x + 8, y),
              ink
                ..color = i.isEven
                    ? const Color(0x55bfcd44)
                    : const Color(0x55332b18)
                ..strokeWidth = 1,
            );
          }
          for (final y in [55.0, 62.0]) {
            canvas.drawPath(
              Path()
                ..moveTo(7, y)
                ..quadraticBezierTo(44, y - 12, 86, y),
              ink
                ..style = PaintingStyle.stroke
                ..color = const Color(0xff322923)
                ..strokeWidth = 2,
            );
          }
          for (var i = 0; i < 7; i++) {
            final x = 11 + i * 12.0;
            final y = 49 + (x - 47) * (x - 47) / 250;
            canvas.drawLine(
              Offset(x, y),
              Offset(x, y + 7),
              ink..strokeWidth = 1,
            );
          }
        }
        _grain(canvas, bounds, 180, [0x25ffffff, 0x15111111], .65);
        canvas.drawRect(
          bounds,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x00000000), Color(0x70000000)],
              stops: [.54, 1],
            ).createShader(bounds),
        );
      case _PillarArt.watch:
        const center = Offset(48, 57);
        rings(center, 55);
        shade(0xff4ce6c0, 0xff006851);
        canvas.drawCircle(center, 34, ink);
        shade(0xff31c79e, 0xff139578);
        canvas.drawCircle(center, 30.5, ink);
        _glow(canvas, const Rect.fromLTWH(40, 24, 44, 51), 0xb2006550);
        shade(0xff35c5a4, 0xff006955, width: 5);
        canvas.drawLine(const Offset(71, 36), const Offset(75, 32), ink);
        shade(0xff35c5a4, 0xff006955, width: 6);
        canvas.drawLine(const Offset(39, 16), const Offset(57, 16), ink);
        canvas.drawLine(const Offset(48, 16), const Offset(48, 24), ink);
        ink
          ..shader = null
          ..color = const Color(0xff05614e)
          ..strokeWidth = 3;
        canvas.drawLine(const Offset(48, 38), center, ink);
        canvas.drawCircle(center, 3, ink);
      case _PillarArt.star:
        canvas.translate(108 - size.width, 0);
        _nightSky(canvas, size, coaching: true);
      case _PillarArt.pulse:
        const center = Offset(58, 40);
        rings(center, 58);
        _glow(canvas, const Rect.fromLTWH(-27, -42, 175, 155), 0xaaff193f);
        canvas.translate(58, 48);
        canvas.scale(.76);
        canvas.drawPath(
          _roundedHeart,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(0, -.25),
              radius: .6,
              colors: [Color(0xfffa1641), Color(0xffe30031), Color(0xffac0027)],
            ).createShader(_roundedHeart.getBounds()),
        );
        canvas.clipPath(_roundedHeart);
        for (final x in [-26.0, 18.0]) {
          _glow(canvas, Rect.fromLTWH(x - 19, -40, 36, 24), 0xaaff827e);
        }
      case _PillarArt.spiral:
        final coil = Path()
          ..moveTo(18, -6)
          ..cubicTo(12, 44, 64, 34, 49, 14)
          ..cubicTo(30, -5, 4, 53, 43, 64)
          ..cubicTo(79, 73, 66, 25, 45, 47)
          ..cubicTo(24, 78, 101, 109, 97, 68)
          ..cubicTo(94, 39, 42, 84, 110, 94);
        final length = coil.computeMetrics().first;
        final sections = [0.0, .16, .34, .5, .65, .8, 1.0];
        // Offset the shading at each crossing to put the front loop in relief.
        for (var i = 0; i < sections.length - 1; i++) {
          final segment = length.extractPath(
            length.length * sections[i],
            length.length * sections[i + 1],
          );
          final bounds = segment.getBounds();
          final colors = i < 2
              ? const [Color(0xff87ba1c), Color(0xfff6e835), Color(0xffb6ac10)]
              : i < 4
              ? const [Color(0xffc6870a), Color(0xffffdd00), Color(0xfff1b100)]
              : const [Color(0xffbf6200), Color(0xffffa300), Color(0xfff27800)];
          ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 7
            ..shader = LinearGradient(
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
              colors: colors,
            ).createShader(bounds);
          canvas.drawPath(segment, ink);
          canvas.drawPath(
            segment.shift(const Offset(0, -1.3)),
            Paint()
              ..strokeWidth = 2.5
              ..strokeCap = StrokeCap.round
              ..style = PaintingStyle.stroke
              ..color = const Color(0x28fff7a1),
          );
        }
      case _PillarArt.nutrients:
        canvas.save();
        canvas.translate(10, 58);
        final bead = Path()..moveTo(0, -15);
        for (final point in const [
          Offset(6, -10),
          Offset(14, -6),
          Offset(12, 1),
          Offset(12, 8),
          Offset(5, 11),
          Offset(0, 15),
          Offset(-6, 11),
          Offset(-13, 8),
          Offset(-12, 0),
          Offset(-13, -7),
          Offset(-6, -10),
          Offset(0, -15),
        ]) {
          bead.lineTo(point.dx, point.dy);
        }
        canvas.drawPath(
          bead,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-.45, -.40),
              radius: .85,
              colors: [Color(0xff14afff), Color(0xff087af4)],
            ).createShader(bead.getBounds()),
        );
        canvas.restore();
        final molecule = Path()
          ..moveTo(-15, -2)
          ..cubicTo(-9, 27, 19, 12, 17, 29)
          ..cubicTo(11, 63, 58, 75, 62, 41)
          ..cubicTo(66, 12, 30, 21, 31, 8)
          ..lineTo(31, -3)
          ..close();
        canvas.drawPath(
          molecule,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xff009aff), Color(0xff005fff), Color(0xff0661f2)],
            ).createShader(molecule.getBounds()),
        );
        canvas.save();
        canvas.clipPath(molecule);
        _glow(canvas, const Rect.fromLTWH(17, 10, 50, 49), 0xff00aaff);
        _glow(canvas, const Rect.fromLTWH(-9, -20, 45, 36), 0xff22c5ff);
        canvas.restore();
        final capsule = Path()
          ..moveTo(105, -10)
          ..lineTo(85, 21);
        ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 31
          ..shader = const LinearGradient(
            colors: [Color(0xff86cbfd), Color(0xffe3f8ff), Color(0xffa2caff)],
          ).createShader(const Rect.fromLTWH(68, 0, 39, 38));
        canvas.drawPath(capsule, ink);
        canvas.drawPath(
          capsule,
          Paint()
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 6
            ..style = PaintingStyle.stroke
            ..color = const Color(0xff0092df),
        );
      case _PillarArt.glass:
        const rim = Rect.fromLTWH(14, 7, 65, 12);
        final cup = Path()
          ..moveTo(14, 13)
          ..lineTo(23, 93)
          ..quadraticBezierTo(46, 99, 70, 93)
          ..lineTo(79, 13)
          ..close();
        canvas.drawOval(rim, Paint()..color = const Color(0x450054a9));
        final bounds = cup.getBounds();
        canvas.save();
        canvas.clipPath(cup);
        canvas.drawPath(cup, Paint()..color = const Color(0x40005cbc));
        for (final front in [false, true]) {
          final liquid = Path()..moveTo(18, 39);
          if (front) {
            liquid
              ..lineTo(19, 55)
              ..cubicTo(52, 76, 60, 26, 75, 37);
          } else {
            liquid.cubicTo(34, 28, 44, 64, 74, 48);
          }
          liquid
            ..lineTo(69, 92)
            ..lineTo(24, 92)
            ..close();
          canvas.drawPath(
            liquid,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: front
                    ? const [
                        Color(0xff0b67ce),
                        Color(0xff0835ce),
                        Color(0xff08219a),
                      ]
                    : const [Color(0xff0872c0), Color(0xff0039c4)],
              ).createShader(liquid.getBounds()),
          );
        }
        canvas.drawRect(
          bounds,
          Paint()
            ..shader = const LinearGradient(
              colors: [
                Color(0x1140abff),
                Color(0x5585f2ff),
                Color(0x000073ff),
                Color(0x4430d5ff),
              ],
              stops: [0, .34, .73, 1],
            ).createShader(bounds),
        );
        canvas.restore();
        final edge = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.25
          ..color = const Color(0x629eeaff);
        canvas.drawPath(cup.computeMetrics().first.extractPath(0, 210), edge);
        canvas.drawOval(rim, edge);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PillarPainter oldDelegate) => oldDelegate.art != art;
}
