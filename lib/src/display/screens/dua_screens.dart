import 'package:flutter/material.dart';

import '../widgets/board_text.dart';

/// The du'a / dhikr text screens (after-athan, after-salah, tasbeeh, donation,
/// and a general du'a). Each renders a centred Arabic passage with an English
/// translation, titled where appropriate.
class DuaScreen extends StatelessWidget {
  const DuaScreen.afterAthan({super.key}) : _kind = _Dua.afterAthan;
  const DuaScreen.afterSalah({super.key}) : _kind = _Dua.afterSalah;
  const DuaScreen.tasbeeh({super.key}) : _kind = _Dua.tasbeeh;
  const DuaScreen.donation({super.key}) : _kind = _Dua.donation;
  const DuaScreen.general({super.key}) : _kind = _Dua.general;

  final _Dua _kind;

  @override
  Widget build(BuildContext context) {
    final (titleEn, titleAr) = switch (_kind) {
      _Dua.afterAthan => ('Du\'a after athan', 'الدعاء بعد الأذان'),
      _Dua.afterSalah => ('Du\'a after salah', 'الدعاء بعد الصلاة'),
      _Dua.tasbeeh => ('Tasbeeh', 'التسبيح'),
      _Dua.donation => ('Donations', 'التبرعات'),
      _Dua.general => ('Du\'a', 'دعاء'),
    };

    return Column(
      children: [
        BoardTitle(en: titleEn, ar: titleAr),
        Expanded(child: _body(_kind)),
      ],
    );
  }

  Widget _body(_Dua kind) {
    switch (kind) {
      case _Dua.afterAthan:
        return const BoardMessage(
          ar:
              'اللَّهُمَّ رَبَّ هَذِهِ الدَّعْوَةِ التَّامَّةِ وَالصَّلَاةِ '
              'الْقَائِمَةِ، آتِ مُحَمَّدًا الْوَسِيلَةَ وَالْفَضِيلَةَ، '
              'وَابْعَثْهُ مَقَامًا مَحْمُودًا الَّذِي وَعَدْتَهُ',
          en:
              'O Allah, Lord of this perfect call and established prayer, grant '
              'Muhammad the intercession and favour, and raise him to the '
              'honoured station You have promised him.',
          arFontSize: 44,
          enFontSize: 28,
        );
      case _Dua.afterSalah:
        return const BoardMessage(
          ar:
              'اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، '
              'تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ',
          en:
              'O Allah, You are Peace and from You is peace. Blessed are You, '
              'O Owner of majesty and honour.',
          arFontSize: 48,
          enFontSize: 28,
        );
      case _Dua.tasbeeh:
        return const BoardMessage(
          ar: 'سُبْحَانَ اللَّهِ ٣٣   •   الْحَمْدُ لِلَّهِ ٣٣   •   '
              'اللَّهُ أَكْبَرُ ٣٤',
          en:
              'Glory be to Allah (33) — Praise be to Allah (33) — '
              'Allah is the Greatest (34)',
          arFontSize: 46,
          enFontSize: 28,
        );
      case _Dua.donation:
        return const BoardMessage(
          ar: 'تَبَرَّعُوا لِبَيْتِ اللَّهِ',
          en:
              'Please support your prayer room.\n'
              'Your donations keep this house of Allah running — '
              'may Allah reward you.',
          arFontSize: 52,
          enFontSize: 28,
          accent: true,
        );
      case _Dua.general:
        return const BoardMessage(
          ar: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ '
              'حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
          en:
              'Our Lord, grant us good in this world and good in the Hereafter, '
              'and protect us from the punishment of the Fire.',
          arFontSize: 46,
          enFontSize: 28,
        );
    }
  }
}

enum _Dua { afterAthan, afterSalah, tasbeeh, donation, general }
