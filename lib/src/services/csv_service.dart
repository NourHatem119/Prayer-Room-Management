import 'package:csv/csv.dart';

import '../models/day_time.dart';
import '../models/prayer_day.dart';

/// Outcome of parsing a CSV upload: the valid [PrayerDay]s plus per-row issues.
class CsvParseResult {
  CsvParseResult({required this.days, required this.errors});

  final List<PrayerDay> days;

  /// Human-readable validation messages (e.g. "Row 4: invalid Fajr_Adhan '25:00'").
  final List<String> errors;

  bool get hasData => days.isNotEmpty;
  bool get hasErrors => errors.isNotEmpty;
}

/// Parses and validates monthly/yearly prayer-time CSV files against the
/// schema defined in the specification (Option A column layout).
class CsvService {
  const CsvService();

  /// Required column headers in the expected order. Matching is
  /// case-insensitive and tolerant of surrounding whitespace.
  static const List<String> requiredColumns = [
    'Date',
    'Fajr_Adhan',
    'Fajr_Jamaah',
    'Shorouq',
    'Zuhr_Adhan',
    'Zuhr_Jamaah',
    'Asr_Adhan',
    'Asr_Jamaah',
    'Maghrib_Adhan',
    'Maghrib_Jamaah',
    'Isha_Adhan',
    'Isha_Jamaah',
    'Jumuah_Jamaah',
  ];

  CsvParseResult parse(String raw) {
    final errors = <String>[];
    final days = <PrayerDay>[];

    final normalized = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final rows = const CsvDecoder(
      fieldDelimiter: ',',
      skipEmptyLines: false,
    ).convert(normalized);

    if (rows.isEmpty) {
      return CsvParseResult(days: days, errors: ['File is empty.']);
    }

    // Build a header index map (case-insensitive).
    final header = rows.first
        .map((c) => c.toString().trim().toLowerCase())
        .toList();
    final columnIndex = <String, int>{};
    for (final col in requiredColumns) {
      final idx = header.indexOf(col.toLowerCase());
      if (idx == -1) {
        errors.add('Missing required column: "$col".');
      } else {
        columnIndex[col] = idx;
      }
    }
    if (errors.isNotEmpty) {
      return CsvParseResult(days: days, errors: errors);
    }

    final seenDates = <String>{};

    for (var r = 1; r < rows.length; r++) {
      final row = rows[r];
      final lineNo = r + 1; // 1-based, accounting for header
      if (row.every((c) => c.toString().trim().isEmpty)) continue; // blank line

      String cell(String col) {
        final i = columnIndex[col]!;
        return i < row.length ? row[i].toString().trim() : '';
      }

      final dateStr = cell('Date');
      final date = _tryParseDate(dateStr);
      if (date == null) {
        errors.add('Row $lineNo: invalid Date "$dateStr" (expected YYYY-MM-DD).');
        continue;
      }
      final key = PrayerDay.dateKey(date);
      if (!seenDates.add(key)) {
        errors.add('Row $lineNo: duplicate date "$key".');
        continue;
      }

      final rowErrors = <String>[];
      DayTime? time(String col, {bool required = true}) {
        final v = cell(col);
        if (v.isEmpty) {
          if (required) rowErrors.add('missing $col');
          return null;
        }
        final t = DayTime.tryParse(v);
        if (t == null) rowErrors.add('invalid $col "$v"');
        return t;
      }

      final fajrAdhan = time('Fajr_Adhan');
      final fajrJamaah = time('Fajr_Jamaah');
      final shorouq = time('Shorouq');
      final zuhrAdhan = time('Zuhr_Adhan');
      final zuhrJamaah = time('Zuhr_Jamaah');
      final asrAdhan = time('Asr_Adhan');
      final asrJamaah = time('Asr_Jamaah');
      final maghribAdhan = time('Maghrib_Adhan');
      final maghribJamaah = time('Maghrib_Jamaah');
      final ishaAdhan = time('Isha_Adhan');
      final ishaJamaah = time('Isha_Jamaah');
      // Jumu'ah is only meaningful on Fridays; never required.
      final jumuahJamaah = time('Jumuah_Jamaah', required: false);

      if (rowErrors.isNotEmpty) {
        errors.add('Row $lineNo ($key): ${rowErrors.join(', ')}.');
        continue;
      }

      days.add(
        PrayerDay(
          date: date,
          fajrAdhan: fajrAdhan,
          fajrJamaah: fajrJamaah,
          shorouq: shorouq,
          zuhrAdhan: zuhrAdhan,
          zuhrJamaah: zuhrJamaah,
          asrAdhan: asrAdhan,
          asrJamaah: asrJamaah,
          maghribAdhan: maghribAdhan,
          maghribJamaah: maghribJamaah,
          ishaAdhan: ishaAdhan,
          ishaJamaah: ishaJamaah,
          jumuahJamaah: jumuahJamaah,
          source: PrayerSource.csv,
        ),
      );
    }

    return CsvParseResult(days: days, errors: errors);
  }

  static DateTime? _tryParseDate(String raw) {
    final m = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(raw.trim());
    if (m == null) return null;
    final y = int.parse(m.group(1)!);
    final mo = int.parse(m.group(2)!);
    final d = int.parse(m.group(3)!);
    if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
    final date = DateTime(y, mo, d);
    // Reject overflow (e.g. 2026-02-31 -> March).
    if (date.month != mo || date.day != d) return null;
    return date;
  }

  /// A downloadable template string admins can use as a starting point.
  static String template() {
    return '${requiredColumns.join(',')}\n'
        '2026-01-01,05:50,06:10,07:30,12:05,12:15,14:15,14:25,16:20,16:25,17:45,17:55,\n'
        '2026-01-02,05:50,06:10,07:30,12:06,12:15,14:16,14:26,16:21,16:26,17:46,17:56,\n';
  }
}
