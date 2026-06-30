import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:window_manager/window_manager.dart';

/// Desktop kiosk setup: keep the display awake and run borderless fullscreen.
/// Must be called after `WidgetsFlutterBinding.ensureInitialized()`.
Future<void> enableKioskMode() async {
  await WakelockPlus.enable();

  await windowManager.ensureInitialized();
  const options = WindowOptions(
    fullScreen: true,
    titleBarStyle: TitleBarStyle.hidden,
    skipTaskbar: false,
  );
  await windowManager.waitUntilReadyToShow(options, () async {
    await windowManager.setAsFrameless();
    await windowManager.setFullScreen(true);
    await windowManager.show();
    await windowManager.focus();
  });
}
