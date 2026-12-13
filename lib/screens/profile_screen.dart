import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final User _user = FirebaseAuth.instance.currentUser!;
  late final TextEditingController _name =
      TextEditingController(text: _user.displayName ?? '');

  void _msg(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _saveName() async {
    await _user.updateDisplayName(_name.text.trim());
    await _user.reload();
    if (mounted) {
      setState(() {});
      _msg('Name updated');
    }
  }

  Future<void> _resetPassword() async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: _user.email!);
      _msg('Password reset email sent to ${_user.email}');
    } on FirebaseAuthException catch (e) {
      _msg(e.message ?? 'Could not send email');
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    // Close this screen so the login screen shows
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final created = _user.metadata.creationTime;
    final shown = (_user.displayName?.isNotEmpty ?? false)
        ? _user.displayName!
        : (_user.email ?? 'User');

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: CircleAvatar(
              radius: 44,
              child: Text(shown[0].toUpperCase(), style: const TextStyle(fontSize: 36)),
            ),
          ),
          const SizedBox(height: 12),
          Center(child: Text(shown, style: Theme.of(context).textTheme.titleLarge)),
          Center(child: Text(_user.email ?? '')),
          if (created != null)
            Center(child: Text('Member since ${DateFormat.yMMMd().format(created)}')),
          const SizedBox(height: 24),
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Display name', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _saveName, child: const Text('Save name')),
          const Divider(height: 40),
          OutlinedButton.icon(
            onPressed: _resetPassword,
            icon: const Icon(Icons.lock_reset),
            label: const Text('Send password reset email'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}
