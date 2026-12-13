import 'package:flutter/material.dart';
import 'package:tarcare/app_ui.dart';
import 'package:tarcare/supabase_config.dart';

class StudentNotificationSettingsPage extends StatefulWidget {
  const StudentNotificationSettingsPage({super.key});

  @override
  State<StudentNotificationSettingsPage> createState() => _StudentNotificationSettingsPageState();
}

class _StudentNotificationSettingsPageState extends State<StudentNotificationSettingsPage> {

  bool notifyCampus = true;
  bool notifyRewards = true;
  bool loading = true;
  String? errorText;
  String get myId => supabase.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  Future<void> loadSettings() async {
    try {
      final row = await supabase
          .from('profiles')
          .select('notify_campus, notify_rewards')
          .eq('id', myId)
          .single();
      if (!mounted) return;
      setState(() {
        notifyCampus = row['notify_campus'] ?? true;
        notifyRewards = row['notify_rewards'] ?? true;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorText = 'Cannot load your settings. Check your internet.';
        loading = false;
      });
    }
  }

  Future<void> save(String column, bool value) async {
    final oldCampus = notifyCampus;
    final oldRewards = notifyRewards;
    setState(() {
      if (column == 'notify_campus') notifyCampus = value;
      if (column == 'notify_rewards') notifyRewards = value;
    });
    try {
      await supabase.from('profiles').update({column: value}).eq('id', myId);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        notifyCampus = oldCampus;
        notifyRewards = oldRewards;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot save. Check your internet.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notification settings')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        children: [
          if (errorText != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(errorText!, style: const TextStyle(color: AppColors.critical)),
            ),
          const SwitchListTile(
            value: true,
            onChanged: null,
            title: Text('My reports'),
            subtitle: Text('Status changes and messages from Facilities. Always on.'),
          ),
          SwitchListTile(
            value: notifyCampus,
            onChanged: (value) => save('notify_campus', value),
            title: const Text('Campus'),
            subtitle: const Text('Urgent issues reported by other students'),
          ),
          SwitchListTile(
            value: notifyRewards,
            onChanged: (value) => save('notify_rewards', value),
            title: const Text('Rewards'),
            subtitle: const Text('Points earned and used'),
          ),
        ],
      ),
    );
  }
}
