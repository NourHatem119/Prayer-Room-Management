import 'package:flutter_test/flutter_test.dart';
import 'package:prayer_room_management/src/data/ids_schedule_parser.dart';
import 'package:prayer_room_management/src/models/day_time.dart';

void main() {
  group('IdsScheduleParser.parseIdstMonth', () {
    // Two data rows preceded by the title + header rows, tab-separated, exactly
    // as IDS exports them (athan H:MM, salah HH:MM:SS, blank column 7).
    const idst =
        '"Dec athan times"\t"After Fajr:"\t0\t"minutes"\n'
        '"Day"\t"Fajr athan"\t"Shorouq"\t"Dhuhr athan"\t"Asr athan"\t"Maghrib athan"\t"Isha athan"\t\t"Fajr salah"\t"Dhuhr salah"\t"Asr salah"\t"Magh. Salah"\t"Isha salah"\t"Friday prayer"\t"Zawaal"\n'
        '1\t"5:47 "\t"7:46 "\t"12:00 "\t"13:44"\t"16:05"\t"18:03"\t\t06:45:00\t12:45:00\t14:15:00\t16:16:00\t19:00:00\t12:15:00\t"00:00:00"\n'
        '2\t"5:48 "\t"7:48 "\t"12:00 "\t"13:44"\t"16:05"\t"18:02"\t\t06:45:00\t12:45:00\t14:15:00\t16:15:00\t19:00:00\t12:15:00\t"00:00:00"\n';

    test('skips title/header and parses each day row', () {
      final days = IdsScheduleParser.parseIdstMonth(idst, year: 2026, month: 12);
      expect(days, hasLength(2));
      expect(days.first.date, DateTime(2026, 12, 1));
    });

    test('maps athan + salah columns into the right slots', () {
      final d = IdsScheduleParser.parseIdstMonth(
        idst,
        year: 2026,
        month: 12,
      ).first;
      expect(d.fajrAdhan, const DayTime(5, 47));
      expect(d.shorouq, const DayTime(7, 46));
      expect(d.zuhrAdhan, const DayTime(12, 0));
      expect(d.asrAdhan, const DayTime(13, 44));
      expect(d.maghribAdhan, const DayTime(16, 5));
      expect(d.ishaAdhan, const DayTime(18, 3));
      expect(d.fajrJamaah, const DayTime(6, 45));
      expect(d.zuhrJamaah, const DayTime(12, 45));
      expect(d.asrJamaah, const DayTime(14, 15));
      expect(d.maghribJamaah, const DayTime(16, 16));
      expect(d.ishaJamaah, const DayTime(19, 0));
      expect(d.jumuahJamaah, const DayTime(12, 15));
    });

    test('treats a 00:00:00 salah value as unset', () {
      // Zawaal column is 00:00:00 here; it is not surfaced as a prayer slot,
      // but the same rule applies to any salah column.
      const row =
          '1\t"5:47"\t"7:46"\t"12:00"\t"13:44"\t"16:05"\t"18:03"\t\t00:00:00\t12:45:00\t14:15:00\t16:16:00\t19:00:00\t12:15:00\t"00:00:00"';
      final d = IdsScheduleParser.parseIdstMonth(
        row,
        year: 2026,
        month: 1,
      ).single;
      expect(d.fajrJamaah, isNull);
    });
  });

  group('IdsScheduleParser.parseDailyXml', () {
    const xml =
        '<?xml version="1.0"?><DailyTimes>'
        '<Fajr><fAthanH>6</fAthanH><fAthanM>06</fAthanM><fSalahH>7</fSalahH><fSalahM>00</fSalahM></Fajr>'
        '<Duhr><dAthanH>12</dAthanH><dAthanM>14</dAthanM><dSalahH>12</dSalahH><dSalahM>45</dSalahM></Duhr>'
        '<Asr><aAthanH>13</aAthanH><aAthanM>54</aAthanM><aSalahH>14</aSalahH><aSalahM>30</aSalahM></Asr>'
        '<Maghrib><mAthanH>16</mAthanH><mAthanM>13</mAthanM><mSalahH>16</mSalahH><mSalahM>18</mSalahM></Maghrib>'
        '<Isha><iAthanH>18</iAthanH><iAthanM>12</iAthanM><iSalahH>19</iSalahH><iSalahM>00</iSalahM></Isha>'
        '<Jumaa><jAthanH>12</jAthanH><jAthanM>14</jAthanM><jSalahH>12</jSalahH><jSalahM>30</jSalahM></Jumaa>'
        '<Shorouq><ShorouqH>8</ShorouqH><ShorouqM>08</ShorouqM></Shorouq>'
        '</DailyTimes>';

    test('parses a DailyTimes document', () {
      final d = IdsScheduleParser.parseDailyXml(xml, DateTime(2026, 6, 30))!;
      expect(d.fajrAdhan, const DayTime(6, 6));
      expect(d.fajrJamaah, const DayTime(7, 0));
      expect(d.shorouq, const DayTime(8, 8));
      expect(d.zuhrAdhan, const DayTime(12, 14));
      expect(d.maghribJamaah, const DayTime(16, 18));
      expect(d.jumuahJamaah, const DayTime(12, 30));
    });

    test('returns null for a non-DailyTimes document', () {
      expect(IdsScheduleParser.parseDailyXml('<nope/>', DateTime(2026)), isNull);
    });
  });
}
