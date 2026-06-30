import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'src/admin/admin_controller.dart';
import 'src/admin/admin_shell.dart';
import 'src/data/mock_prayer_repository.dart';
import 'src/data/prayer_repository.dart';
import 'src/data/settings_repository.dart';
import 'src/theme/app_theme.dart';

/// Entry point for the Admin Web Dashboard (bulk operations & setup).
///
/// Run with: `flutter run -t lib/main_admin.dart -d chrome`
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Mock-first wiring. Replace with Firestore/Supabase-backed repositories to
  // share live data with the display client.
  final prayers = MockPrayerRepository();
  final settings = MockSettingsRepository();

  runApp(AdminApp(prayers: prayers, settings: settings));
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key, required this.prayers, required this.settings});

  final PrayerRepository prayers;
  final SettingsRepository settings;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminController(prayers: prayers, settings: settings),
      child: MaterialApp(
        title: 'Prayer Times Admin',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.admin(),
        home: const AdminShell(),
      ),
    );
  }
}
