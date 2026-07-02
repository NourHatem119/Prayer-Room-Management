import 'package:hijri/hijri_calendar.dart';

/// Converts Gregorian dates to their Islamic (Hijri) equivalents for the dual
/// calendar display. Wraps the `hijri` package behind a tiny surface so the
/// rest of the app doesn't depend on it directly.
class HijriService {
  const HijriService();

  /// Returns a formatted Hijri date string, e.g. `12 Ramadan 1447 AH`.
  String format(DateTime date) {
    final h = HijriCalendar.fromDate(date);
    return '${h.hDay} ${h.longMonthName} ${h.hYear} AH';
  }

  /// Returns the numeric Hijri date, e.g. `12/4/1447` (day/month/year).
  String formatNumeric(DateTime date) {
    final h = HijriCalendar.fromDate(date);
    return '${h.hDay}/${h.hMonth}/${h.hYear}';
  }

  /// Returns the (English) long month name for the date, e.g. `Rabi al-Akhar`.
  String monthName(DateTime date) => HijriCalendar.fromDate(date).longMonthName;

  /// Returns the Arabic-formatted Hijri date, e.g. `١٢ رمضان ١٤٤٧ هـ`.
  String formatArabic(DateTime date) {
    final h = HijriCalendar.fromDate(date);
    final day = _toArabicDigits(h.hDay);
    final year = _toArabicDigits(h.hYear);
    return '$day ${_arabicMonths[h.hMonth - 1]} $year هـ';
  }

  static const List<String> _arabicMonths = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  static String _toArabicDigits(int n) {
    const western = '0123456789';
    const eastern = '٠١٢٣٤٥٦٧٨٩';
    final buffer = StringBuffer();
    for (final ch in n.toString().split('')) {
      final idx = western.indexOf(ch);
      buffer.write(idx >= 0 ? eastern[idx] : ch);
    }
    return buffer.toString();
  }
}
