import 'package:flutter/material.dart';
import 'package:tarcare/admin_review_report.dart';

class AdminReportsTab extends StatefulWidget {
  const AdminReportsTab({super.key});

  @override
  State<AdminReportsTab> createState() => _AdminReportsTabState();
}

class _AdminReportsTabState extends State<AdminReportsTab> {
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';
  String selectedSeverity = 'All';

  final List<String> severities = const [
    'All',
    'Critical',
    'High',
    'Medium',
    'Low',
  ];

  final reports = [
    {
      'id': 'TC-1047',
      'title': 'Exposed wiring at staircase',
      'location': 'Block K, L2 stairs',
      'severity': 'Critical',
      'status': 'Pending Review',
      'student': 'Ang Teck Chin',
    },
    {
      'id': 'TC-1048',
      'title': 'Aircon dripping onto desks',
      'location': 'Block D, D204',
      'severity': 'High',
      'status': 'Assigned',
      'student': 'Ang Teck Chin',
    },
    {
      'id': 'TC-1045',
      'title': 'Flooding in ground floor toilet',
      'location': 'Block A, ground floor',
      'severity': 'Critical',
      'status': 'Repairing',
      'student': 'Tan Yi Thim',
    },
    {
      'id': 'TC-1031',
      'title': 'Broken chair, row 5',
      'location': 'Block B, B105',
      'severity': 'Low',
      'status': 'Fixed',
      'student': 'Lee Yan Zhe',
    },
  ];

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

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


  @override
  Widget build(BuildContext context) {
    final filteredReports = reports.where((item) {
      final matchesSeverity =
          selectedSeverity == 'All' || item['severity'] == selectedSeverity;
      final q = searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          (item['id'] ?? '').toLowerCase().contains(q) ||
          (item['location'] ?? '').toLowerCase().contains(q) ||
          (item['student'] ?? '').toLowerCase().contains(q) ||
          (item['title'] ?? '').toLowerCase().contains(q);
      return matchesSeverity && matchesQuery;
    }).toList()
      ..sort(
            (a, b) => getSeverityOrder(a['severity'] ?? 'Low')
            .compareTo(getSeverityOrder(b['severity'] ?? 'Low')),
      );

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: searchController,
            decoration: const InputDecoration(
              hintText: 'Search ID, block, or student',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (value) {
              setState(() {
                searchQuery = value;
              });
            },
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: severities.length,
              itemBuilder: (context, index) {
                final sev = severities[index];
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(sev),
                    selected: selectedSeverity == sev,
                    onSelected: (selected) {
                      setState(() {
                        selectedSeverity = sev;
                      });
                    },
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: filteredReports.isEmpty
                ? const Center(child: Text('No matching reports found'))
                : ListView.builder(
              itemCount: filteredReports.length,
              itemBuilder: (context, index) {
                final item = filteredReports[index];
                return Card(
                  child: ListTile(
                    title: Text('${item['id']} - ${item['title']}'),
                    subtitle: Text(
                      '${item['severity']} | ${item['status']} | ${item['location']} (${item['student']})',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              AdminReviewReportPage(report: item),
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
