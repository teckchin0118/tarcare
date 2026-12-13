import 'package:flutter/material.dart';
import 'package:tarcare/student_home_tab.dart';
import 'package:tarcare/student_reports_tab.dart';
import 'package:tarcare/student_alerts_tab.dart';
import 'package:tarcare/student_profile_tab.dart';
import 'package:tarcare/student_new_report.dart';
import 'dart:async';
import 'package:tarcare/supabase_config.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:tarcare/draft_sender.dart';

class StudentPage extends StatefulWidget {
  const StudentPage({super.key});

  @override
  State<StudentPage> createState() => _StudentPageState();
}

class _StudentPageState extends State<StudentPage> {

  int currentIndex = 0;
  int reportsVersion = 0;
  int homeVersion = 0;
  int profileVersion = 0;
  int unreadCount = 0;
  StreamSubscription<List<Map<String, dynamic>>>? alertsSub;
  StreamSubscription<List<ConnectivityResult>>? networkSub;

  @override
  void initState() {
    super.initState();
    alertsSub = supabase
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', supabase.auth.currentUser!.id)
        .listen((rows) {
      if (!mounted) return;
      setState(() {
        unreadCount = rows.where((n) => n['is_read'] == false).length;
      });
    });

    sendDrafts();
    networkSub = Connectivity().onConnectivityChanged.listen((results) async {
      if (results.any((r) => r != ConnectivityResult.none)) {
        await Future.delayed(const Duration(seconds: 3));
        sendDrafts();
      }
    });
  }

  Future<void> sendDrafts() async {
    final sent = await DraftSender.sendAll();
    if (!mounted || sent == 0) return;
    setState(() {
      reportsVersion++;
      homeVersion++;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Back online: $sent draft${sent == 1 ? '' : 's'} sent')),
    );
  }

  @override
  void dispose() {
    networkSub?.cancel();
    alertsSub?.cancel();
    super.dispose();
  }

  Future<void> openNewReport() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const StudentNewReportPage())
    );
    if (!mounted) return;
    setState(() {
      homeVersion++;
      reportsVersion++;
      profileVersion++;
    });
  }

  @override
  Widget build(BuildContext context) {

    final tabs = [
      StudentHomeTab(key: ValueKey('home-$homeVersion')),
      StudentReportsTab(key: ValueKey(reportsVersion)),
      const SizedBox(),
      const StudentAlertsTab(),
      StudentProfileTab(
        key: ValueKey('profile-$profileVersion'),
        onSeeAllReports: () {
          setState(() {
            reportsVersion++;
            currentIndex = 1;
          });
        },
      )
    ];

    return Scaffold(
      body: IndexedStack(
        index: currentIndex,
        children: tabs
      ),
      floatingActionButton: Transform.translate(
        offset: const Offset(0,15),
        child: SizedBox(
          width: 75,
          height: 75,
          child: FloatingActionButton(
              onPressed: openNewReport,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: .circular(20),
              ),
              child: const Icon(Icons.add, size: 32),
          ),
        ),
      ),
      floatingActionButtonLocation: .centerDocked,
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            if (index == 0) {
              homeVersion++;
            }
            if(index == 1) {
              reportsVersion++;
            }
            if(index == 4) {
              profileVersion++;
            }
            currentIndex = index;
          });
        },
        destinations: [
          const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home'
          ),
          const NavigationDestination(
              icon: Icon(Icons.description_outlined),
              selectedIcon: Icon(Icons.description),
              label: 'Reports'
          ),
          const NavigationDestination(
              icon: SizedBox(),
              label: '',
              enabled: false,
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              child: const Icon(Icons.notifications),
            ),
            label: 'Alerts',
          ),
          const NavigationDestination(
              icon: Icon(Icons.person_outlined),
              selectedIcon: Icon(Icons.person),
              label: 'Profile'
          ),
        ],
      ),
    );
  }
}

