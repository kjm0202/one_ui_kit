import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../gallery_l10n.dart';
import '../gallery_page.dart';
import 'controls.dart';
import 'registry.dart';
import 'sample_panel.dart';

class FeedbackExamples extends StatefulWidget {
  const FeedbackExamples(this.sample, {super.key, this.variant});
  final Sample sample;
  final SampleVariant? variant;
  @override
  State<FeedbackExamples> createState() => _FeedbackExamplesState();
}

enum _Badge { dot, count, label }

enum _Indicator { both, circle, bar }

class _FeedbackExamplesState extends State<FeedbackExamples> {
  late _Indicator indicator = widget.variant == SampleVariant.linear
      ? _Indicator.bar
      : _Indicator.both;
  bool system = false, indeterminate = false;
  OneUiToastActionStyle action = OneUiToastActionStyle.pill;
  _Badge kind = _Badge.count;
  int count = 3, refreshes = 0;
  double progress = .45, steps = .75, activity = .6, calories = .9;

  Widget _value(String label, double value, ValueChanged<double>? change) =>
      GalleryCardBlock(
        child: Column(
          children: [
            GalleryShowcaseLabel(
              title: label,
              value: change == null
                  ? GalleryL10n.of(context).t('Loading…', '불러오는 중…')
                  : '${(100 * value).round()}%',
            ),
            ExcludeSemantics(
              excluding: change == null,
              child: OneUiSlider(
                value: value,
                semanticLabel: label,
                onChanged: change,
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = GalleryL10n.of(context);
    switch (widget.sample) {
      case Sample.toast:
        final message = l.t('Hello from One UI!', 'One UI에서 인사드려요!');
        final style = system ? OneUiToastStyle.system : OneUiToastStyle.inApp;
        return SamplePanel(
          api: widget.sample.api,
          preview: OneUiButton(
            label: l.t('Show toast', '토스트 표시'),
            onPressed: () => showOneUiToast(
              context: context,
              message: message,
              style: style,
            ),
          ),
          options: [
            ToggleControl(
              l.t('System style', '시스템 스타일'),
              system,
              (v) => setState(() => system = v),
            ),
          ],
          code:
              '''showOneUiToast(
  context: context,
  message: ${literal(message)},
  style: OneUiToastStyle.${style.name},
)''',
        );
      case Sample.snackbar:
        final message = l.t('Item archived', '항목을 보관했습니다');
        final undo = l.t('Undo', '실행 취소');
        final restored = l.t('Restored', '복원됨');
        return SamplePanel(
          api: widget.sample.api,
          preview: OneUiButton(
            label: l.t('Show snackbar', '스낵바 표시'),
            onPressed: () => showOneUiSnackbar(
              context: context,
              message: message,
              actionLabel: undo,
              actionStyle: action,
              onActionPressed: () {
                if (context.mounted) {
                  showOneUiToast(context: context, message: restored);
                }
              },
            ),
          ),
          options: [
            ChoiceControl(
              label: l.t('Action', '액션'),
              value: action,
              values: OneUiToastActionStyle.values,
              name: (v) => v == OneUiToastActionStyle.pill
                  ? l.t('Pill', '필')
                  : l.t('Text', '텍스트'),
              onChanged: (v) => setState(() => action = v),
            ),
          ],
          code:
              '''showOneUiSnackbar(
  context: context,
  message: ${literal(message)},
  actionLabel: ${literal(undo)},
  actionStyle: OneUiToastActionStyle.${action.name},
  onActionPressed: () {
    if (context.mounted) {
      showOneUiToast(context: context, message: ${literal(restored)});
    }
  },
)''',
        );
      case Sample.badge:
        final name = l.t('Increase badge count', '배지 숫자 늘리기');
        final fresh = l.t('New', '새 알림');
        return SamplePanel(
          api: widget.sample.api,
          preview: switch (kind) {
            _Badge.dot => OneUiBadge(
              semanticLabel: fresh,
              child: const OneUiIcon(OneUiIcons.notifications, size: 30),
            ),
            _Badge.count => OneUiIconButton(
              icon: OneUiIcons.mail,
              iconSize: 30,
              badge: OneUiBadge(count: count),
              onPressed: () => setState(() => count++),
              tooltip: name,
            ),
            _Badge.label => const OneUiBadge(
              label: 'NEW',
              child: OneUiIcon(OneUiIcons.apps, size: 30),
            ),
          },
          options: [
            ChoiceControl(
              label: l.t('Type', '종류'),
              values: _Badge.values,
              value: kind,
              name: (v) => [
                l.t('Dot', '점'),
                l.t('Count', '숫자'),
                l.t('Label', '라벨'),
              ][v.index],
              onChanged: (v) => setState(() => kind = v),
            ),
          ],
          code: switch (kind) {
            _Badge.dot =>
              '''OneUiBadge(
  semanticLabel: ${literal(fresh)},
  child: const OneUiIcon(OneUiIcons.notifications, size: 30),
)''',
            _Badge.count =>
              '''OneUiIconButton(
  icon: OneUiIcons.mail,
  iconSize: 30,
  badge: OneUiBadge(count: $count),
  tooltip: ${literal(name)},
  onPressed: () {},
)''',
            _Badge.label =>
              '''const OneUiBadge(
  label: 'NEW',
  child: OneUiIcon(OneUiIcons.apps, size: 30),
)''',
          },
        );
      case Sample.progress:
        final value = indeterminate ? null : progress;
        final circular = l.t('Circular progress', '원형 진행 표시기');
        final linear = l.t('Linear progress', '선형 진행 표시기');
        final circle =
            'OneUiCircularProgressIndicator(value: $value, semanticsLabel: ${literal(circular)})';
        final bar =
            'OneUiLinearProgressIndicator(value: $value, semanticsLabel: ${literal(linear)})';
        return SamplePanel(
          api: indicator == _Indicator.bar
              ? SampleVariant.linear.api
              : widget.sample.api,
          preview: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (indicator != _Indicator.bar)
                OneUiCircularProgressIndicator(
                  value: value,
                  semanticsLabel: circular,
                ),
              if (indicator == _Indicator.both) const SizedBox(height: 20),
              if (indicator != _Indicator.circle)
                OneUiLinearProgressIndicator(
                  value: value,
                  semanticsLabel: linear,
                ),
            ],
          ),
          options: [
            ChoiceControl(
              label: l.t('Type', '종류'),
              values: _Indicator.values,
              value: indicator,
              name: (v) => switch (v) {
                _Indicator.both => l.t('Both', '모두'),
                _Indicator.circle => l.t('Circular', '원형'),
                _Indicator.bar => l.t('Linear', '선형'),
              },
              onChanged: (v) => setState(() => indicator = v),
            ),
            ToggleControl(
              l.t('Indeterminate animation', '불확정 애니메이션'),
              indeterminate,
              (v) => setState(() => indeterminate = v),
            ),
            _value(
              l.t('Progress', '진행률'),
              progress,
              indeterminate ? null : (v) => setState(() => progress = v),
            ),
          ],
          code: switch (indicator) {
            _Indicator.circle => circle,
            _Indicator.bar => bar,
            _Indicator.both =>
              '''Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    $circle,
    const SizedBox(height: 20),
    $bar,
  ],
)''',
          },
        );
      case Sample.refresh:
        final text = l.t('Pull down to refresh', '아래로 당겨 새로고침');
        return SamplePanel(
          api: widget.sample.api,
          padding: EdgeInsets.zero,
          preview: SizedBox(
            height: 184,
            child: OneUiRefreshIndicator(
              onRefresh: () async {
                await Future<void>.delayed(const Duration(milliseconds: 700));
                if (mounted) setState(() => refreshes++);
              },
              child: ListView(
                primary: false,
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 42),
                  const OneUiIcon(OneUiIcons.arrowDown),
                  const SizedBox(height: 10),
                  Text('$text · $refreshes', textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
          code:
              '''SizedBox(
  height: 184,
  child: OneUiRefreshIndicator(
    onRefresh: () async {
      await Future<void>.delayed(const Duration(milliseconds: 700));
    },
    child: ListView(
      primary: false,
      physics: const AlwaysScrollableScrollPhysics(),
      children: [Text(${literal(text)})],
    ),
  ),
)''',
        );
      case Sample.rings:
        return SamplePanel(
          api: widget.sample.api,
          preview: OneUiActivityRings(
            steps: steps,
            activeTime: activity,
            calories: calories,
          ),
          options: [
            _value(
              l.t('Steps', '걸음 수'),
              steps,
              (v) => setState(() => steps = v),
            ),
            _value(
              l.t('Active time', '활동 시간'),
              activity,
              (v) => setState(() => activity = v),
            ),
            _value(
              l.t('Calories', '칼로리'),
              calories,
              (v) => setState(() => calories = v),
            ),
          ],
          code:
              '''OneUiActivityRings(
  steps: $steps,
  activeTime: $activity,
  calories: $calories,
)''',
        );
      default:
        throw ArgumentError.value(widget.sample);
    }
  }
}
