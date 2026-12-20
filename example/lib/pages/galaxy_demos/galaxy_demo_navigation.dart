import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

import '../../gallery_l10n.dart';

bool get showsGalleryReturn =>
    kIsWeb || defaultTargetPlatform != TargetPlatform.android;

/// Keeps the demo's outer navigation in the gallery, outside the app chrome.
class GalaxyDemoNavigation extends StatelessWidget {
  const GalaxyDemoNavigation({
    super.key,
    this.isLaunch = false,
    required this.child,
  });

  final bool isLaunch;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    void goBack() {
      if (ModalRoute.isCurrentOf(context) == true) Navigator.maybePop(context);
    }

    final content =
        isLaunch && showsGalleryReturn && ModalRoute.canPopOf(context) == true
        ? _GalleryReturnBar(onBack: goBack, child: child)
        : child;
    return Actions(
      actions: <Type, Action<Intent>>{
        // WidgetsApp maps Escape to DismissIntent. EditableText gets the
        // first chance to close its selection menu, and dialogs have their
        // own route focus and dismissal actions.
        DismissIntent: CallbackAction<DismissIntent>(onInvoke: (_) => goBack()),
      },
      child: FocusScope(autofocus: true, child: content),
    );
  }
}

class _GalleryReturnBar extends StatelessWidget {
  const _GalleryReturnBar({required this.onBack, required this.child});

  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = GalleryL10n.of(context);
    final colors = OneUiTheme.of(context).colorScheme;
    final window = MediaQuery.of(context);
    final label = l10n.t('Back to Gallery', '갤러리로 돌아가기');
    return ColoredBox(
      color: colors.background,
      child: SafeArea(
        left: false,
        right: false,
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: colors.divider)),
              ),
              child: SafeArea(
                top: false,
                bottom: false,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OneUiButton(
                    key: const ValueKey('galaxy-demo-exit'),
                    variant: OneUiButtonVariant.text,
                    icon: OneUiIcons.back,
                    label: label,
                    semanticsLabel: label,
                    foregroundColor: colors.onSurface,
                    onPressed: onBack,
                  ),
                ),
              ),
            ),
            // The return bar has already consumed the top padding. Preserve
            // the physical window insets for AppBarLayout's height calculation.
            Expanded(
              child: MediaQuery(
                data: window.copyWith(padding: window.padding.copyWith(top: 0)),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
