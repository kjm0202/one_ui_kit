import 'package:flutter/widgets.dart';

/// Lets embedded controls report a disabled state when their containing row
/// blocks interaction. The row already dims its contents in this case.
class ControlScope extends InheritedWidget {
  const ControlScope({required this.enabled, required super.child, super.key});

  final bool enabled;

  static bool enabledOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ControlScope>()?.enabled ??
      true;

  @override
  bool updateShouldNotify(ControlScope oldWidget) =>
      enabled != oldWidget.enabled;
}
