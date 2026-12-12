import 'package:flutter/material.dart';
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

  final titles = const ['Dashboard', 'Reports', 'Chats', 'Profile'];

  Widget currentTab() {
    switch (currentIndex) {
      case 0:
        return AdminDashboardTab(
          onSeeAll: () => setState(() => currentIndex = 1),
        );
      case 1:
        return const AdminReportsTab();
      case 2:
        return const AdminChatsTab();
      default:
        return const AdminProfileTab();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titles[currentIndex])),
      body: currentTab(),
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
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Chats',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}