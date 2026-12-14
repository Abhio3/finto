import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';

import '../core/money.dart';
import '../domain/savings_calculator.dart';
import '../domain/spend_category.dart';
import 'database.dart';

class ExcelImportResult {
  const ExcelImportResult({
    required this.incomesCount,
    required this.spendsCount,
    required this.loansCount,
    required this.installmentsCount,
    required this.savingsCount,
    required this.topUpsCount,
  });

  final int incomesCount;
  final int spendsCount;
  final int loansCount;
  final int installmentsCount;
  final int savingsCount;
  final int topUpsCount;
}

final DateFormat _dtFmt = DateFormat('yyyy-MM-dd HH:mm:ss');
final DateFormat _dFmt = DateFormat('yyyy-MM-dd');
final DateFormat _mFmt = DateFormat('yyyy-MM');

CellValue _numCell(int paise) {
  if (paise % 100 == 0) return IntCellValue(paise ~/ 100);
  return DoubleCellValue(paise / 100.0);
}

CellValue _textCell(String s) => TextCellValue(s);

void _writeSheet(
  Excel excel,
  String name,
  List<String> headers,
  List<List<CellValue>> rows,
) {
  final sheet = excel[name];
  sheet.appendRow(headers.map(_textCell).toList());
  for (final r in rows) {
    sheet.appendRow(r);
  }
}

/// Exports the entire local SQLite database into a multi-sheet `.xlsx` workbook.
Future<Uint8List> exportDatabaseToExcelBytes(AppDatabase db) async {
  final profile = await db.getSingleUserProfile();
  final incomes = await db.getAllIncomesList();
  final spends = await db.getAllSpendsList();
  final loans = await db.getAllLoansWithInstallments();
  final savings = await db.getAllSavingsPlansWithTopUps();

  final excel = Excel.createExcel();
  final now = DateTime.now();

  _writeSheet(
    excel,
    'Profile',
    ['user_name', 'exported_at'],
    [
      if (profile != null)
        [_textCell(profile.name), _textCell(_dtFmt.format(now))],
    ],
  );

  _writeSheet(
    excel,
    'Incomes',
    ['id', 'title', 'amount_inr', 'is_recurring', 'month', 'created_at'],
    [
      for (final inc in incomes)
        [
          IntCellValue(inc.id),
          _textCell(inc.title),
          _numCell(inc.amountPaise),
          BoolCellValue(inc.isRecurring),
          _textCell(_mFmt.format(inc.month)),
          _textCell(_dtFmt.format(inc.createdAt)),
        ],
    ],
  );

  _writeSheet(
    excel,
    'Spends',
    ['id', 'title', 'category', 'amount_inr', 'is_recurring', 'added_date_time'],
    [
      for (final s in spends)
        [
          IntCellValue(s.id),
          _textCell(s.title),
          _textCell(SpendCategory.fromStorage(s.category).label),
          _numCell(s.amountPaise),
          BoolCellValue(s.isRecurring),
          _textCell(_dtFmt.format(s.spentAt)),
        ],
    ],
  );

  _writeSheet(
    excel,
    'Loans',
    [
      'loan_id',
      'title',
      'monthly_amount_inr',
      'due_day',
      'from_month',
      'to_month',
      'paid_count',
      'total_count',
      'status_summary',
      'created_at',
    ],
    [
      for (final item in loans)
        [
          IntCellValue(item.loan.id),
          _textCell(item.loan.title),
          _numCell(item.loan.amountPaise),
          IntCellValue(item.loan.dueDay),
          _textCell(_mFmt.format(item.loan.fromMonth)),
          _textCell(_mFmt.format(item.loan.toMonth)),
          IntCellValue(item.paidCount),
          IntCellValue(item.installments.length),
          _textCell(item.isFullyPaid ? 'Paid' : '${item.pendingCount} Pending'),
          _textCell(_dtFmt.format(item.loan.createdAt)),
        ],
    ],
  );

  _writeSheet(
    excel,
    'Loan_Installments',
    ['loan_id', 'loan_title', 'due_date', 'amount_inr', 'status', 'paid_at'],
    [
      for (final item in loans)
        for (final inst in item.installments)
          [
            IntCellValue(item.loan.id),
            _textCell(item.loan.title),
            _textCell(_dFmt.format(inst.dueDate)),
            _numCell(inst.amountPaise),
            _textCell(inst.isPaid ? 'Paid' : 'Pending'),
            _textCell(inst.paidAt == null ? '' : _dtFmt.format(inst.paidAt!)),
          ],
    ],
  );

  _writeSheet(
    excel,
    'Savings',
    [
      'plan_id',
      'plan_name',
      'type',
      'amount_inr',
      'annual_return_percent',
      'frequency',
      'start_date',
      'end_date',
      'current_balance_inr',
      'expected_returns_inr',
      'created_at',
    ],
    [
      for (final item in savings)
        () {
          final m = computeSavingsMetrics(item, asOf: now);
          return [
            IntCellValue(item.plan.id),
            _textCell(item.plan.name),
            _textCell(item.plan.planType),
            _numCell(item.plan.amountPaise),
            DoubleCellValue(item.plan.annualReturnPercent),
            _textCell(item.plan.frequency),
            _textCell(_dFmt.format(item.plan.startDate)),
            _textCell(
              item.plan.endDate == null ? '' : _dFmt.format(item.plan.endDate!),
            ),
            _numCell(m.currentBalancePaise),
            _numCell(m.expectedReturnsPaise),
            _textCell(_dtFmt.format(item.plan.createdAt)),
          ];
        }(),
    ],
  );

  _writeSheet(
    excel,
    'Savings_TopUps',
    ['plan_id', 'plan_name', 'amount_inr', 'deposited_at'],
    [
      for (final item in savings)
        for (final topUp in item.topUps)
          [
            IntCellValue(item.plan.id),
            _textCell(item.plan.name),
            _numCell(topUp.amountPaise),
            _textCell(_dtFmt.format(topUp.depositedAt)),
          ],
    ],
  );

  _writeSheet(
    excel,
    'Savings_Installments',
    ['plan_id', 'plan_name', 'due_date', 'amount_inr', 'status', 'paid_at'],
    [
      for (final item in savings)
        for (final inst in item.installments)
          [
            IntCellValue(item.plan.id),
            _textCell(item.plan.name),
            _textCell(_dFmt.format(inst.dueDate)),
            _numCell(inst.amountPaise),
            _textCell(inst.isPaid ? 'Paid' : 'Pending'),
            _textCell(inst.paidAt == null ? '' : _dtFmt.format(inst.paidAt!)),
          ],
    ],
  );

  if (excel.tables.containsKey('Sheet1')) {
    excel.delete('Sheet1');
  }

  final bytes = excel.encode();
  if (bytes == null) {
    throw StateError('Failed to encode Excel workbook.');
  }
  return Uint8List.fromList(bytes);
}

