import 'dart:io';
import 'dart:typed_data';

Future<Uint8List?> readDeviceFont(String name) async {
  if (!Platform.isAndroid) return null;
  try {
    return await File('/system/fonts/$name').readAsBytes();
  } on FileSystemException {
    // These files vary across Android vendors and releases.
    return null;
  }
}
