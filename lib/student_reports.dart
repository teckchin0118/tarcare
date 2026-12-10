import 'package:flutter/material.dart';

class StudentReportsTab extends StatelessWidget {
  const StudentReportsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(title: const Text('My reports')),
        body: const Center(child: Text('Reports tab'))
    );
  }
}
