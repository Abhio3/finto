import 'package:drift/native.dart';
import 'package:finance_tracker/data/database.dart';
import 'package:finance_tracker/main.dart';
import 'package:finance_tracker/state/providers.dart';
import 'package:finance_tracker/ui/screens/daily_spends_screen.dart';
import 'package:finance_tracker/ui/screens/dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'onboards, tracks spends & recurring Gold savings from salary, and opens Backup sheet',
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
        '14000',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();

      // Personalized greeting and header circle buttons
      expect(find.textContaining('Abhishek!'), findsOneWidget);
      expect(find.byTooltip('Income & Profile'), findsOneWidget);
      expect(find.byTooltip('Backup & Restore'), findsOneWidget);
      expect(find.text('₹14,000'), findsOneWidget);
      expect(find.text('Spent ₹0  •  Saved ₹0  •  Income ₹14,000'), findsOneWidget);

      // 4 main navigation destinations
      final navBar = find.byType(NavigationBar);
      expect(find.descendant(of: navBar, matching: find.text('Dashboard')), findsOneWidget);
      expect(find.descendant(of: navBar, matching: find.text('Spends')), findsOneWidget);
      expect(find.descendant(of: navBar, matching: find.text('Loans')), findsOneWidget);
      expect(find.descendant(of: navBar, matching: find.text('Savings')), findsOneWidget);

      // Oval Add Spend button below Recent Spends adds a recurring Food spend
      final dashboardAddSpend = find.descendant(
        of: find.byType(DashboardScreen),
        matching: find.widgetWithText(FilledButton, 'Add Spend'),
      );
      await tester.tap(dashboardAddSpend);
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
      expect(find.text('₹13,750'), findsOneWidget);
      expect(find.text('Spent ₹250  •  Saved ₹0  •  Income ₹14,000'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Savings (Total)'), 200);
      expect(find.text('Categories'), findsOneWidget);
      expect(find.text('Loans (This Month)'), findsOneWidget);
      expect(find.text('Savings (Total)'), findsOneWidget);

      await tester.scrollUntilVisible(find.byTooltip('Backup & Restore'), -200);
      await tester.ensureVisible(find.byTooltip('Backup & Restore'));
      await tester.pumpAndSettle();

      // Open Backup & Restore sheet and verify Excel Export/Import/Template options
      await tester.tap(find.byTooltip('Backup & Restore'));
      await tester.pumpAndSettle();
      expect(find.text('Export All Data (.xlsx)'), findsOneWidget);
      expect(find.text('Import from Excel (.xlsx)'), findsOneWidget);
      expect(find.text('Sample Template (.xlsx)'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Open Income & Profile sheet, update name and salary
      await tester.tap(find.byTooltip('Income & Profile'));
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
        '20000',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Update'));
      await tester.pumpAndSettle();

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.textContaining('Abhi!'), findsOneWidget);

      // Switch to Savings, add ₹8,000/month Gold (hides Annual Returns, keeps Frequency)
      await tester.tap(find.descendant(of: navBar, matching: find.text('Savings')));
      await tester.pumpAndSettle();
      expect(find.text('Total Savings'), findsOneWidget);

      await tester.tap(find.text('Add Plan'));
      await tester.pumpAndSettle();
      expect(find.text('Annual Returns'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Gold'));
      await tester.pumpAndSettle();
      expect(find.text('Annual Returns'), findsNothing);
      expect(find.text('Frequency'), findsOneWidget);
      expect(find.text('No. of months (Opt.)'), findsOneWidget);
      expect(find.text('End date (Opt.)'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Plan name'),
        'Monthly Gold',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount (₹)'),
        '8000',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'No. of months (Opt.)'),
        '6',
      );
      await tester.pumpAndSettle();
      expect(find.text('None'), findsNothing);
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Save Plan'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save Plan'));
      await tester.pumpAndSettle();

      // Newly created 6-month Gold plan expands with 0/6 paid; tap first Pending row to pay it
      expect(find.textContaining('0/6 paid'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Pending').first, 150);
      await tester.ensureVisible(find.text('Pending').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pending').first);
      await tester.pumpAndSettle();
      expect(find.text('Paid'), findsOneWidget);

      // Switch back to Dashboard: Balance = 20000 - 250 - 8000 = ₹11,750
      await tester.tap(find.descendant(of: navBar, matching: find.text('Dashboard')));
      await tester.pumpAndSettle();
      expect(find.text('₹11,750'), findsOneWidget);
      expect(find.text('Spent ₹250  •  Saved ₹8,000  •  Income ₹20,000'), findsOneWidget);

      // Switch to Spends, verify sticky Add Spend button opens bottom sheet, and check next month
      await tester.tap(find.descendant(of: navBar, matching: find.text('Spends')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(DailySpendsScreen),
          matching: find.widgetWithText(FilledButton, 'Add Spend'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('What did you spend on?'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
      expect(find.text('Lunch'), findsWidgets);

      // Create a custom spend category ("Travel") from the Add Spend sheet and verify it tracks properly
      await tester.tap(find.descendant(of: navBar, matching: find.text('Dashboard')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        dashboardAddSpend,
        200,
        scrollable: find
            .descendant(
              of: find.byType(DashboardScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(dashboardAddSpend);
      await tester.pumpAndSettle();
      await tester.tap(dashboardAddSpend);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'What did you spend on?'),
        'Metro',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount (₹)'),
        '100',
      );
      await tester.tap(find.text('New'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Category name'),
        'Travel',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await tester.pumpAndSettle();
      expect(find.text('Travel'), findsOneWidget);
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('Metro'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Travel'), 200);
      expect(find.text('Travel'), findsWidgets);

      // Tap Calc in bottom nav: opens calculator bottom sheet over the same Dashboard screen
      await tester.tap(find.descendant(of: navBar, matching: find.text('Calc')));
      await tester.pumpAndSettle();
      expect(find.text('Calculator'), findsOneWidget);

      await tester.tap(find.text('7'));
      await tester.tap(find.text('×'));
      await tester.tap(find.text('8'));
      await tester.tap(find.text('='));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('calculator_display'))).data,
        '56',
      );

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Calculator'), findsNothing);
      // Still on Dashboard screen (same screen underneath)
      expect(find.text('Categories'), findsOneWidget);

      // Switch to Loans, add a ₹3,000/mo loan, mark first EMI Paid, and verify Balance deducts it
      await tester.tap(find.descendant(of: navBar, matching: find.text('Loans')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Add Loan'));
      await tester.pumpAndSettle();
      expect(find.text('Due date (day of month)'), findsOneWidget);
      expect(find.byIcon(Icons.calendar_today_outlined), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'What are you paying for?'),
        'Phone EMI',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount (₹)'),
        '3000',
      );
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Save Loan'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save Loan'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Pending').first, 150);
      await tester.ensureVisible(find.text('Pending').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pending').first);
      await tester.pumpAndSettle();

      await tester.tap(find.descendant(of: navBar, matching: find.text('Dashboard')));
      await tester.pumpAndSettle();
      // Balance = 20000 - 350 (Lunch 250 + Metro 100) - 8000 (Gold) - 3000 (Loan EMI) = ₹8,650
      await tester.scrollUntilVisible(find.text('₹8,650'), -200);
      expect(find.text('₹8,650'), findsOneWidget);
      expect(
        find.text('Spent ₹350  •  Saved ₹8,000  •  Loans ₹3,000  •  Income ₹20,000'),
        findsOneWidget,
      );

      // Unmount ProviderScope, flush Drift's stream-close timer, and close DB before invariant check.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      await db.close();
    },
  );
}
