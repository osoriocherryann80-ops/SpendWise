import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/firestore_service.dart';
import 'add_expense_screen.dart';
import 'budget_setup_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';

final peso = NumberFormat.currency(symbol: '₱', decimalDigits: 2);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _service = FirestoreService();
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Budget?>(
      stream: _service.budgetStream(),
      builder: (context, budgetSnap) {
        if (budgetSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final budget = budgetSnap.data;
        if (budget == null) return const BudgetSetupScreen(); // first-time setup

        return StreamBuilder<List<Expense>>(
          stream: _service.expensesStream(),
          builder: (context, expSnap) {
            final all = expSnap.data ?? [];
            // Only count expenses inside the current budget period
            final inPeriod = all
                .where((e) => !e.date.isBefore(budget.startDate) &&
                    e.date.isBefore(budget.endDate.add(const Duration(days: 1))))
                .toList();

            final pages = [
              _DashboardTab(budget: budget, expenses: inPeriod),
              _HistoryTab(expenses: all, onDelete: _service.deleteExpense),
              _SummaryTab(expenses: inPeriod),
            ];

            return Scaffold(
              appBar: AppBar(
                title: const Text('SpendWise'),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.person),
                    tooltip: 'Profile',
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const ProfileScreen())),
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings),
                    tooltip: 'Settings',
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const SettingsScreen())),
                  ),
                ],
              ),
              body: pages[_tab],
              floatingActionButton: FloatingActionButton.extended(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const AddExpenseScreen())),
                icon: const Icon(Icons.add),
                label: const Text('Expense'),
              ),
              bottomNavigationBar: NavigationBar(
                selectedIndex: _tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
                destinations: const [
                  NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
                  NavigationDestination(icon: Icon(Icons.history), label: 'History'),
                  NavigationDestination(icon: Icon(Icons.pie_chart), label: 'Summary'),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _DashboardTab extends StatelessWidget {
  final Budget budget;
  final List<Expense> expenses;
  const _DashboardTab({required this.budget, required this.expenses});

  @override
  Widget build(BuildContext context) {
    final totalSpent = expenses.fold<double>(0, (s, e) => s + e.amount);
    final remaining = budget.amount - totalSpent; // Total Budget - Total Expenses

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final spentToday = expenses
        .where((e) => e.date.year == today.year && e.date.month == today.month && e.date.day == today.day)
        .fold<double>(0, (s, e) => s + e.amount);

    final daysLeft = (budget.endDate.difference(today).inDays + 1).clamp(1, 1000);
    // Today's allowance = (what was left this morning) / days left
    final dailyAllowance = (remaining + spentToday) / daysLeft;
    final leftToday = dailyAllowance - spentToday;

    final over = remaining < 0;
    final progress =
        budget.amount == 0 ? 0.0 : (totalSpent / budget.amount).clamp(0.0, 1.0);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Hero card: gradient + deep shadow gives a floating, 3D look
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFF6FA3), Color(0xFFC2185B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFC2185B).withValues(alpha: 0.5),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.25),
                blurRadius: 6,
                offset: const Offset(-2, -2),
              ),
            ],
          ),
          child: Column(children: [
            const Text('Remaining Budget',
                style: TextStyle(color: Colors.white70, fontSize: 15)),
            const SizedBox(height: 4),
            Text(peso.format(remaining),
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: over ? Colors.yellow.shade200 : Colors.white,
                  shadows: const [Shadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3))],
                )),
            const SizedBox(height: 6),
            Text('${peso.format(totalSpent)} spent of ${peso.format(budget.amount)} (${budget.period})',
                style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                backgroundColor: Colors.white24,
                color: Colors.white,
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(children: [
              const Text('Daily Spending Guide'),
              const SizedBox(height: 4),
              Text(peso.format(dailyAllowance < 0 ? 0 : dailyAllowance),
                  style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary)),
              Text('suggested per day for the next $daysLeft day(s)'),
              const Divider(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(leftToday >= 0 ? Icons.check_circle : Icons.warning_amber_rounded,
                      color: leftToday >= 0 ? Colors.green : Colors.red),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      leftToday >= 0
                          ? 'You can still spend ${peso.format(leftToday)} today'
                          : 'You are ${peso.format(-leftToday)} over today\'s guide',
                      style: TextStyle(color: leftToday >= 0 ? Colors.green : Colors.red),
                    ),
                  ),
                ],
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

class _HistoryTab extends StatelessWidget {
  final List<Expense> expenses;
  final Future<void> Function(String id) onDelete;
  const _HistoryTab({required this.expenses, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    if (expenses.isEmpty) return const Center(child: Text('No expenses yet'));
    return ListView.builder(
      itemCount: expenses.length,
      itemBuilder: (context, i) {
        final e = expenses[i];
        return Dismissible(
          key: ValueKey(e.id),
          background: Container(color: Colors.red),
          onDismissed: (_) => onDelete(e.id),
          child: ListTile(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => AddExpenseScreen(expense: e))),
            leading: CircleAvatar(child: Text(e.category[0])),
            title: Text(e.description.isEmpty ? e.category : e.description),
            subtitle: Text('${e.category} • ${DateFormat.yMMMd().format(e.date)}'),
            trailing: Text(peso.format(e.amount),
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        );
      },
    );
  }
}

class _SummaryTab extends StatelessWidget {
  final List<Expense> expenses;
  const _SummaryTab({required this.expenses});

  @override
  Widget build(BuildContext context) {
    final totals = <String, double>{for (final c in categories) c: 0};
    for (final e in expenses) {
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    final grand = totals.values.fold<double>(0, (a, b) => a + b);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final entry in totals.entries)
          ListTile(
            title: Text(entry.key),
            subtitle: LinearProgressIndicator(value: grand == 0 ? 0 : entry.value / grand),
            trailing: Text(peso.format(entry.value),
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        const Divider(),
        ListTile(
          title: const Text('Total'),
          trailing: Text(peso.format(grand),
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
