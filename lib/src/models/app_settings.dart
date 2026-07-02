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
    this.school = 0,
    this.latitudeAdjustmentMethod = 1,
    this.midnightMode = 1,
    this.timezoneString = 'Europe/London',
    this.tune = const [0, 0, 0, 4, -1, -1, 3, 0, 0],
    this.preferApi = false,
  });

  final String mosqueName;
  final String mosqueNameAr;

  /// Geographic coordinates used for the Aladhan fallback lookup.
  final double latitude;
  final double longitude;

  final CalculationMethod method;

  /// Aladhan Asr school: 0 = Shafi'i/Maliki/Hanbali, 1 = Hanafi.
  final int school;

  /// High-latitude twilight rule: 1 = middle of the night, 2 = one-seventh,
  /// 3 = angle-based. Needed so Fajr/Isha resolve at Southampton in summer.
  final int latitudeAdjustmentMethod;

  /// Aladhan midnight mode: 0 = standard (sunset→sunrise), 1 = Jafari.
  final int midnightMode;

  /// IANA timezone passed to Aladhan so times come back in local wall-clock.
  final String? timezoneString;

  /// Per-time minute offsets sent as Aladhan's `tune` parameter, in order:
  /// Imsak, Fajr, Sunrise, Dhuhr, Asr, Maghrib, Sunset, Isha, Midnight.
  final List<int> tune;

  /// When false (default) the display shows the stored schedule (which the
  /// admin fills from Aladhan and can correct), falling back to a live Aladhan
  /// computation only for days missing from the DB (spec §7). When true the API
  /// is queried first — used only if you want the raw live times to override
  /// stored corrections.
  final bool preferApi;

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
    int? school,
    int? latitudeAdjustmentMethod,
    int? midnightMode,
    String? timezoneString,
    List<int>? tune,
    bool? preferApi,
  }) {
    return AppSettings(
      mosqueName: mosqueName ?? this.mosqueName,
      mosqueNameAr: mosqueNameAr ?? this.mosqueNameAr,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      method: method ?? this.method,
      defaultJamaahOffsets: defaultJamaahOffsets ?? this.defaultJamaahOffsets,
      fallbackJumuahJamaah: fallbackJumuahJamaah ?? this.fallbackJumuahJamaah,
      school: school ?? this.school,
      latitudeAdjustmentMethod:
          latitudeAdjustmentMethod ?? this.latitudeAdjustmentMethod,
      midnightMode: midnightMode ?? this.midnightMode,
      timezoneString: timezoneString ?? this.timezoneString,
      tune: tune ?? this.tune,
      preferApi: preferApi ?? this.preferApi,
    );
  }

  /// Defaults matching the tuned Southampton Aladhan request (method 4 /
  /// Umm al-Qura, middle-of-night twilight, per-prayer tune offsets).
  factory AppSettings.defaults() => const AppSettings(
    mosqueName: 'Community Mosque',
    mosqueNameAr: 'مسجد',
    latitude: 50.90395,
    longitude: -1.40428,
    method: CalculationMethod.ummAlQura,
    school: 0,
    latitudeAdjustmentMethod: 1,
    midnightMode: 1,
    timezoneString: 'Europe/London',
    tune: [0, 0, 0, 4, -1, -1, 3, 0, 0],
    defaultJamaahOffsets: {
      'fajr': 20,
      'zuhr': 10,
      'asr': 10,
      'maghrib': 5,
      'isha': 10,
    },
    fallbackJumuahJamaah: '13:30',
  );

  /// Serializes to a plain map for the cache file / Firestore settings doc.
  Map<String, dynamic> toMap() => {
    'mosqueName': mosqueName,
    'mosqueNameAr': mosqueNameAr,
    'latitude': latitude,
    'longitude': longitude,
    'method': method.apiCode,
    'defaultJamaahOffsets': defaultJamaahOffsets,
    'fallbackJumuahJamaah': fallbackJumuahJamaah,
    'school': school,
    'latitudeAdjustmentMethod': latitudeAdjustmentMethod,
    'midnightMode': midnightMode,
    'timezoneString': timezoneString,
    'tune': tune,
    'preferApi': preferApi,
  };

  /// Rebuilds from [toMap]; any missing field falls back to [AppSettings.defaults].
  factory AppSettings.fromMap(Map<String, dynamic> map) {
    final base = AppSettings.defaults();
    final offsets = map['defaultJamaahOffsets'];
    final tuneRaw = map['tune'];
    return AppSettings(
      mosqueName: map['mosqueName'] as String? ?? base.mosqueName,
      mosqueNameAr: map['mosqueNameAr'] as String? ?? base.mosqueNameAr,
      latitude: (map['latitude'] as num?)?.toDouble() ?? base.latitude,
      longitude: (map['longitude'] as num?)?.toDouble() ?? base.longitude,
      method: map['method'] == null
          ? base.method
          : CalculationMethod.fromCode((map['method'] as num).toInt()),
      defaultJamaahOffsets: offsets is Map
          ? offsets.map((k, v) => MapEntry(k as String, (v as num).toInt()))
          : base.defaultJamaahOffsets,
      fallbackJumuahJamaah:
          map['fallbackJumuahJamaah'] as String? ?? base.fallbackJumuahJamaah,
      school: (map['school'] as num?)?.toInt() ?? base.school,
      latitudeAdjustmentMethod:
          (map['latitudeAdjustmentMethod'] as num?)?.toInt() ??
          base.latitudeAdjustmentMethod,
      midnightMode: (map['midnightMode'] as num?)?.toInt() ?? base.midnightMode,
      timezoneString: map['timezoneString'] as String? ?? base.timezoneString,
      tune: tuneRaw is List
          ? tuneRaw.map((e) => (e as num).toInt()).toList()
          : base.tune,
      preferApi: map['preferApi'] as bool? ?? base.preferApi,
    );
  }
}
