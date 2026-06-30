import 'package:flutter_test/flutter_test.dart';
import 'package:prayer_room_management/src/data/mock_prayer_repository.dart';
import 'package:prayer_room_management/src/data/prayer_repository.dart';
import 'package:prayer_room_management/src/models/day_time.dart';
import 'package:prayer_room_management/src/models/prayer_day.dart';
import 'package:prayer_room_management/src/services/csv_service.dart';

void main() {
  group('DayTime', () {
    test('parses and formats HH:MM', () {
      expect(DayTime.tryParse('05:03')?.format(), '05:03');
      expect(DayTime.tryParse('5:3'), isNull); // minutes must be 2 digits
      expect(DayTime.tryParse('25:00'), isNull);
      expect(DayTime.tryParse('12:60'), isNull);
    });

    test('addMinutes stays within the day', () {
      expect(const DayTime(23, 50).addMinutes(30).format(), '23:59');
      expect(const DayTime(10, 0).addMinutes(75).format(), '11:15');
    });
  });

  group('PrayerDay Jumu\'ah override', () {
    test('Friday uses Jumuah time for the Zuhr slot', () {
      // 2026-06-26 is a Friday.
      final friday = DateTime(2026, 6, 26);
      final day = PrayerDay(
        date: friday,
        fajrAdhan: const DayTime(4, 0),
        fajrJamaah: const DayTime(4, 20),
        shorouq: const DayTime(5, 30),
        zuhrAdhan: const DayTime(13, 0),
        zuhrJamaah: const DayTime(13, 10),
        asrAdhan: const DayTime(17, 0),
        asrJamaah: const DayTime(17, 10),
        maghribAdhan: const DayTime(21, 0),
        maghribJamaah: const DayTime(21, 5),
        ishaAdhan: const DayTime(22, 30),
        ishaJamaah: const DayTime(22, 40),
        jumuahJamaah: const DayTime(13, 30),
      );
      expect(day.isFriday, isTrue);
      expect(day.zuhrLabel, "Jumu'ah");
      expect(day.effectiveZuhrJamaah, const DayTime(13, 30));
    });
  });

  group('CsvService', () {
    const csv = CsvService();

    test('parses a valid template', () {
      final result = csv.parse(CsvService.template());
      expect(result.hasErrors, isFalse);
      expect(result.days.length, 2);
      expect(result.days.first.fajrAdhan, const DayTime(5, 50));
    });

    test('reports missing columns and bad times', () {
      final result = csv.parse('Date,Fajr_Adhan\n2026-01-01,05:50');
      expect(result.hasErrors, isTrue);
    });

    test('flags an invalid time value', () {
      final header = CsvService.requiredColumns.join(',');
      final result = csv.parse(
        '$header\n2026-01-01,99:99,06:10,07:30,12:05,12:15,'
        '14:15,14:25,16:20,16:25,17:45,17:55,',
      );
      expect(result.days, isEmpty);
      expect(result.errors.single, contains('Fajr_Adhan'));
    });
  });

  group('MockPrayerRepository past-time lock', () {
    PrayerDay sample(DateTime date) => PrayerDay(
      date: date,
      fajrAdhan: const DayTime(5, 0),
      fajrJamaah: const DayTime(5, 20),
      shorouq: const DayTime(6, 30),
      zuhrAdhan: const DayTime(13, 0),
      zuhrJamaah: const DayTime(13, 10),
      asrAdhan: const DayTime(16, 30),
      asrJamaah: const DayTime(16, 40),
      maghribAdhan: const DayTime(20, 15),
      maghribJamaah: const DayTime(20, 20),
      ishaAdhan: const DayTime(21, 45),
      ishaJamaah: const DayTime(21, 55),
    );

    test('rejects edits to past dates', () async {
      final fixedNow = DateTime(2026, 6, 25, 12);
      final repo = MockPrayerRepository(now: () => fixedNow);
      expect(
        () => repo.upsertDay(sample(DateTime(2026, 6, 24))),
        throwsA(isA<PastTimeLockException>()),
      );
    });

    test('import skips past-dated rows', () async {
      final fixedNow = DateTime(2026, 6, 25, 12);
      final repo = MockPrayerRepository(now: () => fixedNow);
      final result = await repo.importDays([
        sample(DateTime(2026, 6, 24)), // past -> skipped
        sample(DateTime(2026, 6, 26)), // future -> imported
      ]);
      expect(result.imported, 1);
      expect(result.skippedPast, 1);
    });
  });
}
