import 'package:flutter/material.dart';
import 'package:tarcare/login.dart';
import 'package:tarcare/supabase_config.dart';

class AdminProfileTab extends StatefulWidget {
  const AdminProfileTab({super.key});

  @override
  State<AdminProfileTab> createState() => _AdminProfileTabState();
}

class _AdminProfileTabState extends State<AdminProfileTab> {
  bool notifyOnNewActivity = true;
  bool isSendingReset = false;
  bool isLoadingStats = true;
  int pendingReviewCount = 0;
  int inProgressCount = 0;
  late String email;

  @override
  void initState() {
    super.initState();
    email = supabase.auth.currentUser?.email ?? 'Facilities Admin';
    loadWorkload();
  }

  Future<void> loadWorkload() async {
    try {
      final rows = await supabase.from('reports').select('status');
      if (!mounted) return;

      final list = List.from(rows);
      setState(() {
        pendingReviewCount = list
            .where((r) =>
        r['status'] == 'submitted' || r['status'] == 'pending_review')
            .length;
        inProgressCount = list
            .where((r) =>
        r['status'] == 'accepted' ||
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
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ListView(
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.admin_panel_settings),
              ),
              title: const Text('Department of Facilities Maintenance'),
              subtitle: Text(email),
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
            child: SwitchListTile(
              title: const Text('New report & message alerts'),
              subtitle: const Text(
                'Notify when new reports or student messages arrive',
              ),
              value: notifyOnNewActivity,
              onChanged: (value) {
                setState(() {
                  notifyOnNewActivity = value;
                });
              },
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock_reset),
              title: const Text('Reset password'),
              subtitle: const Text('Send a password reset link to your email'),
              trailing: isSendingReset
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Icon(Icons.chevron_right),
              onTap: isSendingReset ? null : resetPassword,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: logout,
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}