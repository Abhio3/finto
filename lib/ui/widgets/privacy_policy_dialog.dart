import 'package:flutter/material.dart';

import '../../core/theme.dart';

const String privacyPolicyTitle = 'Privacy Policy';

/// Displays the app's offline-first privacy policy inside the app.
Future<void> showPrivacyPolicyDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text(privacyPolicyTitle),
      content: const SingleChildScrollView(
        child: Text(
          'This app works 100% offline with no backend servers, no user accounts, '
          'no ads, no analytics SDKs, and no SMS or bank-account permissions.\n\n'
          'All entries you record (name, incomes, daily spends, loans, and savings) '
          'are stored strictly in a local SQLite database on your device. Nothing '
          'is transmitted or shared with any third party.\n\n'
          'Updating the app preserves your existing local database. Uninstalling '
          'the app removes local app data from your device.',
          style: AppTypography.bodyMd,
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}
