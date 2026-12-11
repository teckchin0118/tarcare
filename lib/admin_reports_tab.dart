import 'package:flutter/material.dart';
import 'package:tarcare/admin_review_report.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';

class AdminReportsTab extends StatefulWidget {
  const AdminReportsTab({super.key});

  @override
  State<AdminReportsTab> createState() => _AdminReportsTabState();
}

class _AdminReportsTabState extends State<AdminReportsTab> {
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';
  String selectedSeverity = 'All';

  var reports = [];
  bool loading = true;
  String? errorText;

  final List<String> severities = const [
    'All',
    'critical',
    'high',
    'medium',
    'low',
  ];

  List get filteredReports {
    return reports.where((item) {
      final matchesSeverity =
          selectedSeverity == 'All' || item['severity'] == selectedSeverity;
      final q = searchQuery.trim().toLowerCase();
      final loc = reportLocationText(item).toLowerCase();
      final code = (item['code'] ?? '').toString().toLowerCase();
      final student = (item['student_id'] ?? '').toString().toLowerCase();
      final title = (item['title'] ?? '').toString().toLowerCase();
      final matchesQuery = q.isEmpty ||
          code.contains(q) ||
          loc.contains(q) ||
          student.contains(q) ||
          title.contains(q);
      return matchesSeverity && matchesQuery;
    }).toList()
      ..sort(
            (a, b) => getSeverityOrder((a['severity'] ?? 'low').toString())
            .compareTo(getSeverityOrder((b['severity'] ?? 'low').toString())),
      );
  }

  @override
  void initState() {
    super.initState();
    loadReports();
  }

  Future<void> loadReports() async {
    try {
      final rows = await supabase
          .from('reports')
          .select('id, code, title, severity, status, student_id, rooms(block, level, room)')
          .order('created_at', ascending: false);

      if (!mounted) return;
      setState(() {
        reports = List.from(rows);
        loading = false;
        errorText = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorText = 'Cannot load reports. Please try again.';
        loading = false;
      });
    }
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  int getSeverityOrder(String severity) {
    switch (severity) {
      case 'critical':
        return 1;
      case 'high':
        return 2;
      case 'medium':
        return 3;
      default:
        return 4;
    }
  }

  String reportLocationText(Map item) {
    if (item['rooms'] == null) return '';
    return formatLocation(item['rooms']);
  }

  Future<void> openReport(Map item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminReviewReportPage(
          reportId: item['id'].toString(),
        ),
      ),
    );
    await loadReports();
  }


  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (errorText != null) {
      return Center(child: Text(errorText!));
    }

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
                    final loc = reportLocationText(item);
                    return Card(
                      child: ListTile(
                        title: Text(
                          '${item['code'] ?? ''} - ${item['title'] ?? ''}',
                        ),
                        subtitle: Text(
                          '${item['severity'] ?? ''} | ${item['status'] ?? ''} | $loc (${item['student_id'] ?? ''})',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => openReport(item),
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
