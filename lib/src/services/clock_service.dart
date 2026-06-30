import 'dart:async';

import 'package:flutter/foundation.dart';

/// Broadcasts the current time once per second and notifies listeners when the
/// calendar day rolls over, so the kiosk can advance to the next day at
/// midnight without a manual refresh.
///
/// In a production build this would periodically reconcile against a trusted
/// server clock (the spec's "reliable server clock"); here it uses the device
/// clock with an injectable [now] for testability.
class ClockService extends ChangeNotifier {
  ClockService({DateTime Function()? now}) : _now = now ?? DateTime.now {
    _current = _now();
    _dayKey = _keyOf(_current);
    _timer = Timer.periodic(const Duration(seconds: 1), _tick);
  }

  final DateTime Function() _now;
  late Timer _timer;
  late DateTime _current;
  late int _dayKey;

  /// The most recent observed time (updates every second).
  DateTime get now => _current;

  /// Date-only value for the current day.
  DateTime get today => DateTime(_current.year, _current.month, _current.day);

  /// Fires (in addition to [notifyListeners]) when the day changes.
  final List<VoidCallback> _dayChangeListeners = [];
  void addDayChangeListener(VoidCallback cb) => _dayChangeListeners.add(cb);
  void removeDayChangeListener(VoidCallback cb) =>
      _dayChangeListeners.remove(cb);

  void _tick(Timer _) {
    _current = _now();
    final key = _keyOf(_current);
    if (key != _dayKey) {
      _dayKey = key;
      for (final cb in List.of(_dayChangeListeners)) {
        cb();
      }
    }
    notifyListeners();
  }

  int _keyOf(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
}
