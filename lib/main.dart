import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'src/admin/admin_controller.dart';
import 'src/admin/admin_shell.dart';
import 'src/data/aladhan_api.dart';
import 'src/data/mock_prayer_repository.dart';
import 'src/data/settings_repository.dart';
import 'src/display/display_config.dart';
import 'src/display/display_controller.dart';
import 'src/display/display_screen.dart';
import 'src/services/clock_service.dart';
import 'src/theme/app_theme.dart';

/// Convenience launcher for development. In production each surface ships from
/// its own entry point:
///   • Display/Kiosk  → `flutter run -t lib/main_display.dart`
///   • Admin Dashboard → `flutter run -t lib/main_admin.dart`
///
/// This chooser lets you open either from a single process while iterating.
void main() {
  runApp(const LauncherApp());
}

class LauncherApp extends StatelessWidget {
  const LauncherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Prayer Room Management',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.admin(),
      home: const _Launcher(),
    );
  }
}

class _Launcher extends StatelessWidget {
  const _Launcher();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.mosque,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(
                'Mosque Prayer System',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Choose a surface to open (development launcher)',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: _LaunchCard(
                      icon: Icons.tv,
                      title: 'Display / Kiosk',
                      subtitle: 'Read-only prayer board',
                      onTap: () => _open(context, _displayPage()),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: _LaunchCard(
                      icon: Icons.admin_panel_settings,
                      title: 'Admin Dashboard',
                      subtitle: 'Upload, grid & settings',
                      onTap: () => _open(context, _adminPage()),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  /// Wraps the display screen with its own providers + dark theme.
  Widget _displayPage() {
    final clock = ClockService();
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: clock),
        ChangeNotifierProvider(
          create: (_) => DisplayController(
            prayers: MockPrayerRepository(),
            settings: MockSettingsRepository(),
            api: AladhanApi(),
            clock: clock,
            config: DisplayConfig.demoAllScreens(),
          ),
        ),
      ],
      child: Theme(data: AppTheme.display(), child: const DisplayScreen()),
    );
  }

  /// Wraps the admin shell with its own controller.
  Widget _adminPage() {
    return ChangeNotifierProvider(
      create: (_) => AdminController(
        prayers: MockPrayerRepository(),
        settings: MockSettingsRepository(),
      ),
      child: const AdminShell(),
    );
  }
}

class _LaunchCard extends StatelessWidget {
  const _LaunchCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
          child: Column(
            children: [
              Icon(
                icon,
                size: 48,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
