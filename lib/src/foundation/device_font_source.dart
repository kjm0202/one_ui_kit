import 'dart:typed_data';

/// Platforms without local Android system fonts use the normal text stack.
Future<Uint8List?> readDeviceFont(String name) async => null;
