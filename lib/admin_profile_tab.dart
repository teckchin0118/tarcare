import 'package:flutter/material.dart';
import 'package:tarcare/login.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/app_settings.dart';
import 'package:tarcare/app_ui.dart';

class AdminProfileTab extends StatefulWidget {
  const AdminProfileTab({super.key});

  @override
  State<AdminProfileTab> createState() => _AdminProfileTabState();
}

class _AdminProfileTabState extends State<AdminProfileTab> {
  bool isSendingReset = false;
  bool isLoadingStats = true;
  int pendingReviewCount = 0;
  int inProgressCount = 0;
  late String email;
  String fullName = '';
  String staffId = '';

  @override
  void initState() {
    super.initState();
    email = supabase.auth.currentUser?.email ?? 'Facilities Admin';
    loadWorkload();
  }

  Future<void> loadWorkload() async {
    try {
      final profile = await supabase
          .from('profiles')
          .select('full_name, staff_id')
          .eq('id', supabase.auth.currentUser!.id)
          .single();
      final rows = await supabase.from('reports').select('status');
      if (!mounted) return;

      setState(() {
        fullName = profile['full_name'] ?? '';
        staffId = profile['staff_id'] ?? '';
        pendingReviewCount = rows.where((r) => r['status'] == 'submitted').length;
        inProgressCount = rows
            .where((r) =>
        r['status'] == 'reviewed' ||
            r['status'] == 'assigned' ||
            r['status'] == 'repairing')
            .length;
        isLoadingStats = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoadingStats = false;
      });
    }
  }

  Future<void> resetPassword() async {
    final userEmail = supabase.auth.currentUser?.email;
    if (userEmail == null || userEmail.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No email found for this account.')),
      );
      return;
    }

    setState(() {
      isSendingReset = true;
    });

    try {
      await supabase.auth.resetPasswordForEmail(userEmail);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password reset link sent to $userEmail')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send reset link: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSendingReset = false;
        });
      }
    }
  }

  Future<void> logout() async {
    await supabase.auth.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
          (route) => false,
    );
  }


  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: loadWorkload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        children: [
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(5),
              leading: const CircleAvatar(
                child: Icon(Icons.admin_panel_settings),
              ),
              title: Text(fullName.isEmpty ? 'Facilities Maintenance' : fullName),
              subtitle: Text(
                [
                  'Department of Facilities Maintenance',
                  if (staffId.isNotEmpty) 'Staff ID: $staffId',
                  email,
                ].join('\n'),
              ),
              isThreeLine: true,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Pending review'),
                        const SizedBox(height: 6),
                        Text(
                          isLoadingStats ? '...' : '$pendingReviewCount',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('In progress'),
                        const SizedBox(height: 6),
                        Text(
                          isLoadingStats ? '...' : '$inProgressCount',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Settings'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SettingsPage()),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: logout,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.critical,
              side: const BorderSide(color: AppColors.critical),
            ),
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}