/// Builds a sample `.xlsx` template showing the exact sheet structure for import.
Uint8List buildSampleTemplateExcelBytes() {
  final excel = Excel.createExcel();
  final now = DateTime.now();
  final thisMonth = _mFmt.format(now);
  final nextMonth = _mFmt.format(DateTime(now.year, now.month + 1, 1));
  final todayStr = _dFmt.format(now);
  final nowStr = _dtFmt.format(now);

  _writeSheet(
    excel,
    'Profile',
    ['user_name', 'exported_at'],
    [
      [_textCell('Abhishek'), _textCell(nowStr)],
    ],
  );

  _writeSheet(
    excel,
    'Incomes',
    ['id', 'title', 'amount_inr', 'is_recurring', 'month', 'created_at'],
    [
      [
        IntCellValue(1),
        _textCell('Salary'),
        IntCellValue(14000),
        BoolCellValue(true),
        _textCell(thisMonth),
        _textCell(nowStr),
      ],
    ],
  );

  _writeSheet(
    excel,
    'Spends',
    ['id', 'title', 'category', 'amount_inr', 'is_recurring', 'added_date_time'],
    [
      [
        IntCellValue(1),
        _textCell('Coffee'),
        _textCell('Snacks'),
        IntCellValue(50),
        BoolCellValue(false),
        _textCell(nowStr),
      ],
      [
        IntCellValue(2),
        _textCell('WiFi Bill'),
        _textCell('Bills'),
        IntCellValue(799),
        BoolCellValue(true),
        _textCell(nowStr),
      ],
    ],
  );

  _writeSheet(
    excel,
    'Loans',
    [
      'loan_id',
      'title',
      'monthly_amount_inr',
      'due_day',
      'from_month',
      'to_month',
      'paid_count',
      'total_count',
      'status_summary',
      'created_at',
    ],
    [
      [
        IntCellValue(1),
        _textCell('Phone EMI'),
        IntCellValue(2000),
        IntCellValue(5),
        _textCell(thisMonth),
        _textCell(nextMonth),
        IntCellValue(1),
        IntCellValue(2),
        _textCell('1 Pending'),
        _textCell(nowStr),
      ],
    ],
  );

  _writeSheet(
    excel,
    'Loan_Installments',
    ['loan_id', 'loan_title', 'due_date', 'amount_inr', 'status', 'paid_at'],
    [
      [
        IntCellValue(1),
        _textCell('Phone EMI'),
        _textCell(_dFmt.format(clampDayInMonth(now.year, now.month, 5))),
        IntCellValue(2000),
        _textCell('Paid'),
        _textCell(nowStr),
      ],
      [
        IntCellValue(1),
        _textCell('Phone EMI'),
        _textCell(_dFmt.format(clampDayInMonth(now.year, now.month + 1, 5))),
        IntCellValue(2000),
        _textCell('Pending'),
        _textCell(''),
      ],
    ],
  );

  _writeSheet(
    excel,
    'Savings',
    [
      'plan_id',
      'plan_name',
      'type',
      'amount_inr',
      'annual_return_percent',
      'frequency',
      'start_date',
      'end_date',
      'current_balance_inr',
      'expected_returns_inr',
      'created_at',
    ],
    [
      [
        IntCellValue(1),
        _textCell('Monthly Gold'),
        _textCell('gold'),
        IntCellValue(8000),
        DoubleCellValue(0),
        _textCell('monthly'),
        _textCell(todayStr),
        _textCell(''),
        IntCellValue(8000),
        IntCellValue(0),
        _textCell(nowStr),
      ],
    ],
  );

  _writeSheet(
    excel,
    'Savings_TopUps',
    ['plan_id', 'plan_name', 'amount_inr', 'deposited_at'],
    const [],
  );

  _writeSheet(
    excel,
    'Savings_Installments',
    ['plan_id', 'plan_name', 'due_date', 'amount_inr', 'status', 'paid_at'],
    [
      [
        IntCellValue(1),
        _textCell('Monthly Gold'),
        _textCell(todayStr),
        IntCellValue(8000),
        _textCell('Paid'),
        _textCell(nowStr),
      ],
      [
        IntCellValue(1),
        _textCell('Monthly Gold'),
        _textCell(_dFmt.format(clampDayInMonth(now.year, now.month + 1, now.day))),
        IntCellValue(8000),
        _textCell('Pending'),
        _textCell(''),
      ],
    ],
  );

  if (excel.tables.containsKey('Sheet1')) {
    excel.delete('Sheet1');
  }

  final bytes = excel.encode();
  if (bytes == null) {
    throw StateError('Failed to encode sample template.');
  }
  return Uint8List.fromList(bytes);
}

