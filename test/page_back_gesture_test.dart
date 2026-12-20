import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

const _previous = ValueKey('previous');
const _front = ValueKey('front');

Future<void> _send(
  WidgetTester tester,
  String method, {
  double progress = 0,
  bool button = false,
  int edge = 0,
}) async {
  final channel = SystemChannels.backGesture;
  final message = channel.codec.encodeMethodCall(
    MethodCall(method, {
      'touchOffset': button ? null : [edge == 0 ? 5.0 : 795.0, 245.0],
      'progress': progress,
      'swipeEdge': edge,
    }),
  );
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    channel.name,
    message,
    (_) {},
  );
  await tester.pump();
}

Future<NavigatorState> _open(WidgetTester tester, {Widget? page}) async {
  final nav = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    OneUiApp(
      navigatorKey: nav,
      home: const SizedBox.expand(key: _previous),
    ),
  );
  nav.currentState!.push(
    OneUiPageRoute<void>(
      builder: (_) => SizedBox.expand(key: _front, child: page),
    ),
  );
  await tester.pumpAndSettle();
  return nav.currentState!;
}

Future<NavigatorState> _openNested(
  WidgetTester tester, {
  bool hidden = false,
}) async {
  final key = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    OneUiApp(
      home: IndexedStack(
        index: hidden ? 1 : 0,
        children: [
          Navigator(
            key: key,
            onGenerateRoute: (_) => OneUiPageRoute<void>(
              builder: (_) => const SizedBox.expand(key: _previous),
            ),
          ),
          const Text('Other tab'),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
  final nav = key.currentState!;
  nav.push(
    OneUiPageRoute<void>(builder: (_) => const SizedBox.expand(key: _front)),
  );
  await tester.pumpAndSettle();
  return nav;
}

void main() {
  testWidgets('back dismisses the root dialog before the nested page', (
    tester,
  ) async {
    final nav = await _openNested(tester);
    showOneUiDialog<void>(
      context: tester.element(find.byKey(_front)),
      builder: (_) => const Text('Dialog'),
    );
    await tester.pumpAndSettle();
    await _send(tester, 'startBackGesture');
    expect(nav.userGestureInProgress, isFalse);
    await _send(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(find.text('Dialog'), findsNothing);
    expect(nav.canPop(), isTrue);
    await _send(tester, 'startBackGesture');
    expect(nav.userGestureInProgress, isTrue);
    await _send(tester, 'updateBackGestureProgress', progress: .4);
    await _send(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(nav.canPop(), isFalse);
    expect(find.byKey(_previous), findsOneWidget);
  }, skip: kIsWeb);

  testWidgets('a root dialog opened mid-gesture cancels the nested pop', (
    tester,
  ) async {
    final nav = await _openNested(tester);
    await _send(tester, 'startBackGesture');
    await _send(tester, 'updateBackGestureProgress', progress: .4);
    expect(nav.userGestureInProgress, isTrue);
    showOneUiDialog<void>(
      context: tester.element(find.byKey(_front)),
      builder: (_) => const Text('Dialog'),
    );
    await tester.pump();
    await _send(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(find.text('Dialog'), findsOneWidget);
    expect(nav.userGestureInProgress, isFalse);
    expect(nav.canPop(), isTrue);
    expect(tester.getTopLeft(find.byKey(_front)), Offset.zero);
  }, skip: kIsWeb);

  testWidgets('an inactive IndexedStack tab cannot claim back', (tester) async {
    final nav = await _openNested(tester, hidden: true);
    await _send(tester, 'startBackGesture');
    expect(nav.userGestureInProgress, isFalse);
    await _send(tester, 'cancelBackGesture');
    expect(nav.canPop(), isTrue);
  }, skip: kIsWeb);

  for (final edge in [0, 1]) {
    testWidgets(
      'Android edge $edge follows system progress and settles without a jump',
      (tester) async {
        final nav = await _open(tester);
        final front = find.byKey(_front);
        final back = find.byKey(_previous);
        final width = tester.getSize(front).width;
        double left(Finder f) => tester.getTopLeft(f).dx;
        for (final commit in [false, true]) {
          await _send(tester, 'startBackGesture', edge: edge);
          expect(nav.userGestureInProgress, isTrue);
          for (final progress in [.15, .6, .36]) {
            await _send(
              tester,
              'updateBackGestureProgress',
              progress: progress,
              edge: edge,
            );
            expect(left(front), closeTo(width * progress, .5));
            expect(left(back), closeTo(-width * (1 - progress) / 3, .5));
          }
          final before = left(front);
          await _send(
            tester,
            commit ? 'commitBackGesture' : 'cancelBackGesture',
          );
          expect(left(front), before);
          await tester.pump(const Duration(milliseconds: 32));
          expect(left(front), commit ? greaterThan(before) : lessThan(before));
          await tester.pumpAndSettle();
          expect(nav.userGestureInProgress, isFalse);
          expect(left(commit ? back : front), 0);
          expect(nav.canPop(), !commit);
        }
        expect(front, findsNothing);
      },
      skip: kIsWeb,
    );
  }

  testWidgets('PopScope can block a preview and veto a pop after a drag', (
    tester,
  ) async {
    final canPop = ValueNotifier(false);
    addTearDown(canPop.dispose);
    final attempts = <bool>[];
    final nav = await _open(
      tester,
      page: ValueListenableBuilder<bool>(
        valueListenable: canPop,
        builder: (_, enabled, _) => PopScope<void>(
          canPop: enabled,
          onPopInvokedWithResult: (didPop, _) => attempts.add(didPop),
          child: const Text('Editing'),
        ),
      ),
    );
    await _send(tester, 'startBackGesture');
    expect(nav.userGestureInProgress, isFalse);
    await _send(tester, 'commitBackGesture');
    expect(attempts, [false]);
    canPop.value = true;
    await tester.pumpAndSettle();
    await _send(tester, 'startBackGesture');
    await _send(tester, 'updateBackGestureProgress', progress: .42);
    expect(nav.userGestureInProgress, isTrue);
    canPop.value = false;
    await tester.pump();
    await _send(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(attempts, [false, false]);
    expect(nav.userGestureInProgress, isFalse);
    expect(tester.getTopLeft(find.byKey(_front)), Offset.zero);
  }, skip: kIsWeb);

  testWidgets(
    'buttons, dialogs, local history and the root do not start a preview',
    (tester) async {
      final nav = await _open(tester);
      Future<void> noPreview({bool button = false}) async {
        await _send(tester, 'startBackGesture', button: button);
        expect(nav.userGestureInProgress, isFalse);
        await _send(tester, 'cancelBackGesture');
      }

      await noPreview(button: true);
      for (final route in [
        OneUiPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => const Text('Dialog'),
        ),
        OneUiPageRoute<void>.search(builder: (_) => const Text('Search')),
      ]) {
        nav.push(route);
        await tester.pumpAndSettle();
        await noPreview();
        nav.pop();
        await tester.pumpAndSettle();
      }
      ModalRoute.of(tester.element(find.byKey(_front)))!
          .addLocalHistoryEntry(LocalHistoryEntry());
      await tester.pumpAndSettle();
      await noPreview();
      nav.pop();
      await tester.pumpAndSettle();
      nav.pop();
      await tester.pumpAndSettle();
      await noPreview();
      expect(find.byKey(_previous), findsOneWidget);
    },
    skip: kIsWeb,
  );

  testWidgets('a new route during a preview is never popped on release', (
    tester,
  ) async {
    final nav = await _open(tester);
    await _send(tester, 'startBackGesture');
    await _send(tester, 'updateBackGestureProgress', progress: .48);
    nav.push(OneUiPageRoute<void>(builder: (_) => const Text('Other')));
    await tester.pump();
    await _send(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(find.text('Other'), findsOneWidget);
    expect(nav.userGestureInProgress, isFalse);
    nav.pop();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(_front)), Offset.zero);
  }, skip: kIsWeb);

  testWidgets('reduced motion uses the normal back action with no preview', (
    tester,
  ) async {
    final nav = await _open(tester);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pumpAndSettle();
    await _send(tester, 'startBackGesture');
    await _send(tester, 'updateBackGestureProgress', progress: .6);
    expect(nav.userGestureInProgress, isFalse);
    expect(tester.getTopLeft(find.byKey(_front)), Offset.zero);
    await _send(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(nav.canPop(), isFalse);
    expect(find.byKey(_front), findsNothing);
  }, skip: kIsWeb);

  testWidgets(
    'the final back progress can still be cancelled, then committed',
    (tester) async {
      final nav = await _open(tester);
      for (final commit in [false, true]) {
        await _send(tester, 'startBackGesture');
        await _send(tester, 'updateBackGestureProgress', progress: .8);
        await _send(tester, 'updateBackGestureProgress', progress: 1);
        expect(tester.getTopLeft(find.byKey(_previous)), Offset.zero);
        await _send(tester, commit ? 'commitBackGesture' : 'cancelBackGesture');
        await tester.pumpAndSettle();
        expect(nav.userGestureInProgress, isFalse);
        expect(nav.canPop(), !commit);
      }
    },
    skip: kIsWeb,
  );

  testWidgets('removing a dragged page releases its navigator exactly once', (
    tester,
  ) async {
    final nav = await _open(tester);
    final page = ModalRoute.of(tester.element(find.byKey(_front)))!;
    await _send(tester, 'startBackGesture');
    await _send(tester, 'updateBackGestureProgress', progress: .3);
    expect(nav.userGestureInProgress, isTrue);
    nav.removeRoute(page);
    await tester.pumpAndSettle();
    expect(nav.userGestureInProgress, isFalse);
    await _send(tester, 'cancelBackGesture');
    expect(nav.userGestureInProgress, isFalse);
    expect(tester.takeException(), isNull);
  }, skip: kIsWeb);
}
