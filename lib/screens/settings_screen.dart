import 'package:flutter/material.dart';

import '../services/firestore_service.dart';
import '../theme_controller.dart';
import 'budget_setup_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmDeleteAll(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete all expenses?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      await FirestoreService().deleteAllExpenses();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('All expenses deleted')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ValueListenableBuilder<ThemeMode>(
            valueListenable: themeMode,
            builder: (context, mode, _) => SwitchListTile(
              secondary: const Icon(Icons.dark_mode),
              title: const Text('Dark mode'),
              value: mode == ThemeMode.dark,
              onChanged: (v) => themeMode.value = v ? ThemeMode.dark : ThemeMode.light,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.account_balance_wallet),
            title: const Text('Edit budget'),
            subtitle: const Text('Change your amount or weekly/monthly period'),
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const BudgetSetupScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.delete_sweep, color: Colors.red),
            title: const Text('Delete all expenses'),
            onTap: () => _confirmDeleteAll(context),
          ),
          const Divider(),
          const AboutListTile(
            icon: Icon(Icons.info_outline),
            applicationName: 'SpendWise',
            applicationVersion: '1.0.0',
            aboutBoxChildren: [Text('A simple budget and expense tracker.')],
          ),
        ],
      ),
    );
  }
}