String _cellStr(Data? cell) {
  final val = cell?.value;
  if (val == null) return '';
  return switch (val) {
    TextCellValue() => val.value.text ?? '',
    IntCellValue() => val.value.toString(),
    DoubleCellValue() => val.value.toString(),
    BoolCellValue() => val.value.toString(),
    DateCellValue() =>
      _dFmt.format(DateTime(val.year, val.month, val.day)),
    DateTimeCellValue() => _dtFmt.format(val.asDateTimeLocal()),
    _ => val.toString(),
  }.trim();
}

int? _cellPaise(Data? cell) {
  final val = cell?.value;
  if (val == null) return null;
  if (val is IntCellValue) {
    if (val.value <= 0 || val.value > 900000000000000) return null;
    return val.value * 100;
  }
  if (val is DoubleCellValue) {
    return parseInrToPaise(val.value.toStringAsFixed(2));
  }
  return parseInrToPaise(_cellStr(cell));
}

bool _cellBool(Data? cell, {bool fallback = false}) {
  final val = cell?.value;
  if (val is BoolCellValue) return val.value;
  final s = _cellStr(cell).toLowerCase();
  if (s == 'true' || s == '1' || s == 'yes' || s == 'paid') return true;
  if (s == 'false' || s == '0' || s == 'no' || s == 'pending') return false;
  return fallback;
}

