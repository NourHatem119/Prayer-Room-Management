import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/day_time.dart';
import '../../models/prayer_day.dart';
import '../admin_controller.dart';
import '../widgets/day_editor_dialog.dart';

/// Spreadsheet-style month view for rapid navigation and per-date editing.
/// Past dates are visually locked (greyed, no edit) per the spec.
class GridPage extends StatelessWidget {
  const GridPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AdminController>();
    final month = controller.visibleMonth;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _MonthBar(controller: controller),
        const Divider(height: 1),
        Expanded(
          child: controller.loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  scrollDirection: Axis.vertical,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: _GridTable(
                      controller: controller,
                      month: month,
                      daysInMonth: daysInMonth,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _MonthBar extends StatelessWidget {
  const _MonthBar({required this.controller});
  final AdminController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton.filledTonal(
            onPressed: controller.previousMonth,
            icon: const Icon(Icons.chevron_left),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 220,
            child: Text(
              DateFormat('MMMM yyyy').format(controller.visibleMonth),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(width: 12),
          IconButton.filledTonal(
            onPressed: controller.nextMonth,
            icon: const Icon(Icons.chevron_right),
          ),
          const SizedBox(width: 24),
          TextButton.icon(
            onPressed: () => controller.goToMonth(controller.today),
            icon: const Icon(Icons.today),
            label: const Text('This month'),
          ),
          if (controller.canFetchFromApi) ...[
            const SizedBox(width: 16),
            FilledButton.icon(
              onPressed: controller.fetching
                  ? null
                  : () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final message = await controller
                          .fetchVisibleMonthFromApi();
                      messenger.showSnackBar(
                        SnackBar(content: Text(message)),
                      );
                    },
              icon: controller.fetching
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_download_outlined),
              label: Text(
                controller.fetching ? 'Fetching…' : 'Fetch from Aladhan',
              ),
            ),
          ],
          const Spacer(),
          _LegendDot(color: Colors.green, label: 'Has data'),
          const SizedBox(width: 16),
          _LegendDot(color: Colors.grey, label: 'Locked (past)'),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _GridTable extends StatelessWidget {
  const _GridTable({
    required this.controller,
    required this.month,
    required this.daysInMonth,
  });

  final AdminController controller;
  final DateTime month;
  final int daysInMonth;

  static const _headers = [
    'Date',
    'Day',
    'Fajr',
    'Sunrise',
    'Zuhr',
    'Asr',
    'Maghrib',
    'Isha',
    'Source',
    '',
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DataTable(
      headingRowColor: WidgetStatePropertyAll(
        scheme.primary.withValues(alpha: 0.08),
      ),
      columnSpacing: 22,
      columns: [for (final h in _headers) DataColumn(label: Text(h))],
      rows: [
        for (var d = 1; d <= daysInMonth; d++)
          _buildRow(context, DateTime(month.year, month.month, d)),
      ],
    );
  }

  DataRow _buildRow(BuildContext context, DateTime date) {
    final day = controller.dayFor(date);
    final past = controller.isPast(date);
    final isFriday = date.weekday == DateTime.friday;

    String pair(DayTime? a, DayTime? j) {
      final as = a?.format() ?? '—';
      final js = j?.format() ?? '—';
      return '$as / $js';
    }

    Color? rowColor;
    if (past) {
      rowColor = Colors.grey.withValues(alpha: 0.12);
    } else if (isFriday) {
      rowColor = Colors.amber.withValues(alpha: 0.06);
    }

    final textStyle = past ? const TextStyle(color: Colors.grey) : null;

    return DataRow(
      color: rowColor == null ? null : WidgetStatePropertyAll(rowColor),
      cells: [
        DataCell(Text(DateFormat('d MMM').format(date), style: textStyle)),
        DataCell(Text(DateFormat('EEE').format(date), style: textStyle)),
        DataCell(Text(pair(day?.fajrAdhan, day?.fajrJamaah), style: textStyle)),
        DataCell(Text(day?.shorouq?.format() ?? '—', style: textStyle)),
        DataCell(
          Text(
            pair(day?.zuhrAdhan, day?.effectiveZuhrJamaah),
            style: textStyle,
          ),
        ),
        DataCell(Text(pair(day?.asrAdhan, day?.asrJamaah), style: textStyle)),
        DataCell(
          Text(pair(day?.maghribAdhan, day?.maghribJamaah), style: textStyle),
        ),
        DataCell(Text(pair(day?.ishaAdhan, day?.ishaJamaah), style: textStyle)),
        DataCell(_SourceChip(source: day?.source)),
        DataCell(
          past
              ? const Icon(Icons.lock_outline, size: 18, color: Colors.grey)
              : Row(
                  children: [
                    IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      onPressed: () => _edit(context, date, day),
                    ),
                    if (day != null)
                      IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: () => _delete(context, date),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Future<void> _edit(
    BuildContext context,
    DateTime date,
    PrayerDay? existing,
  ) async {
    final edited = await DayEditorDialog.show(
      context,
      date: date,
      existing: existing,
    );
    if (edited == null || !context.mounted) return;
    final error = await controller.saveDay(edited);
    if (!context.mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _delete(BuildContext context, DateTime date) async {
    final error = await controller.deleteDay(date);
    if (!context.mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }
}

class _SourceChip extends StatelessWidget {
  const _SourceChip({required this.source});
  final PrayerSource? source;

  @override
  Widget build(BuildContext context) {
    if (source == null) {
      return const Text('—', style: TextStyle(color: Colors.grey));
    }
    final (label, color) = switch (source!) {
      PrayerSource.csv => ('CSV', Colors.blue),
      PrayerSource.manual => ('Manual', Colors.purple),
      PrayerSource.api => ('API', Colors.orange),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 12)),
    );
  }
}
