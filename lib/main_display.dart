import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'src/data/aladhan_api.dart';
import 'src/data/mock_prayer_repository.dart';
import 'src/data/prayer_repository.dart';
import 'src/data/settings_repository.dart';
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

  // Mock-first wiring: shared in-memory repositories. Swap these two lines for
  // Firestore/Supabase-backed implementations to go live.
  final prayers = MockPrayerRepository();
  final settings = MockSettingsRepository();
  final api = AladhanApi();
  final clock = ClockService();

  runApp(
    DisplayApp(
      prayers: prayers,
      settings: settings,
      api: api,
      clock: clock,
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
  });

  final PrayerRepository prayers;
  final SettingsRepository settings;
  final AladhanApi api;
  final ClockService clock;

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
