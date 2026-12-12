import 'package:flutter/material.dart';
import 'package:tarcare/admin_dashboard_tab.dart';
import 'package:tarcare/admin_reports_tab.dart';
import 'package:tarcare/admin_chats_tab.dart';
import 'package:tarcare/admin_profile_tab.dart';
import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  int currentIndex = 0;
  int refreshVersion = 0;
  bool wasOffline = false;
  StreamSubscription<List<ConnectivityResult>>? networkSub;

  @override
  void initState() {
    super.initState();
    networkSub = Connectivity().onConnectivityChanged.listen((results) async {
      final online = results.any((r) => r != ConnectivityResult.none);
      if (!online) {
        wasOffline = true;
        return;
      }
      if (!wasOffline) return;
      wasOffline = false;
      await Future.delayed(const Duration(seconds: 3));
      if (!mounted) return;
      setState(() {
        refreshVersion++;
      });
    });
  }

  @override
  void dispose() {
    networkSub?.cancel();
    super.dispose();
  }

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
      body: KeyedSubtree(
        key: ValueKey('tab-$refreshVersion'),
        child: currentTab(),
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