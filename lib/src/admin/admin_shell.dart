import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'admin_controller.dart';
import 'pages/grid_page.dart';
import 'pages/settings_page.dart';
import 'pages/upload_page.dart';

/// Top-level admin layout: a side navigation rail switching between the three
/// primary tools (Upload, Monthly Grid, Settings).
class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  static const _pages = [UploadPage(), GridPage(), SettingsPage()];
  static const _titles = ['CSV Upload', 'Monthly Grid', 'Settings'];

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AdminController>();
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.mosque_outlined),
            const SizedBox(width: 12),
            Text('${controller.settings.mosqueName} — Admin'),
            const Spacer(),
            Text(
              _titles[_index],
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
            ),
          ],
        ),
      ),
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            labelType: NavigationRailLabelType.all,
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.upload_file_outlined),
                selectedIcon: Icon(Icons.upload_file),
                label: Text('Upload'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month),
                label: Text('Grid'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: Text('Settings'),
              ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: IndexedStack(index: _index, children: _pages),
          ),
        ],
      ),
    );
  }
}