DateTime? _cellDateTime(Data? cell) {
  final val = cell?.value;
  if (val == null) return null;
  if (val is DateTimeCellValue) return val.asDateTimeLocal();
  if (val is DateCellValue) return DateTime(val.year, val.month, val.day);
  final s = _cellStr(cell);
  if (s.isEmpty) return null;
  if (RegExp(r'^\d{4}-\d{2}$').hasMatch(s)) {
    final parts = s.split('-');
    return DateTime(int.parse(parts[0]), int.parse(parts[1]), 1);
  }
  return DateTime.tryParse(s);
}

String _clampLen(String input, int max) {
  final t = input.trim();
  return t.length <= max ? t : t.substring(0, max);
}

Map<String, int> _headerMap(List<Data?> headerRow) {
  final map = <String, int>{};
  for (var i = 0; i < headerRow.length; i++) {
    final key = _cellStr(headerRow[i]).toLowerCase();
    if (key.isNotEmpty) map[key] = i;
  }
  return map;
}

Data? _col(List<Data?> row, Map<String, int> headers, String name) {
  final idx = headers[name];
  if (idx == null || idx >= row.length) return null;
  return row[idx];
}

/// Imports a `.xlsx` backup or sample template into [db] inside one transaction.
Future<ExcelImportResult> importExcelBytesIntoDatabase(
  AppDatabase db,
  Uint8List bytes, {
  required bool replaceExisting,
}) async {
  late final Excel excel;
  try {
    excel = Excel.decodeBytes(bytes);
  } catch (e) {
    throw FormatException('Invalid Excel (.xlsx) file: $e');
  }

  const knownSheets = {
    'Profile',
    'Incomes',
    'Spends',
    'Loans',
    'Loan_Installments',
    'Savings',
    'Savings_TopUps',
    'Savings_Installments',
  };
  if (!excel.tables.keys.any(knownSheets.contains)) {
    throw const FormatException(
      'No Finto backup sheets found. Use an exported .xlsx file or the Sample Template.',
    );
  }

  var incomesCount = 0;
  var spendsCount = 0;
  var loansCount = 0;
  var installmentsCount = 0;
  var savingsCount = 0;
  var topUpsCount = 0;

  await db.transaction(() async {
    if (replaceExisting) {
      await db.clearAllDataForRestore();
    }

    // 1. Profile
    final profileSheet = excel.tables['Profile'];
    if (profileSheet != null && profileSheet.rows.length > 1) {
      final headers = _headerMap(profileSheet.rows.first);
      for (final row in profileSheet.rows.skip(1)) {
        final name = _clampLen(_cellStr(_col(row, headers, 'user_name')), 80);
        if (name.isNotEmpty) {
          await db.saveUserProfile(name);
          break;
        }
      }
    }

    // 2. Incomes
    final incomeSheet = excel.tables['Incomes'];
    if (incomeSheet != null && incomeSheet.rows.length > 1) {
      final headers = _headerMap(incomeSheet.rows.first);
      for (final row in incomeSheet.rows.skip(1)) {
        final title = _clampLen(_cellStr(_col(row, headers, 'title')), 120);
        final amount = _cellPaise(_col(row, headers, 'amount_inr'));
        if (title.isEmpty || amount == null) continue;
        final isRecurring =
            _cellBool(_col(row, headers, 'is_recurring'), fallback: true);
        final month = _cellDateTime(_col(row, headers, 'month')) ?? DateTime.now();
        await db.addIncome(
          title: title,
          amountPaise: amount,
          isRecurring: isRecurring,
          month: month,
        );
        incomesCount++;
      }
    }

    // 3. Spends
    final spendSheet = excel.tables['Spends'];
    if (spendSheet != null && spendSheet.rows.length > 1) {
      final headers = _headerMap(spendSheet.rows.first);
      for (final row in spendSheet.rows.skip(1)) {
        final title = _clampLen(_cellStr(_col(row, headers, 'title')), 120);
        final amount = _cellPaise(_col(row, headers, 'amount_inr'));
        if (title.isEmpty || amount == null) continue;
        final rawCat = _cellStr(_col(row, headers, 'category')).toLowerCase();
        final cat = SpendCategory.values
            .firstWhere(
              (c) => c.storageValue == rawCat || c.label.toLowerCase() == rawCat,
              orElse: () => SpendCategory.misc,
            )
            .storageValue;
        final isRecurring =
            _cellBool(_col(row, headers, 'is_recurring'), fallback: false);
        final spentAt =
            _cellDateTime(_col(row, headers, 'added_date_time')) ?? DateTime.now();
        await db.addSpend(
          title: title,
          amountPaise: amount,
          category: cat,
          isRecurring: isRecurring,
          spentAt: spentAt,
        );
        spendsCount++;
      }
    }

    // 4. Loans + 5. Loan_Installments
    final loanIdMap = <String, int>{};
    final loanRecords = <int, List<LoanInstallmentsCompanion>>{};
    final loanSheet = excel.tables['Loans'];
    if (loanSheet != null && loanSheet.rows.length > 1) {
      final headers = _headerMap(loanSheet.rows.first);
      for (final row in loanSheet.rows.skip(1)) {
        final oldId = _cellStr(_col(row, headers, 'loan_id'));
        final title = _clampLen(_cellStr(_col(row, headers, 'title')), 120);
        final amount = _cellPaise(_col(row, headers, 'monthly_amount_inr'));
        if (title.isEmpty || amount == null) continue;
        final dueDay =
            (int.tryParse(_cellStr(_col(row, headers, 'due_day'))) ?? 1)
                .clamp(1, 31);
        final fromMonth = normalizeMonth(
          _cellDateTime(_col(row, headers, 'from_month')) ?? DateTime.now(),
        );
        var toMonth = normalizeMonth(
          _cellDateTime(_col(row, headers, 'to_month')) ?? fromMonth,
        );
        if (toMonth.isBefore(fromMonth)) toMonth = fromMonth;

        final newLoanId = await db.into(db.loans).insert(
              LoansCompanion.insert(
                title: title,
                amountPaise: amount,
                dueDay: dueDay,
                fromMonth: fromMonth,
                toMonth: toMonth,
              ),
            );
        if (oldId.isNotEmpty) loanIdMap[oldId] = newLoanId;
        loanRecords[newLoanId] = [];
        loansCount++;
      }
    }

    final instSheet = excel.tables['Loan_Installments'];
    if (instSheet != null && instSheet.rows.length > 1) {
      final headers = _headerMap(instSheet.rows.first);
      for (final row in instSheet.rows.skip(1)) {
        final oldLoanId = _cellStr(_col(row, headers, 'loan_id'));
        final mappedId = loanIdMap[oldLoanId];
        if (mappedId == null) continue;
        final dueDate = _cellDateTime(_col(row, headers, 'due_date'));
        final amount = _cellPaise(_col(row, headers, 'amount_inr'));
        if (dueDate == null || amount == null) continue;
        final isPaid = _cellBool(_col(row, headers, 'status'), fallback: false);
        final paidAt = _cellDateTime(_col(row, headers, 'paid_at'));
        loanRecords[mappedId]!.add(
          LoanInstallmentsCompanion.insert(
            loanId: mappedId,
            dueDate: dueDate,
            amountPaise: amount,
            isPaid: Value(isPaid),
            paidAt: Value(isPaid ? (paidAt ?? dueDate) : null),
          ),
        );
      }
    }

    // Insert collected installments (or generate defaults if Loan_Installments had none for a loan)
    for (final entry in loanRecords.entries) {
      if (entry.value.isNotEmpty) {
        await db.batch((b) => b.insertAll(db.loanInstallments, entry.value));
        installmentsCount += entry.value.length;
      } else {
        final loan = await (db.select(db.loans)
              ..where((t) => t.id.equals(entry.key)))
            .getSingle();
        final months = monthsBetween(loan.fromMonth, loan.toMonth);
        final generated = months
            .map(
              (m) => LoanInstallmentsCompanion.insert(
                loanId: loan.id,
                dueDate: clampDayInMonth(m.year, m.month, loan.dueDay),
                amountPaise: loan.amountPaise,
              ),
            )
            .toList();
        if (generated.isNotEmpty) {
          await db.batch((b) => b.insertAll(db.loanInstallments, generated));
          installmentsCount += generated.length;
        }
      }
    }

    // 6. Savings + 7. Savings_TopUps + 8. Savings_Installments
    final planIdMap = <String, int>{};
    final hasExplicitInstSheet =
        (excel.tables['Savings_Installments']?.rows.length ?? 0) > 1;
    final savingsSheet = excel.tables['Savings'];
    if (savingsSheet != null && savingsSheet.rows.length > 1) {
      final headers = _headerMap(savingsSheet.rows.first);
      for (final row in savingsSheet.rows.skip(1)) {
        final oldPlanId = _cellStr(_col(row, headers, 'plan_id'));
        final name = _clampLen(_cellStr(_col(row, headers, 'plan_name')), 120);
        final amount = _cellPaise(_col(row, headers, 'amount_inr'));
        if (name.isEmpty || amount == null) continue;
        final rawType = _cellStr(_col(row, headers, 'type')).toLowerCase();
        final planType = SavingsType.values
            .firstWhere(
              (t) =>
                  t.storageValue == rawType ||
                  t.label.toLowerCase() == rawType,
              orElse: () => SavingsType.personalBank,
            )
            .storageValue;
        final rate = (double.tryParse(
                  _cellStr(_col(row, headers, 'annual_return_percent')),
                ) ??
                0.0)
            .clamp(0.0, 100.0);
        final rawFreq = _cellStr(_col(row, headers, 'frequency')).toLowerCase();
        final freq = SavingsFrequency.values
            .firstWhere(
              (f) =>
                  f.storageValue == rawFreq ||
                  f.label.toLowerCase() == rawFreq,
              orElse: () => SavingsFrequency.monthly,
            )
            .storageValue;
        final startDate =
            _cellDateTime(_col(row, headers, 'start_date')) ?? DateTime.now();
        final endDate = _cellDateTime(_col(row, headers, 'end_date'));

        final newPlanId = await db.createSavingsPlan(
          name: name,
          planType: planType,
          amountPaise: amount,
          annualReturnPercent: planType == SavingsType.gold.storageValue ? 0.0 : rate,
          frequency: freq,
          startDate: startDate,
          endDate: endDate,
          generateInstallments: !hasExplicitInstSheet,
        );
        if (oldPlanId.isNotEmpty) planIdMap[oldPlanId] = newPlanId;
        savingsCount++;
      }
    }

    final savingsInstSheet = excel.tables['Savings_Installments'];
    if (savingsInstSheet != null && savingsInstSheet.rows.length > 1) {
      final headers = _headerMap(savingsInstSheet.rows.first);
      final perPlan = <int, List<SavingsInstallmentsCompanion>>{};
      for (final row in savingsInstSheet.rows.skip(1)) {
        final oldPlanId = _cellStr(_col(row, headers, 'plan_id'));
        final mappedId = planIdMap[oldPlanId];
        if (mappedId == null) continue;
        final dueDate = _cellDateTime(_col(row, headers, 'due_date'));
        final amount = _cellPaise(_col(row, headers, 'amount_inr'));
        if (dueDate == null || amount == null) continue;
        final isPaid = _cellBool(_col(row, headers, 'status'), fallback: false);
        final paidAt = _cellDateTime(_col(row, headers, 'paid_at'));
        perPlan.putIfAbsent(mappedId, () => []).add(
              SavingsInstallmentsCompanion.insert(
                planId: mappedId,
                dueDate: dueDate,
                amountPaise: amount,
                isPaid: Value(isPaid),
                paidAt: Value(isPaid ? (paidAt ?? dueDate) : null),
              ),
            );
      }
      for (final entry in perPlan.entries) {
        await db.batch((b) => b.insertAll(db.savingsInstallments, entry.value));
      }
    }

    final topUpSheet = excel.tables['Savings_TopUps'];
    if (topUpSheet != null && topUpSheet.rows.length > 1) {
      final headers = _headerMap(topUpSheet.rows.first);
      for (final row in topUpSheet.rows.skip(1)) {
        final oldPlanId = _cellStr(_col(row, headers, 'plan_id'));
        final mappedId = planIdMap[oldPlanId];
        if (mappedId == null) continue;
        final amount = _cellPaise(_col(row, headers, 'amount_inr'));
        if (amount == null) continue;
        final depositedAt =
            _cellDateTime(_col(row, headers, 'deposited_at')) ?? DateTime.now();
        await db.addSavingsTopUp(
          planId: mappedId,
          amountPaise: amount,
          depositedAt: depositedAt,
        );
        topUpsCount++;
      }
    }
  });

  return ExcelImportResult(
    incomesCount: incomesCount,
    spendsCount: spendsCount,
    loansCount: loansCount,
    installmentsCount: installmentsCount,
    savingsCount: savingsCount,
    topUpsCount: topUpsCount,
  );
}
