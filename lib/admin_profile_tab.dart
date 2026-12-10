import 'package:flutter/material.dart';
import 'package:tarcare/login.dart';
import 'package:tarcare/supabase_config.dart';

class AdminProfileTab extends StatefulWidget {
  const AdminProfileTab({super.key});

  @override
  State<AdminProfileTab> createState() => _AdminProfileTabState();
}

class _AdminProfileTabState extends State<AdminProfileTab> {
  bool notifyOnCritical = true;
  bool notifyOnStatusChange = true;
  late String email;

  @override
  void initState() {
    super.initState();
    email = supabase.auth.currentUser?.email ?? 'Facilities Admin';
  }

  Future<void> logout() async {
    await supabase.auth.signOut();
    if (!mounted) {
      return;
    }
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
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Critical report alerts'),
                  subtitle: const Text('Highlight urgent safety faults first'),
                  value: notifyOnCritical,
                  onChanged: (value) {
                    setState(() {
                      notifyOnCritical = value;
                    });
                  },
                ),
                SwitchListTile(
                  title: const Text('Student status notifications'),
                  subtitle: const Text('Notify students when status changes'),
                  value: notifyOnStatusChange,
                  onChanged: (value) {
                    setState(() {
                      notifyOnStatusChange = value;
                    });
                  },
                ),
              ],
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
