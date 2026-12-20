part of 'galaxy_settings_health.dart';

extension _HealthQuickAdd on _GalaxyHealthDemoState {
  Future<void> _quickAdd() async {
    final label = await pushGalaxyScreen<String>(
      context,
      const _QuickAddPage(),
    );
    if (!mounted || label == null) return;
    if (label == '물') {
      await _addRecord();
    } else if (label.endsWith('스캔')) {
      _showInfo(label, '예제에서는 카메라를 켜거나 건강 정보를 읽지 않아요.');
    } else {
      _showInfo(label, '기록 화면을 미리 보고 있어요. 실제 건강 데이터에는 저장되지 않아요.');
    }
  }
}

class _QuickAddPage extends StatelessWidget {
  const _QuickAddPage();

  static const _bedtime = OneUiIconData(
    name: 'Bed and clock',
    paths: [
      'M2 9 V21 M2 18 H21 V21',
      'M4.5 16.5 V15 Q4.5 12.5 7 12.5 H19 Q22 12.5 22 15 V16.5 Z',
      'M12.2 11.2 C9 2.3 21 -1.3 23.6 6.2 Q24.7 9.9 22.3 12.8 '
          'Q21.1 11.2 19.1 11.2 Z M17 5 Q17 4 18.3 5 V7 H20 '
          'Q21 7.6 20 8.3 H17.6 Q17 8.3 17 7.7 Z',
    ],
    strokePathIndices: [0],
    strokeWidth: 1.7,
    fillEvenOdd: true,
  );
  static const _mood = OneUiIconData(
    name: 'Seated figure',
    paths: [
      'M9.4 4 C9.4 .4 14.6 .4 14.6 4 S9.4 7.6 9.4 4 Z '
          'M8 14.4 C4.5 6.4 19.5 6.4 16 14.4 Q15 16.2 17 15.4 '
          'C25 11.5 22 22.5 12 22.5 S-1 11.5 7 15.4 Q9 16.2 8 14.4 Z',
    ],
  );
  static const _cycle = OneUiIconData(
    name: 'Flower',
    paths: [
      'M9.5 9.3 L9 6 C8.5 1.2 15.5 1.2 15 6 L14.5 9.3 L17.7 7.8 '
          'C22.2 5.9 23.9 12.7 19.5 13.4 L16 14 L18.4 16.6 '
          'C21.4 20.2 15.9 24 13.8 20 L12 16.7 L10.2 20 '
          'C8.1 24 2.6 20.2 5.6 16.6 L8 14 L4.5 13.4 '
          'C.1 12.7 1.8 5.9 6.3 7.8 Z '
          'M10.2 12.7 C10.2 10.3 13.8 10.3 13.8 12.7 S10.2 15.1 10.2 12.7 Z',
    ],
    fillEvenOdd: true,
  );
  static const _glass = OneUiIconData(
    name: 'Full glass',
    paths: [
      'M3.7 3.3 Q4.5 1.2 5.5 3.3 L5.8 5.2 H18.2 L18.5 3.3 '
          'Q19.5 1.2 20.3 3.3 L18.7 18 C18.3 22.2 5.7 22.2 5.3 18 Z',
    ],
  );
  static const _medicine = OneUiIconData(
    name: 'Medicine',
    paths: [
      'M4.3 11.8 L11.8 4.3 C17 -1 25 7 19.7 12.2 L12.2 19.7 '
          'C7 25 -1 17 4.3 11.8 Z M9 9 L15 15 L18.6 11.3 '
          'C22.4 7.4 16.6 1.6 12.7 5.4 Z',
    ],
    fillEvenOdd: true,
  );
  static const _glucose = OneUiIconData(
    name: 'Blood glucose',
    paths: [
      'M8.7 2.8 Q10 1 11.3 2.8 L17 11.1 L13.5 13.1 Q12.3 13.8 12.3 15 '
          'V19.4 Q12.3 20.5 13.5 21.2 C6 24.6 -.3 16.7 3.6 10.4 Z',
      'M14 15.3 L17.8 13.1 L21.7 15.3 V19.8 L17.8 22 L14 19.8 Z',
    ],
  );
  static const _pressure = OneUiIconData(
    name: 'Blood pressure',
    paths: [
      'M11.6 5.2 C5.6 -1.2 -5 10.1 11.4 20.8 Q12 21.1 12.4 20.8 '
          'C7.7 14.2 14.5 6.3 20.8 10.5 C21.2 3.7 15.2 .7 11.6 5.2 Z',
      'M12 15.9 C12 9.3 22 9.3 22 15.9 S12 22.5 12 15.9 Z '
          'M17 14.3 L18.5 12.9 Q20 12.4 19.8 14.1 L18.5 15.6 '
          'C18.5 18.3 15.1 18.2 15.3 15.8 Q15.5 14.4 17 14.3 Z',
    ],
    fillEvenOdd: true,
  );
  static const _scale = OneUiIconData(
    name: 'Scale',
    paths: [
      'M1.5 10 Q.3 8.3 2 7.6 Q12 3 22 7.6 Q23.7 8.3 22.5 10 '
          'L17.9 16.8 Q17.2 18 15.9 17.3 L13 16.4 V12 '
          'C13 10.4 11 10.4 11 12 V16.4 L8.1 17.3 Q6.8 18 6.1 16.8 Z',
    ],
  );
  static const _scanFrame = OneUiIconData(
    name: 'Scan corners',
    paths: [
      'M7.5 3.8 H6 Q3.8 3.8 3.8 6 V7.5 M16.5 3.8 H18 Q20.2 3.8 20.2 6 V7.5 '
          'M7.5 20.2 H6 Q3.8 20.2 3.8 18 V16.5 M16.5 20.2 H18 Q20.2 20.2 20.2 18 V16.5',
    ],
    strokePathIndices: [0],
  );
  static const _scanners = [
    ('약 스캔', _medicine),
    ('혈압 스캔', _pressure),
    ('혈당 스캔', _glucose),
  ];
  static const _manual = [
    ('운동', OneUiAppTabIcons.healthActivitySelected, 19.0),
    ('수면 시간', _bedtime, 18.0),
    ('기분', _mood, 18.0),
    ('생리 기간', _cycle, 18.0),
    ('음식', OneUiAppTabIcons.healthDietSelected, 20.0),
    ('물', _glass, 18.0),
    ('체중', _scale, 18.0),
    ('혈당', _glucose, 18.0),
    ('약', _medicine, 18.0),
    ('혈압', _pressure, 18.0),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final dark = theme.isDark;
    final highContrast = MediaQuery.highContrastOf(context);
    final night = dark && !highContrast;
    final ink = theme.colorScheme.onSurface;
    final surface = theme.colorScheme.containerBackground;
    final large = MediaQuery.textScalerOf(context).scale(14) > 18;
    Widget caption(String text) => Container(
      constraints: const BoxConstraints(minHeight: 55 / 3),
      alignment: AlignmentDirectional.centerStart,
      padding: const EdgeInsetsDirectional.only(start: 18),
      child: Text(
        text,
        style: theme.textTheme.body.copyWith(
          fontSize: 13,
          height: 55 / 39,
          fontWeight: FontWeight.w600,
          color: highContrast
              ? ink
              : night
              ? const Color(0xffa3a3a7)
              : theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
    Widget scanIcon(OneUiIconData icon) {
      final symbol = Stack(
        alignment: Alignment.center,
        children: [
          OneUiIcon(_scanFrame, size: 18, color: ink),
          OneUiIcon(icon, size: 11.5, color: ink),
        ],
      );
      if (highContrast) return symbol;
      return ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: const LinearGradient(
          begin: Alignment(-.66, .2),
          end: Alignment(.86, -.26),
          stops: [0, .6, 1],
          colors: [Color(0xff8f74ff), Color(0xff3e85fb), Color(0xff86e4e4)],
        ).createShader,
        child: symbol,
      );
    }

    Widget scanner(String label, OneUiIconData icon) => OneUiTappable(
      onTap: () => Navigator.pop(context, label),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: large ? 148 : 100,
        constraints: const BoxConstraints(minHeight: 80),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: surface,
          boxShadow: [
            BoxShadow(
              color: Color(dark ? 0x52000000 : 0x26000000),
              blurRadius: 12,
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            scanIcon(icon),
            const SizedBox(height: 7),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.caption.copyWith(
                fontSize: 11,
                height: 46 / 33,
                fontWeight: FontWeight.w600,
                color: night ? const Color(0xfffcfcff) : ink,
              ),
            ),
          ],
        ),
      ),
    );
    Widget option((String, OneUiIconData, double) model) {
      final (label, icon, size) = model;
      return OneUiTappable(
        onTap: () => Navigator.pop(context, label),
        borderRadius: OneUiRadius.pillBorder,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(dark ? 0xff353537 : 0xffebebef),
                ),
                child: OneUiIcon(
                  icon,
                  size: size,
                  color: highContrast
                      ? ink
                      : Color(dark ? 0xffb7b7bb : 0xff57575c),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.body.copyWith(
                    color: night ? const Color(0xffe9e9ec) : ink,
                    fontSize: 14,
                    height: 59 / 42,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return GalaxyScreen(
      title: '빠른 추가',
      insetToolbar: true,
      titleStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
      backdrop: highContrast
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                gradient: dark
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0, .34, .60, .76, .84, .95, 1],
                        colors: [
                          Color(0xff171619),
                          Color(0xff1e1b1e),
                          Color(0xff1a1821),
                          Color(0xff1a1e39),
                          Color(0xff1b203b),
                          Color(0xff1f191e),
                          Color(0xff20191d),
                        ],
                      )
                    : const RadialGradient(
                        center: Alignment(-.25, .48),
                        radius: 1.1,
                        colors: [
                          Color(0xffd6e4ff),
                          Color(0xfff6eded),
                          Color(0xfff3f3f5),
                        ],
                      ),
              ),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 24),
        children: [
          caption('카메라로 기록'),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsetsDirectional.fromSTEB(7, 8, 7, 14),
            child: Row(
              spacing: 5,
              children: [
                for (final (label, icon) in _scanners) scanner(label, icon),
              ],
            ),
          ),
          const SizedBox(height: 16),
          caption('직접 기록'),
          const SizedBox(height: 8),
          OneUiContainer(
            color: surface,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(26)),
            ),
            padding: const EdgeInsetsDirectional.fromSTEB(18, 13, 18, 13),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final single = large || constraints.maxWidth < 246;
                return Column(
                  spacing: single ? 2 : 18,
                  children: [
                    if (single)
                      for (final item in _manual) option(item)
                    else
                      for (var i = 0; i < _manual.length; i += 2)
                        Row(
                          children: [
                            Expanded(child: option(_manual[i])),
                            Expanded(child: option(_manual[i + 1])),
                          ],
                        ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
