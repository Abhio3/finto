import 'package:drift/native.dart';
import 'package:finance_tracker/data/database.dart';
import 'package:finance_tracker/main.dart';
import 'package:finance_tracker/state/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'onboards name & income, subtracts spends, and hides returns for Gold',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
          ],
          child: const FinanceTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Onboarding screen appears first
      expect(find.text('Welcome'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Your Name'),
        'Abhishek',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Income Amount (₹)'),
        '50000',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();

      // Personalized greeting and no Quick Add button
      expect(find.textContaining('Abhishek!'), findsOneWidget);
      expect(find.text('Quick Add'), findsNothing);
      expect(find.text('Income ₹50,000  •  Balance ₹50,000'), findsOneWidget);

      // 4 main navigation destinations
      final navBar = find.byType(NavigationBar);
      expect(find.descendant(of: navBar, matching: find.text('Dashboard')), findsOneWidget);
      expect(find.descendant(of: navBar, matching: find.text('Spends')), findsOneWidget);
      expect(find.descendant(of: navBar, matching: find.text('Loans')), findsOneWidget);
      expect(find.descendant(of: navBar, matching: find.text('Savings')), findsOneWidget);

      // Plus button next to Recent Spends adds a recurring Food spend and subtracts from income
      await tester.tap(find.byTooltip('Add spend'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'What did you spend on?'),
        'Lunch',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount (₹)'),
        '250',
      );
      await tester.tap(find.widgetWithText(ChoiceChip, 'Food'));
      await tester.tap(find.text('Recurring spend (every month)'));
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.text('Lunch'), findsWidgets);
      expect(find.text('Income ₹50,000  •  Balance ₹49,750'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Savings (Total)'), 200);
      expect(find.text('Categories'), findsOneWidget);
      expect(find.text('Loans (This Month)'), findsOneWidget);
      expect(find.text('Savings (Total)'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Income'), -200);
      await tester.ensureVisible(find.text('Income'));
      await tester.pumpAndSettle();

      // Open Income & Profile sheet, update name (tests dialog controller lifecycle),
      // and upgrade salary from ₹50,000 to ₹65,000
      await tester.tap(find.text('Income'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(TextButton, 'Abhishek'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Your Name'),
        'Abhi',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Edit income'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount (₹)'),
        '65000',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Update'));
      await tester.pumpAndSettle();

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.textContaining('Abhi!'), findsOneWidget);
      expect(find.text('Income ₹65,000  •  Balance ₹64,750'), findsOneWidget);

      // Switch to Spends and verify recurring spend appears in next month too
      await tester.tap(find.descendant(of: navBar, matching: find.text('Spends')));
      await tester.pumpAndSettle();
      expect(find.text('Monthly Total'), findsWidgets);

      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
      expect(find.text('Lunch'), findsWidgets);

      // Switch to Savings and verify Gold hides Annual Returns & Frequency
      await tester.tap(find.descendant(of: navBar, matching: find.text('Savings')));
      await tester.pumpAndSettle();
      expect(find.text('Total Savings'), findsOneWidget);

      await tester.tap(find.text('Add Plan'));
      await tester.pumpAndSettle();
      expect(find.text('Annual Returns'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Gold'));
      await tester.pumpAndSettle();
      expect(find.text('Annual Returns'), findsNothing);
      expect(find.text('Frequency'), findsNothing);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Unmount ProviderScope, flush Drift's stream-close timer, and close DB before invariant check.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      await db.close();
    },
  );
}
