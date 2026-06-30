import 'package:wakelock_plus/wakelock_plus.dart';

/// Web kiosk setup. The browser owns the window chrome, so we only request a
/// wake lock to keep the screen from sleeping. Fullscreen is left to the
/// operator (F11 / browser kiosk flags), which is the standard approach for a
/// browser-based signage window.
Future<void> enableKioskMode() async {
  await WakelockPlus.enable();
}
