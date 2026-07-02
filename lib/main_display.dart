import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'src/data/aladhan_api.dart';
import 'src/data/backend_setup.dart';
import 'src/data/ids_prayer_repository.dart';
import 'src/data/mock_prayer_repository.dart';
import 'src/data/prayer_repository.dart';
import 'src/data/settings_repository.dart';
import 'src/display/display_config.dart';
import 'src/display/display_controller.dart';
import 'src/display/display_screen.dart';
import 'src/display/kiosk/kiosk_mode.dart';
import 'src/services/clock_service.dart';
import 'src/theme/app_theme.dart';

/// Entry point for the Display Client / Kiosk (read-only signage board).
///
/// Run with: `flutter run -t lib/main_display.dart -d chrome`
/// (or `-d windows` once Developer Mode is enabled for native plugin builds).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await enableKioskMode();

  final api = AladhanApi();
  final clock = ClockService();

  // Data source priority:
  //  1. Shared Firestore backend (when --dart-define Firebase config is given),
  //     wrapped in a locally-cached, offline-capable repository for the kiosk.
  //  2. The imported IDS schedule (assets/ids/*.idst).
  //  3. The in-memory mock.
  final backend = await tryFirebaseBackend(cacheDisplay: true);
  final PrayerRepository prayers;
  final SettingsRepository settings;
  if (backend != null) {
    prayers = backend.prayers;
    settings = backend.settings;
  } else {
    settings = MockSettingsRepository();
    final ids = await IdsPrayerRepository.loadFromAssets(year: clock.today.year);
    final hasIdsData = (await ids.getRange(
      DateTime(2000),
      DateTime(2100),
    )).isNotEmpty;
    prayers = hasIdsData ? ids : MockPrayerRepository();
  }

  runApp(
    DisplayApp(
      prayers: prayers,
      settings: settings,
      api: api,
      clock: clock,
      // Faithful IDS cadence: DisplayConfig.idsDefaults(). Demo cycles every
      // screen quickly so the full rotation is visible at a glance.
      config: DisplayConfig.demoAllScreens(),
      // The kiosk is read-only: the admin dashboard fills the DB from Aladhan.
      autoFillFromApi: false,
    ),
  );
}

class DisplayApp extends StatelessWidget {
  const DisplayApp({
    super.key,
    required this.prayers,
    required this.settings,
    required this.api,
    required this.clock,
    required this.config,
    this.autoFillFromApi = false,
  });

  final PrayerRepository prayers;
  final SettingsRepository settings;
  final AladhanApi api;
  final ClockService clock;
  final DisplayConfig config;
  final bool autoFillFromApi;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: clock),
        ChangeNotifierProvider(
          create: (_) => DisplayController(
            prayers: prayers,
            settings: settings,
            api: api,
            clock: clock,
            config: config,
            autoFillFromApi: autoFillFromApi,
          ),
        ),
      ],
      child: MaterialApp(
        title: 'Prayer Times Display',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.display(),
        home: const DisplayScreen(),
      ),
    );
  }
}
