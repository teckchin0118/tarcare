import 'package:flutter/material.dart';
import 'package:tarcare/student_home_tab.dart';
import 'package:tarcare/student_reports_tab.dart';
import 'package:tarcare/student_alerts_tab.dart';
import 'package:tarcare/student_profile_tab.dart';
import 'package:tarcare/student_new_report.dart';

class StudentPage extends StatefulWidget {
  const StudentPage({super.key});

  @override
  State<StudentPage> createState() => _StudentPageState();
}

class _StudentPageState extends State<StudentPage> {

  int currentIndex = 0;
  int reportsVersion = 0;
  int homeVersion = 0;

  void openNewReport() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const StudentNewReportPage())
    );
  }

  @override
  Widget build(BuildContext context) {

    final tabs = [
      StudentHomeTab(key: ValueKey('home-$homeVersion')),
      StudentReportsTab(key: ValueKey(reportsVersion)),
      const SizedBox(),
      const StudentAlertsTab(),
      const StudentProfileTab()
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
              shape: RoundedRectangleBorder(borderRadius: .circular(16)),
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
            currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home'
          ),
          NavigationDestination(
              icon: Icon(Icons.description_outlined),
              selectedIcon: Icon(Icons.description),
              label: 'Reports'
          ),
          NavigationDestination(
              icon: SizedBox(),
              label: '',
              enabled: false,
          ),
          NavigationDestination(
              icon: Icon(Icons.notifications_outlined),
              selectedIcon: Icon(Icons.notifications),
              label: 'Alerts'
          ),
          NavigationDestination(
              icon: Icon(Icons.person_outlined),
              selectedIcon: Icon(Icons.person),
              label: 'Profile'
          ),
        ],
      ),
    );
  }
}

