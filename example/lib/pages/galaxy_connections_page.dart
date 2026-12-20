import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

/// Korean Connections layout measured on an SM-S931N running One UI 9.
class GalaxyConnectionsPage extends StatefulWidget {
  const GalaxyConnectionsPage({super.key});

  @override
  State<GalaxyConnectionsPage> createState() => _GalaxyConnectionsPageState();
}

class _GalaxyConnectionsPageState extends State<GalaxyConnectionsPage> {
  static const _toolbarHeight = 60.0;
  ScrollController? _scroll;
  bool _wifi = true, _bluetooth = true, _nfc = true, _flightMode = false;

  double _viewingHeight(BuildContext context) =>
      (MediaQuery.sizeOf(context).height * .24275).clamp(72.0, 240.0);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Settings opens with the toolbar collapsed. Pulling down reveals the title.
    _scroll ??= OneUiHeaderScrollController(
      initialScrollOffset: _viewingHeight(context),
    );
  }

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  Widget _row(
    String title, {
    String? subtitle,
    bool? value,
    ValueChanged<bool>? onChanged,
    double minHeight = 53,
  }) {
    final theme = OneUiTheme.of(context);
    return OneUiListTile(
      titleWidget: Text(
        title,
        style: TextStyle(
          fontSize: 17,
          height: subtitle == null ? null : 1.05,
          color: theme.isDark ? const Color(0xFFFCFCFF) : null,
        ),
      ),
      subtitleWidget: subtitle == null
          ? null
          : Transform.translate(
              offset: const Offset(0, 2),
              child: Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.05,
                  color: theme.isDark
                      ? const Color(0xFF578FFF)
                      : const Color(0xFF2E65D4),
                ),
              ),
            ),
      padding: const EdgeInsetsDirectional.fromSTEB(18, 3, 13, 3),
      minHeight: minHeight,
      trailingGap: 4,
      showVerticalDivider: value != null,
      trailing: value == null
          ? null
          : OneUiSwitch(
              compact: true,
              value: value,
              onChanged: onChanged,
              semanticsLabel: title,
            ),
    );
  }

  Widget _group(List<Widget> rows) => OneUiCardGroup(
    dividerIndent: 16,
    dividerEndIndent: 16,
    dividerThickness: 1 / MediaQuery.devicePixelRatioOf(context),
    children: rows,
  );

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    return OneUiTheme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          background: theme.isDark ? null : const Color(0xFFF3F3F5),
          divider: theme.isDark ? const Color(0xFF3A3A3D) : null,
        ),
      ),
      child: OneUiScaffold(
        body: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: CustomScrollView(
            controller: _scroll,
            physics: OneUiHeaderScrollPhysics(
              collapseExtent: _viewingHeight(context),
            ),
            slivers: [
              OneUiSliverAppBar(
                title: '연결',
                controlsBelowHeader: true,
                expandedHeight: _toolbarHeight + _viewingHeight(context),
                collapsedHeight: _toolbarHeight,
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                sliver: SliverList.list(
                  children: [
                    _group([
                      _row(
                        'Wi-Fi',
                        subtitle: _wifi ? 'Galaxy Wi-Fi' : null,
                        value: _wifi,
                        onChanged: (v) => setState(() => _wifi = v),
                        minHeight: _wifi ? 65.33 : 52,
                      ),
                      _row(
                        '블루투스',
                        subtitle: _bluetooth ? '샘플 스마트워치' : null,
                        value: _bluetooth,
                        onChanged: (v) => setState(() => _bluetooth = v),
                        minHeight: _bluetooth ? 65 : 52,
                      ),
                      _row(
                        'NFC 및 비접촉 결제',
                        value: _nfc,
                        onChanged: (v) => setState(() => _nfc = v),
                        minHeight: 51.25,
                      ),
                    ]),
                    const SizedBox(height: 20),
                    _group([
                      _row(
                        '비행기 탑승 모드',
                        value: _flightMode,
                        onChanged: (v) => setState(() => _flightMode = v),
                        minHeight: 52,
                      ),
                    ]),
                    const SizedBox(height: 20),
                    _group([
                      _row('SIM 관리자', minHeight: 52),
                      _row('모바일 네트워크', minHeight: 54.58),
                      _row('데이터 사용', minHeight: 51.25),
                      _row('모바일 핫스팟 및 테더링', minHeight: 54.58),
                    ]),
                    const SizedBox(height: 20),
                    _group([
                      _row('해외 로밍', minHeight: 52),
                      _row('기타 연결 설정', minHeight: 51.25),
                    ]),
                    const SizedBox(height: 20),
                    OneUiCard(
                      color: Color.alphaBlend(
                        theme.colorScheme.primary.withValues(
                          alpha: theme.isDark ? .15 : .09,
                        ),
                        theme.colorScheme.background,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 20,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '다른 기능을 찾고 있나요?',
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 10),
                          for (final link in [
                            '삼성 클라우드',
                            '보안 Wi-Fi',
                            '모바일 네트워크 설정 초기화',
                            'Windows와 연결',
                            'Android Auto',
                            '퀵 셰어',
                          ])
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Text(
                                link,
                                style: theme.textTheme.bodyEmphasised.copyWith(
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
