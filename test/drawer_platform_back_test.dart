import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_ui_kit/one_ui_kit.dart';

OneUiDrawer _drawer(
  GlobalKey<OneUiDrawerState> key,
  ValueChanged<bool> onChanged,
) => OneUiDrawer(
  key: key,
  onChanged: onChanged,
  drawer: const Center(child: Text('Drawer contents')),
  child: const Center(child: Text('Drawer page')),
);

void _expectFrameworkBack(List<MethodCall> platform, bool value) {
  final calls = platform.where(
    (call) => call.method == 'SystemNavigator.setFrameworkHandlesBack',
  );
  // SystemNavigator sends this notification only to native Android.
  if (kIsWeb) {
    expect(calls, isEmpty);
  } else {
    expect(calls.last.arguments, value);
  }
}

void main() {
  testWidgets('opening a root drawer makes Android back available to Flutter', (
    tester,
  ) async {
    final platform = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      platform.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    final key = GlobalKey<OneUiDrawerState>();
    final changes = <bool>[];
    await tester.pumpWidget(OneUiApp(home: _drawer(key, changes.add)));
    await tester.pumpAndSettle();
    _expectFrameworkBack(platform, false);

    key.currentState!.open();
    await tester.pump();
    _expectFrameworkBack(platform, true);
    await tester.pumpAndSettle();
    expect(find.text('Drawer contents'), findsOneWidget);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Drawer contents'), findsNothing);
    expect(find.text('Drawer page'), findsOneWidget);
    _expectFrameworkBack(platform, false);
    expect(
      platform.where((call) => call.method == 'SystemNavigator.pop'),
      isEmpty,
    );
    expect(changes, [true, false]);

    key.currentState!.open();
    await tester.pumpAndSettle();
    _expectFrameworkBack(platform, true);
    key.currentState!.close();
    await tester.pumpAndSettle();
    _expectFrameworkBack(platform, false);
    expect(changes, [true, false, true, false]);
  });

  testWidgets('back dismisses a covering route before the still-open drawer', (
    tester,
  ) async {
    final platform = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      platform.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    final navigator = GlobalKey<NavigatorState>();
    final key = GlobalKey<OneUiDrawerState>();
    final changes = <bool>[];
    await tester.pumpWidget(
      OneUiApp(navigatorKey: navigator, home: _drawer(key, changes.add)),
    );
    key.currentState!.open();
    await tester.pumpAndSettle();
    navigator.currentState!.push(
      OneUiPageRoute<void>(builder: (_) => const Text('Covering route')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Covering route'), findsOneWidget);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Covering route'), findsNothing);
    expect(find.text('Drawer contents'), findsOneWidget);
    expect(changes, [true]);
    _expectFrameworkBack(platform, true);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Drawer contents'), findsNothing);
    expect(find.text('Drawer page'), findsOneWidget);
    expect(changes, [true, false]);
  });

  testWidgets('a subroute keeps its result until the drawer has closed', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    final key = GlobalKey<OneUiDrawerState>();
    final changes = <bool>[];
    await tester.pumpWidget(
      OneUiApp(navigatorKey: navigator, home: const Text('Home')),
    );
    var popped = false;
    final result = navigator.currentState!
        .push(OneUiPageRoute<int>(builder: (_) => _drawer(key, changes.add)))
        .then((value) {
          popped = true;
          return value;
        });
    await tester.pumpAndSettle();

    key.currentState!.open();
    await tester.pumpAndSettle();
    navigator.currentState!.pop(1);
    await tester.pumpAndSettle();
    expect(find.text('Drawer contents'), findsNothing);
    expect(popped, isFalse);

    key.currentState!.open();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Drawer contents'), findsNothing);
    expect(popped, isFalse);

    key.currentState!.open();
    await tester.pumpAndSettle();
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Drawer contents'), findsNothing);
    expect(find.text('Drawer page'), findsOneWidget);
    expect(popped, isFalse);
    expect(changes, [true, false, true, false, true, false]);

    navigator.currentState!.pop(7);
    await tester.pumpAndSettle();
    expect(await result, 7);
    expect(find.text('Home'), findsOneWidget);
  });
}
