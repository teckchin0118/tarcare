import 'package:flutter/material.dart';
import 'package:tarcare/admin_review_report.dart';

class AdminDashboardTab extends StatefulWidget {
  const AdminDashboardTab({super.key});

  @override
  State<AdminDashboardTab> createState() => _AdminDashboardTabState();
}

class _AdminDashboardTabState extends State<AdminDashboardTab> {
  final reports = [
  {
  'id': 'TC-1047',
  'title': 'Exposed wiring at staircase',
  'location': 'Block K, Level 2 stairs',
  'severity': 'Critical',
  'status': 'Pending Review',
  'student': 'Ang Teck Chin',
  'waited': '18 min',
  },
  {
  'id': 'TC-1048',
  'title': 'Aircon dripping onto desks',
  'location': 'Block D, Level 2, D204',
  'severity': 'High',
  'status': 'Pending Review',
  'student': 'Ang Teck Chin',
  'waited': '4 min',
  },
  {
  'id': 'TC-1031',
  'title': 'Broken chair, row 5',
  'location': 'Block B, B105',
  'severity': 'Low',
  'status': 'Repairing',
  'student': 'Lee Yan Zhe',
  'waited': '32 min',
  },
  ];

  int getSeverityOrder(String severity) {
    switch (severity) {
      case 'Critical':
        return 1;
      case 'High':
        return 2;
      case 'Medium':
        return 3;
      default:
        return 4;
    }
  }

  Color getSeverityColor(String severity) {
    switch (severity) {
      case 'Critical':
        return Colors.red;
      case 'High':
        return Colors.orange;
      case 'Medium':
        return Colors.amber;
      default:
        return Colors.green;
    }
  }


  @override
  Widget build(BuildContext context) {
    final sortedReports = List.from(reports)
      ..sort(
            (a, b) => getSeverityOrder(a['severity']!)
            .compareTo(getSeverityOrder(b['severity']!)),
      );

    final criticalCount =
        reports.where((item) => item['severity'] == 'Critical').length;

    return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
        Card(
        color: Colors.red.shade700,
            child: ListTile(
                leading: const Icon(Icons.warning_amber_rounded, color: Colors.white),
                title: Text(
                  '$criticalCount critical report(s) need review',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  'Urgent reports float to the top',
                  style: TextStyle(color: Colors.white70),
                ),
              trailing: const Icon(Icons.chevron_right, color: Colors.white),
              onTap: () {
                if (sortedReports.isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          AdminReviewReportPage(report: sortedReports.first),
                    ),
                  );
                }
              },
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
                      children: const [
                        Text('New, not reviewed'),
                        SizedBox(height: 6),
                        Text('7', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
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
                      children: const [
                        Text('In progress'),
                        SizedBox(height: 5),
                        Text('18', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))
                      ],
                    ),
                  ),
                ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text('Fixed this week'),
                      SizedBox(height: 6),
                      Text('64', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))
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
                    children: const [
                      Text('Average rating'),
                      SizedBox(height: 6),
                      Text('4.6', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Waiting for review',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Expanded(
            child: ListView.builder(
                itemCount: sortedReports.length,
                itemBuilder: (context, index) {
                  final item = sortedReports[index];
                  final sevColor = getSeverityColor(item['severity']!);
                  return Card(
                    child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: sevColor.withValues(alpha: 0.15),
                          child: Icon(Icons.report_problem, color: sevColor),
                        ),
                      title: Text('${item['id']} - ${item['title']}'),
                      subtitle: Text(
                        '${item['severity']} | ${item['location']} | ${item['waited']}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AdminReviewReportPage(report: item),
                          ),
                        );
                      },
                    ),
                  );
                },
            ),
          ),
        ],
      ),
    );
  }
}
