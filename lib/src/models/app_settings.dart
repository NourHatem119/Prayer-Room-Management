/// Aladhan calculation methods (subset of the API's numeric `method` codes).
/// See https://aladhan.com/calculation-methods
enum CalculationMethod {
  muslimWorldLeague(3, 'Muslim World League'),
  isna(2, 'ISNA (North America)'),
  egyptian(5, 'Egyptian General Authority'),
  ummAlQura(4, 'Umm al-Qura (Makkah)'),
  karachi(1, 'University of Islamic Sciences, Karachi'),
  tehran(7, 'Institute of Geophysics, Tehran'),
  gulf(8, 'Gulf Region'),
  kuwait(9, 'Kuwait'),
  qatar(10, 'Qatar'),
  singapore(11, 'Singapore'),
  turkey(13, 'Diyanet (Turkey)'),
  moonsightingCommittee(15, 'Moonsighting Committee');

  const CalculationMethod(this.apiCode, this.label);

  /// Numeric code passed to the Aladhan `method` query parameter.
  final int apiCode;
  final String label;

  static CalculationMethod fromCode(int code) => values.firstWhere(
    (m) => m.apiCode == code,
    orElse: () => CalculationMethod.muslimWorldLeague,
  );
}

/// System-wide configuration managed from the admin dashboard.
class AppSettings {
  const AppSettings({
    required this.mosqueName,
    required this.mosqueNameAr,
    required this.latitude,
    required this.longitude,
    required this.method,
    required this.defaultJamaahOffsets,
    this.fallbackJumuahJamaah,
  });

  final String mosqueName;
  final String mosqueNameAr;

  /// Geographic coordinates used for the Aladhan fallback lookup.
  final double latitude;
  final double longitude;

  final CalculationMethod method;

  /// Minutes added to each Adhan time to derive a default Jama'ah time when a
  /// date falls back to the API and has no explicit congregation time.
  final Map<String, int> defaultJamaahOffsets;

  /// Default Friday congregation time used when falling back to the API.
  final String? fallbackJumuahJamaah;

  int offsetFor(String prayerKey) => defaultJamaahOffsets[prayerKey] ?? 15;

  AppSettings copyWith({
    String? mosqueName,
    String? mosqueNameAr,
    double? latitude,
    double? longitude,
    CalculationMethod? method,
    Map<String, int>? defaultJamaahOffsets,
    String? fallbackJumuahJamaah,
  }) {
    return AppSettings(
      mosqueName: mosqueName ?? this.mosqueName,
      mosqueNameAr: mosqueNameAr ?? this.mosqueNameAr,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      method: method ?? this.method,
      defaultJamaahOffsets: defaultJamaahOffsets ?? this.defaultJamaahOffsets,
      fallbackJumuahJamaah: fallbackJumuahJamaah ?? this.fallbackJumuahJamaah,
    );
  }

  /// Sensible defaults (London coordinates) for first run / mock mode.
  factory AppSettings.defaults() => const AppSettings(
    mosqueName: 'Community Mosque',
    mosqueNameAr: 'مسجد',
    latitude: 51.5074,
    longitude: -0.1278,
    method: CalculationMethod.muslimWorldLeague,
    defaultJamaahOffsets: {
      'fajr': 20,
      'zuhr': 10,
      'asr': 10,
      'maghrib': 5,
      'isha': 10,
    },
    fallbackJumuahJamaah: '13:30',
  );
}
