import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Saves each screenshot the integration test takes to SCREENSHOT_DIR
/// (default build/ios_sim_screens, outside tracked files).
Future<void> main() {
  final dir = Directory(
    Platform.environment['SCREENSHOT_DIR'] ?? 'build/ios_sim_screens',
  );
  return integrationDriver(
    onScreenshot: (name, bytes, [args]) async {
      final file = File('${dir.path}/$name.png')..createSync(recursive: true);
      file.writeAsBytesSync(bytes);
      return true;
    },
  );
}
