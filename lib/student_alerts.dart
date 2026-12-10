import 'package:flutter/material.dart';

class StudentAlertsTab extends StatelessWidget {
  const StudentAlertsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(title: const Text('Alerts')),
        body: const Center(child: Text('Alerts tab'))
    );
  }
}
