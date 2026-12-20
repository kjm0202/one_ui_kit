import 'dart:typed_data';
import 'dart:ui' as ui;

import 'device_font_source.dart'
    if (dart.library.io) 'device_font_source_io.dart';

/// Internal adapter. Only the system directory on the running device is read.
class DeviceFontLoader {
  DeviceFontLoader({
    required this.families,
    this.read = readDeviceFont,
    this.register = ui.loadFontFromList,
  });

  final Map<String, String> families;
  final Future<Uint8List?> Function(String) read;
  final Future<void> Function(Uint8List, {String? fontFamily}) register;
  Future<bool>? _pending;

  Future<bool> load() => _pending ??= _load();

  Future<bool> _load() async {
    // Probe the primary face first, avoiding extra I/O on other devices.
    final primary = families.entries.first;
    if (!await _register(primary)) return false;
    await Future.wait(families.entries.skip(1).map(_register));
    return true;
  }

  Future<bool> _register(MapEntry<String, String> entry) async {
    final data = await read(entry.value);
    if (data == null || data.isEmpty) return false;
    try {
      await register(data, fontFamily: entry.key);
      return true;
    } on Exception {
      // An unsupported optional face should not prevent the app from starting.
      return false;
    }
  }
}
