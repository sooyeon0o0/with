import 'dart:io';
import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() => integrationDriver(
  onScreenshot: (name, bytes, [args]) async {
    final path = switch (name) {
      'restart-patient' => 'docs/restarted-emulator-patient.png',
      'stable-patient' => 'docs/stable-refresh-emulator.png',
      _ => 'docs/fixed-emulator-patient.png',
    };
    await File(path).writeAsBytes(bytes);
    return true;
  },
);
