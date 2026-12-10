import 'package:flutter/material.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/login.dart';
import 'package:tarcare/admin_dashboard_tab.dart';
import 'package:tarcare/admin_reports_tab.dart';
import 'package:tarcare/admin_chats_tab.dart';
import 'package:tarcare/admin_profile_tab.dart';


class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  int currentIndex = 0;

  final tabs = const [
    AdminDashboardTab(),
    AdminReportsTab(),
    AdminChatsTab(),
    AdminProfileTab()
  ];

  Future<void> logout(BuildContext context) async {
    await supabase.auth.signOut();
    if(!context.mounted) return;
    Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage())
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Home Page'),
        actions: [
          IconButton(
              onPressed: () => logout(context),
              icon: const Icon(Icons.logout)
          ),
        ],
      ),
      body: IndexedStack(
        index: currentIndex,
        children: tabs,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.description_outlined),
            selectedIcon: Icon(Icons.description),
            label: 'Reports',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outlined),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Chats',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outlined),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),

        ],
      ),
    );
  }
}
