import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/prayer_repository.dart';
import '../../services/csv_picker/csv_picker.dart';
import '../../services/csv_service.dart';
import '../admin_controller.dart';

/// CSV ingestion tool: pick (or paste) a monthly/yearly CSV, validate it
/// against the schema, preview the result, then import.
class UploadPage extends StatefulWidget {
  const UploadPage({super.key});

  @override
  State<UploadPage> createState() => _UploadPageState();
}

class _UploadPageState extends State<UploadPage> {
  final _csv = const CsvService();
  final _pasteController = TextEditingController();

  String? _fileName;
  CsvParseResult? _result;
  ImportResult? _imported;
  bool _busy = false;

  @override
  void dispose() {
    _pasteController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    setState(() => _busy = true);
    try {
      final picked = await pickCsvFile();
      if (picked == null) {
        setState(() => _busy = false);
        return;
      }
      _pasteController.text = picked.content;
      _validate(name: picked.name);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not read file: $e')),
        );
      }
      setState(() => _busy = false);
    }
  }

  void _validate({String? name}) {
    final raw = _pasteController.text;
    setState(() {
      _fileName = name ?? _fileName;
      _result = raw.trim().isEmpty ? null : _csv.parse(raw);
      _imported = null;
      _busy = false;
    });
  }

  Future<void> _import() async {
    final result = _result;
    if (result == null || !result.hasData) return;
    final controller = context.read<AdminController>();
    setState(() => _busy = true);
    final outcome = await controller.importDays(result.days);
    if (!mounted) return;
    setState(() {
      _imported = outcome;
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Upload Prayer Times',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Import an entire month or year of explicit Adhan and Jama\'ah '
              'times. Past-dated rows are skipped automatically.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            _DropZone(busy: _busy, fileName: _fileName, onPick: _pickFile),
            const SizedBox(height: 16),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Or paste CSV text directly'),
              childrenPadding: const EdgeInsets.only(bottom: 12),
              children: [
                TextField(
                  controller: _pasteController,
                  maxLines: 8,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                  decoration: const InputDecoration(
                    hintText: 'Date,Fajr_Adhan,Fajr_Jamaah,Shorouq,...',
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    FilledButton.tonal(
                      onPressed: () => _validate(),
                      child: const Text('Validate'),
                    ),
                    const SizedBox(width: 12),
                    TextButton.icon(
                      onPressed: () {
                        _pasteController.text = CsvService.template();
                        _validate(name: 'template.csv');
                      },
                      icon: const Icon(Icons.description_outlined),
                      label: const Text('Load template'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (result != null) _ResultPanel(result: result),
            if (result != null && result.hasData) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy ? null : _import,
                icon: const Icon(Icons.cloud_upload_outlined),
                label: Text('Import ${result.days.length} day(s)'),
              ),
            ],
            if (_imported != null) ...[
              const SizedBox(height: 16),
              _ImportSummary(result: _imported!),
            ],
          ],
        ),
      ),
    );
  }
}

class _DropZone extends StatelessWidget {
  const _DropZone({
    required this.busy,
    required this.fileName,
    required this.onPick,
  });

  final bool busy;
  final String? fileName;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: busy ? null : onPick,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 40),
        decoration: BoxDecoration(
          color: scheme.primary.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: scheme.primary.withValues(alpha: 0.4),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Icon(Icons.upload_file, size: 48, color: scheme.primary),
            const SizedBox(height: 12),
            Text(
              fileName == null
                  ? 'Click to choose a CSV file'
                  : 'Loaded: $fileName',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Expected columns: Date, Fajr_Adhan, Fajr_Jamaah, Shorouq, …',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (busy) ...[
              const SizedBox(height: 16),
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({required this.result});
  final CsvParseResult result;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  result.hasData ? Icons.check_circle : Icons.error,
                  color: result.hasData ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 8),
                Text(
                  '${result.days.length} valid row(s), '
                  '${result.errors.length} issue(s)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            if (result.hasErrors) ...[
              const Divider(),
              ...result.errors
                  .take(20)
                  .map(
                    (e) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• ', style: TextStyle(color: Colors.red)),
                          Expanded(
                            child: Text(
                              e,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              if (result.errors.length > 20)
                Text('…and ${result.errors.length - 20} more'),
            ],
          ],
        ),
      ),
    );
  }
}

class _ImportSummary extends StatelessWidget {
  const _ImportSummary({required this.result});
  final ImportResult result;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.green.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.task_alt, color: Colors.green),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Imported ${result.imported} day(s). '
              '${result.skippedPast} skipped (already in the past).',
            ),
          ),
        ],
      ),
    );
  }
}
