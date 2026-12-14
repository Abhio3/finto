import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme.dart';
import '../../data/excel_backup.dart';
import '../../state/providers.dart';
import 'privacy_policy_dialog.dart';

Future<void> showBackupSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.canvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (ctx) => const _BackupSheet(),
  );
}

class _BackupSheet extends ConsumerStatefulWidget {
  const _BackupSheet();

  @override
  ConsumerState<_BackupSheet> createState() => _BackupSheetState();
}

class _BackupSheetState extends ConsumerState<_BackupSheet> {
  bool _busy = false;
  String? _statusMessage;
  bool _isError = false;

  Future<void> _shareXlsx(String fileName, Uint8List bytes) async {
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null ? null : (box.localToGlobal(Offset.zero) & box.size);
    try {
      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, fileName));
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'Finto Excel Backup',
          sharePositionOrigin: origin,
        ),
      );
    } on MissingPluginException {
      // Fallback to FilePicker.saveFile if share_plus native plugin isn't registered
      try {
        final savedUri = await FilePicker.saveFile(
          fileName: fileName,
          bytes: bytes,
          mimeType:
              'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        );
        if (savedUri == null) {
          throw StateError('Save cancelled.');
        }
      } on MissingPluginException {
        throw StateError(
          'Native export plugins are not loaded in this hot-restarted session. '
          'Stop the app and run a fresh build (flutter run).',
        );
      }
    }
  }

  Future<void> _exportData() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      final db = ref.read(databaseProvider);
      final bytes = await exportDatabaseToExcelBytes(db);
      final stamp = DateFormat('yyyyMMdd-HHmm').format(DateTime.now());
      await _shareXlsx('finto-backup-$stamp.xlsx', bytes);
      if (mounted) {
        setState(() {
          _statusMessage = 'Exported Excel backup (finto-backup-$stamp.xlsx).';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isError = true;
          _statusMessage = 'Export failed: $e';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _downloadTemplate() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      final bytes = buildSampleTemplateExcelBytes();
      await _shareXlsx('finto-sample-template.xlsx', bytes);
      if (mounted) {
        setState(() {
          _statusMessage = 'Sample template ready (finto-sample-template.xlsx).';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isError = true;
          _statusMessage = 'Could not create template: $e';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importData() async {
    if (_busy) return;
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
    );
    if (files.isEmpty || !mounted) return;

    final file = files.first;
    final len = await file.length();
    if (len != null && len > 10 * 1024 * 1024) {
      if (mounted) {
        setState(() {
          _isError = true;
          _statusMessage = 'Import failed: file exceeds 10 MB limit.';
        });
      }
      return;
    }
    final bytes = await file.readAsBytes();
    if (!mounted) return;

    final mode = await showDialog<_ImportMode>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import Excel Data'),
        content: const Text(
          'Choose whether to replace your current phone data with this file, '
          'or merge the imported records into your existing data.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(_ImportMode.merge),
            child: const Text('Merge'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(_ImportMode.replace),
            child: const Text('Replace All'),
          ),
        ],
      ),
    );
    if (mode == null || !mounted) return;

    setState(() {
      _busy = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      final result = await importExcelBytesIntoDatabase(
        ref.read(databaseProvider),
        bytes,
        replaceExisting: mode == _ImportMode.replace,
      );
      if (mounted) {
        setState(() {
          _statusMessage =
              'Imported ${result.incomesCount} incomes, ${result.spendsCount} spends, '
              '${result.loansCount} loans (${result.installmentsCount} EMIs), '
              'and ${result.savingsCount} savings plans.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isError = true;
          _statusMessage = 'Import failed: $e';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Backup & Migration', style: AppTypography.titleLg),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Export all your spends, incomes, loans (including Paid/Pending EMIs), '
              'and savings into an Excel (.xlsx) file to move to a new phone.',
              style: AppTypography.bodyMd,
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: _busy ? null : _exportData,
              icon: const Icon(Icons.upload_file_outlined, size: 20),
              label: Text(_busy ? 'Working...' : 'Export All Data (.xlsx)'),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: _busy ? null : _importData,
              icon: const Icon(Icons.download_outlined, size: 20),
              label: const Text('Import from Excel (.xlsx)'),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: _busy ? null : _downloadTemplate,
              icon: const Icon(Icons.table_view_outlined, size: 20),
              label: const Text('Sample Template (.xlsx)'),
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: _isError
                      ? AppColors.signaturePeach.withValues(alpha: 0.35)
                      : AppColors.signatureMint.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Text(
                  _statusMessage!,
                  style: AppTypography.bodyMd.copyWith(
                    color: _isError ? AppColors.signatureCoral : AppColors.signatureForest,
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: TextButton.icon(
                onPressed: () => showPrivacyPolicyDialog(context),
                icon: const Icon(Icons.shield_outlined, size: 18),
                label: const Text('Offline Privacy Policy'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _ImportMode { merge, replace }
