import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/day_time.dart';
import '../../models/prayer_day.dart';

/// Modal editor for a single date's Adhan/Jama'ah times. Returns the edited
/// [PrayerDay] on save, or null if cancelled. Past-time validation is enforced
/// by the repository on save; this dialog focuses on input correctness.
class DayEditorDialog extends StatefulWidget {
  const DayEditorDialog({super.key, required this.date, this.existing});

  final DateTime date;
  final PrayerDay? existing;

  static Future<PrayerDay?> show(
    BuildContext context, {
    required DateTime date,
    PrayerDay? existing,
  }) {
    return showDialog<PrayerDay>(
      context: context,
      builder: (_) => DayEditorDialog(date: date, existing: existing),
    );
  }

  @override
  State<DayEditorDialog> createState() => _DayEditorDialogState();
}

class _DayEditorDialogState extends State<DayEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _c;

  bool get _isFriday => widget.date.weekday == DateTime.friday;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    String v(DayTime? t) => t?.format() ?? '';
    _c = {
      'fajrA': TextEditingController(text: v(e?.fajrAdhan)),
      'fajrJ': TextEditingController(text: v(e?.fajrJamaah)),
      'shorouq': TextEditingController(text: v(e?.shorouq)),
      'zuhrA': TextEditingController(text: v(e?.zuhrAdhan)),
      'zuhrJ': TextEditingController(text: v(e?.zuhrJamaah)),
      'asrA': TextEditingController(text: v(e?.asrAdhan)),
      'asrJ': TextEditingController(text: v(e?.asrJamaah)),
      'maghribA': TextEditingController(text: v(e?.maghribAdhan)),
      'maghribJ': TextEditingController(text: v(e?.maghribJamaah)),
      'ishaA': TextEditingController(text: v(e?.ishaAdhan)),
      'ishaJ': TextEditingController(text: v(e?.ishaJamaah)),
      'jumuah': TextEditingController(text: v(e?.jumuahJamaah)),
    };
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  DayTime? _read(String key) => DayTime.tryParse(_c[key]!.text);

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final day = PrayerDay(
      date: widget.date,
      fajrAdhan: _read('fajrA'),
      fajrJamaah: _read('fajrJ'),
      shorouq: _read('shorouq'),
      zuhrAdhan: _read('zuhrA'),
      zuhrJamaah: _read('zuhrJ'),
      asrAdhan: _read('asrA'),
      asrJamaah: _read('asrJ'),
      maghribAdhan: _read('maghribA'),
      maghribJamaah: _read('maghribJ'),
      ishaAdhan: _read('ishaA'),
      ishaJamaah: _read('ishaJ'),
      jumuahJamaah: _read('jumuah'),
      source: PrayerSource.manual,
    );
    Navigator.of(context).pop(day);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(DateFormat('EEEE, d MMMM yyyy').format(widget.date)),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _row('Fajr', 'fajrA', 'fajrJ'),
                _single('Sunrise (Shorouq)', 'shorouq'),
                _row('Zuhr', 'zuhrA', 'zuhrJ'),
                _row('Asr', 'asrA', 'asrJ'),
                _row('Maghrib', 'maghribA', 'maghribJ'),
                _row('Isha', 'ishaA', 'ishaJ'),
                if (_isFriday) _single("Jumu'ah Jama'ah", 'jumuah'),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }

  Widget _row(String label, String adhanKey, String jamaahKey) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(width: 90, child: Text(label)),
          Expanded(child: _timeField(adhanKey, 'Adhan')),
          const SizedBox(width: 10),
          Expanded(child: _timeField(jamaahKey, "Jama'ah")),
        ],
      ),
    );
  }

  Widget _single(String label, String key) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(width: 90, child: Text(label)),
          Expanded(child: _timeField(key, 'HH:MM')),
          const SizedBox(width: 10),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _timeField(String key, String hint) {
    return TextFormField(
      controller: _c[key],
      decoration: InputDecoration(labelText: hint, hintText: 'HH:MM'),
      validator: (value) {
        if (value == null || value.trim().isEmpty) return null; // optional
        return DayTime.tryParse(value) == null ? 'HH:MM' : null;
      },
    );
  }
}
