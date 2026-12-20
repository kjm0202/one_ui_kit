import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import 'galaxy_demos/galaxy_settings_switch_screen.dart';

/// Korean Connections layout measured on an SM-S931N running One UI 9.
class GalaxyConnectionsPage extends StatefulWidget {
  const GalaxyConnectionsPage({super.key});

  @override
  State<GalaxyConnectionsPage> createState() => _GalaxyConnectionsPageState();
}

class _GalaxyConnectionsPageState extends State<GalaxyConnectionsPage> {
  bool _wifi = true, _bluetooth = true, _nfc = true, _flightMode = false;

  Widget _row(
    String title, {
    String? subtitle,
    bool? value,
    ValueChanged<bool>? onChanged,
    bool restricted = false,
  }) {
    final theme = OneUiTheme.of(context);
    final tile = OneUiListTile(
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
      padding: restricted
          ? const EdgeInsetsDirectional.fromSTEB(18, 15, 18, 16)
          : EdgeInsetsDirectional.fromSTEB(
              MediaQuery.sizeOf(context).width < 251 ? 12 : 18,
              3,
              value == null ? 18 : 2,
              3,
            ),
      // The switch group overlays the separator. Plain preferences reserve
      // 3 px for the separator in OneUiCardGroup.settings at density 3.
      minHeight: value != null
          ? (subtitle == null ? 52 : 196 / 3)
          : restricted
          ? 163 / 3
          : 51,
    );
    if (value == null) return tile;
    return GalaxySettingsSwitchScreen(
      content: tile,
      label: title,
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _group(List<Widget> rows) => OneUiCardGroup.settings(children: rows);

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
        body: OneUiCollapsingList(
          title: '연결',
          adaptiveHeader: true,
          startCollapsed: true,
          showBack: true,
          children: [
            settingsSwitchGroup(context, [
              _row(
                'Wi-Fi',
                subtitle: _wifi ? 'Galaxy Wi-Fi' : null,
                value: _wifi,
                onChanged: (v) => setState(() => _wifi = v),
              ),
              _row(
                '블루투스',
                subtitle: _bluetooth ? '샘플 스마트워치' : null,
                value: _bluetooth,
                onChanged: (v) => setState(() => _bluetooth = v),
              ),
              _row(
                'NFC 및 비접촉 결제',
                value: _nfc,
                onChanged: (v) => setState(() => _nfc = v),
              ),
            ]),
            const SizedBox(height: 20),
            settingsSwitchGroup(context, [
              _row(
                '비행기 탑승 모드',
                value: _flightMode,
                onChanged: (v) => setState(() => _flightMode = v),
              ),
            ]),
            const SizedBox(height: 20),
            _group([
              _row('SIM 관리자'),
              _row('모바일 네트워크', restricted: true),
              _row('데이터 사용'),
              _row('모바일 핫스팟 및 테더링', restricted: true),
            ]),
            const SizedBox(height: 20),
            _group([_row('해외 로밍'), _row('기타 연결 설정')]),
            const SizedBox(height: 20),
            OneUiCard(
              // sec_relative_link_footerview_bg, over the page color.
              color: Color.alphaBlend(
                Color(theme.isDark ? 0x26387AFF : 0x14387AFF),
                theme.colorScheme.background,
              ),
              padding: const EdgeInsetsDirectional.fromSTEB(2, 20, 18, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 16),
                    child: Text(
                      '다른 기능을 찾고 있나요?',
                      style: theme.textTheme.labelLarge,
                    ),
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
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
          ],
        ),
      ),
    );
  }
}
