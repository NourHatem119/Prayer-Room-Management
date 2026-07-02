import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'display_config.dart';
import 'display_controller.dart';
import 'kiosk_frame.dart';
import 'screens/athan_screen.dart';
import 'screens/call_screens.dart';
import 'screens/clock_screen.dart';
import 'screens/dua_screens.dart';
import 'screens/info_screens.dart';
import 'screens/monthly_screen.dart';
import 'screens/salah_clocks_screen.dart';

/// The 24/7 kiosk board. Hosts the persistent [KioskFrame] chrome and swaps the
/// main pane between rotation/event screens as the [DisplayController] advances.
class DisplayScreen extends StatelessWidget {
  const DisplayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DisplayController>();
    final hasDay = controller.today != null;
    final loading = controller.loading && !hasDay;

    final Widget main = loading
        ? const _Loading()
        : _screenFor(controller.currentScreen, hasDay);

    return KioskFrame(
      main: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: KeyedSubtree(
          key: ValueKey(loading ? 'loading' : controller.currentScreen.name),
          child: main,
        ),
      ),
    );
  }

  Widget _screenFor(DisplayScreenId id, bool hasDay) {
    switch (id) {
      case DisplayScreenId.athan:
        return hasDay ? const AthanScreen() : const _NoData();
      case DisplayScreenId.clock:
        return const ClockScreen();
      case DisplayScreenId.salahClocks:
        return hasDay ? const SalahClocksScreen() : const _NoData();
      case DisplayScreenId.shorouq:
        return const ProhibitionScreen.shorouq();
      case DisplayScreenId.zawal:
        return const ProhibitionScreen.zawal();
      case DisplayScreenId.announcements:
        return const AnnouncementsScreen();
      case DisplayScreenId.committee:
        return const CommitteeScreen();
      case DisplayScreenId.idsInfo:
        return const IdsInfoScreen();
      case DisplayScreenId.monthly:
        return hasDay ? const MonthlyScreen() : const _NoData();
      case DisplayScreenId.duaDonation:
        return const DuaScreen.donation();
      case DisplayScreenId.duaTasbeeh:
        return const DuaScreen.tasbeeh();
      case DisplayScreenId.generalDua:
        return const DuaScreen.general();
      case DisplayScreenId.athanCall:
        return const AthanCallScreen();
      case DisplayScreenId.afterAthan:
        return const DuaScreen.afterAthan();
      case DisplayScreenId.salahCall:
        return const SalahCallScreen();
      case DisplayScreenId.afterSalah:
        return const DuaScreen.afterSalah();
    }
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator(color: Colors.white));
  }
}

class _NoData extends StatelessWidget {
  const _NoData();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'No prayer times available for today.\nPlease upload a schedule from the admin dashboard.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white70, fontSize: 24),
      ),
    );
  }
}
