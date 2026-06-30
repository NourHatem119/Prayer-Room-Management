import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_settings.dart';
import '../../models/day_time.dart';
import '../admin_controller.dart';

/// System-wide configuration: identity, Aladhan fallback parameters, and the
/// default Jama'ah offsets applied when falling back to the API.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _nameAr;
  late TextEditingController _lat;
  late TextEditingController _lng;
  late TextEditingController _jumuah;
  late Map<String, TextEditingController> _offsets;
  late CalculationMethod _method;
  bool _initialised = false;

  static const _offsetKeys = ['fajr', 'zuhr', 'asr', 'maghrib', 'isha'];

  void _initFrom(AppSettings s) {
    _name = TextEditingController(text: s.mosqueName);
    _nameAr = TextEditingController(text: s.mosqueNameAr);
    _lat = TextEditingController(text: s.latitude.toString());
    _lng = TextEditingController(text: s.longitude.toString());
    _jumuah = TextEditingController(text: s.fallbackJumuahJamaah ?? '');
    _offsets = {
      for (final k in _offsetKeys)
        k: TextEditingController(text: s.offsetFor(k).toString()),
    };
    _method = s.method;
    _initialised = true;
  }

  @override
  void dispose() {
    if (_initialised) {
      _name.dispose();
      _nameAr.dispose();
      _lat.dispose();
      _lng.dispose();
      _jumuah.dispose();
      for (final c in _offsets.values) {
        c.dispose();
      }
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final controller = context.read<AdminController>();
    final updated = controller.settings.copyWith(
      mosqueName: _name.text.trim(),
      mosqueNameAr: _nameAr.text.trim(),
      latitude: double.parse(_lat.text.trim()),
      longitude: double.parse(_lng.text.trim()),
      method: _method,
      defaultJamaahOffsets: {
        for (final k in _offsetKeys) k: int.tryParse(_offsets[k]!.text) ?? 15,
      },
      fallbackJumuahJamaah: _jumuah.text.trim().isEmpty
          ? null
          : _jumuah.text.trim(),
    );
    await controller.saveSettings(updated);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Settings saved.')));
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AdminController>();
    if (!_initialised) _initFrom(controller.settings);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _section(context, 'Identity'),
              Row(
                children: [
                  Expanded(child: _text(_name, 'Mosque name (English)')),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _text(
                      _nameAr,
                      'Mosque name (Arabic)',
                      textDirection: TextDirection.rtl,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _section(context, 'Aladhan API Fallback'),
              Text(
                'Used to auto-generate Adhan times for any date without an '
                'explicit schedule.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _number(_lat, 'Latitude')),
                  const SizedBox(width: 16),
                  Expanded(child: _number(_lng, 'Longitude')),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<CalculationMethod>(
                initialValue: _method,
                decoration: const InputDecoration(
                  labelText: 'Calculation method',
                ),
                items: [
                  for (final m in CalculationMethod.values)
                    DropdownMenuItem(value: m, child: Text(m.label)),
                ],
                onChanged: (m) => setState(() => _method = m ?? _method),
              ),
              const SizedBox(height: 24),
              _section(context, "Default Jama'ah Offsets (minutes after Adhan)"),
              Text(
                'Applied when a date falls back to the API and has no explicit '
                'congregation time.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 12,
                children: [
                  for (final k in _offsetKeys)
                    SizedBox(
                      width: 120,
                      child: _number(
                        _offsets[k]!,
                        '${k[0].toUpperCase()}${k.substring(1)}',
                        allowDecimal: false,
                      ),
                    ),
                  SizedBox(
                    width: 160,
                    child: _time(_jumuah, "Jumu'ah Jama'ah"),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Save settings'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(BuildContext context, String title) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );

  Widget _text(
    TextEditingController c,
    String label, {
    TextDirection? textDirection,
  }) {
    return TextFormField(
      controller: c,
      textDirection: textDirection,
      decoration: InputDecoration(labelText: label),
      validator: (v) =>
          (v == null || v.trim().isEmpty) ? 'Required' : null,
    );
  }

  Widget _number(
    TextEditingController c,
    String label, {
    bool allowDecimal = true,
  }) {
    return TextFormField(
      controller: c,
      keyboardType: TextInputType.numberWithOptions(decimal: allowDecimal),
      decoration: InputDecoration(labelText: label),
      validator: (v) {
        if (v == null || v.trim().isEmpty) return 'Required';
        final parsed = allowDecimal
            ? double.tryParse(v.trim())
            : int.tryParse(v.trim());
        return parsed == null ? 'Number' : null;
      },
    );
  }

  Widget _time(TextEditingController c, String label) {
    return TextFormField(
      controller: c,
      decoration: InputDecoration(labelText: label, hintText: 'HH:MM'),
      validator: (v) {
        if (v == null || v.trim().isEmpty) return null;
        return DayTime.tryParse(v) == null ? 'HH:MM' : null;
      },
    );
  }
}
