import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_settings.dart';
import '../models/day_time.dart';
import '../models/prayer_day.dart';

/// Adhan-only timings returned by the Aladhan fallback. Jama'ah times are not
/// provided by the API and must be derived from configured offsets.
class AladhanTimings {
  AladhanTimings({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  final DayTime fajr;
  final DayTime sunrise;
  final DayTime dhuhr;
  final DayTime asr;
  final DayTime maghrib;
  final DayTime isha;
}

/// Thin client for the Aladhan `/timings` endpoint used as the secondary
/// (auto-fallback) data source when no schedule exists for a date.
class AladhanApi {
  AladhanApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const String _base = 'https://api.aladhan.com/v1';

  /// Fetches Adhan timings for [date] at the configured coordinates/method.
  ///
  /// Returns null on any network/parse failure so the display layer can degrade
  /// gracefully (show placeholders) rather than crash the kiosk.
  Future<AladhanTimings?> timingsFor(DateTime date, AppSettings settings) async {
    final dmy =
        '${date.day.toString().padLeft(2, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.year}';
    // Mirrors the tuned Southampton request: method 4, Asr school, per-prayer
    // `tune` offsets, midnight mode and the middle-of-night latitude rule so
    // Fajr/Isha resolve correctly at high summer latitudes.
    final uri = Uri.parse('$_base/timings/$dmy').replace(
      queryParameters: {
        'latitude': settings.latitude.toString(),
        'longitude': settings.longitude.toString(),
        'method': settings.method.apiCode.toString(),
        'tune': settings.tune.join(','),
        'school': settings.school.toString(),
        'midnightMode': settings.midnightMode.toString(),
        'latitudeAdjustmentMethod': settings.latitudeAdjustmentMethod.toString(),
        if (settings.timezoneString != null)
          'timezonestring': settings.timezoneString!,
      },
    );

    try {
      final res = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final timings = (body['data'] as Map<String, dynamic>)['timings']
          as Map<String, dynamic>;

      DayTime parse(String key) =>
          DayTime.tryParse(_stripTz(timings[key] as String?)) ??
          const DayTime(0, 0);

      return AladhanTimings(
        fajr: parse('Fajr'),
        sunrise: parse('Sunrise'),
        dhuhr: parse('Dhuhr'),
        asr: parse('Asr'),
        maghrib: parse('Maghrib'),
        isha: parse('Isha'),
      );
    } catch (_) {
      return null;
    }
  }

  /// Aladhan returns values like `05:12 (BST)`; keep only the `HH:MM` part.
  static String? _stripTz(String? raw) => raw?.split(' ').first;

  /// Builds a [PrayerDay] from API Adhan times, deriving Jama'ah times from the
  /// admin-configured default offsets. Marked [PrayerSource.api].
  static PrayerDay toPrayerDay(
    DateTime date,
    AladhanTimings t,
    AppSettings settings,
  ) {
    DayTime jamaah(DayTime adhan, String key) =>
        adhan.addMinutes(settings.offsetFor(key));

    final isFriday = date.weekday == DateTime.friday;
    return PrayerDay(
      date: date,
      fajrAdhan: t.fajr,
      fajrJamaah: jamaah(t.fajr, 'fajr'),
      shorouq: t.sunrise,
      zuhrAdhan: t.dhuhr,
      zuhrJamaah: jamaah(t.dhuhr, 'zuhr'),
      asrAdhan: t.asr,
      asrJamaah: jamaah(t.asr, 'asr'),
      maghribAdhan: t.maghrib,
      maghribJamaah: jamaah(t.maghrib, 'maghrib'),
      ishaAdhan: t.isha,
      ishaJamaah: jamaah(t.isha, 'isha'),
      jumuahJamaah: isFriday
          ? DayTime.tryParse(settings.fallbackJumuahJamaah)
          : null,
      source: PrayerSource.api,
    );
  }

  void dispose() => _client.close();
}
