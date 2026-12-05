import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';

Future<DateTime?> showMonthYearPicker(
  BuildContext context,
  DateTime initial,
) {
  var selectedYear = initial.year;
  var selectedMonth = initial.month;

  return showDialog<DateTime>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () => setState(() => selectedYear--),
            ),
            Text('$selectedYear', style: AppTypography.titleSm),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () => setState(() => selectedYear++),
            ),
          ],
        ),
        content: SizedBox(
          width: 280,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var m = 1; m <= 12; m++)
                ChoiceChip(
                  label: Text(DateFormat('MMM').format(DateTime(selectedYear, m))),
                  selected: selectedMonth == m,
                  onSelected: (_) => setState(() => selectedMonth = m),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(ctx).pop(DateTime(selectedYear, selectedMonth, 1)),
            child: const Text('Select'),
          ),
        ],
      ),
    ),
  );
}
