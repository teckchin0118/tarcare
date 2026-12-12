import 'package:flutter/material.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/student_report_detail.dart';
import 'package:tarcare/report_card.dart';
import 'package:tarcare/report_utils.dart';

class StudentReportsTab extends StatefulWidget {
  const StudentReportsTab({super.key});

  @override
  State<StudentReportsTab> createState() => _StudentReportsTabState();
}

class _StudentReportsTabState extends State<StudentReportsTab> {

  List<Map<String,dynamic>> reports = [];
  String filter = 'all';
  bool loading = true;
  String? errorText;

  @override
  void initState() {
    super.initState();
    loadReports();
  }

  Future<void> loadReports() async {
    try {
      final rows = await supabase
          .from('reports')
          .select('id, code, title, severity, status, created_at, rooms(block, level, room), ratings(stars)')
          .eq('student_id', supabase.auth.currentUser!.id)
          .order('created_at', ascending: false);

      if(!mounted) return;
      setState(() {
        reports = rows;
        loading = false;
        errorText = null;
      });
    } catch (e) {
      if(!mounted) return;
      setState(() {
        errorText = 'Cannot load your reports. Please try again.';
        loading = false;
      });
    }
  }
  
  List<Map<String,dynamic>> get shownReports {
    if(filter == 'open') {
      return reports.where((r) => isOpenStatus(r['status'])).toList();
    }
    if(filter == 'fixed') {
      return reports.where((r) => r['status'] == 'fixed').toList();
    }
    return reports;
  }
  
  int get fixedCount {
    return reports.where((r) => r['status'] == 'fixed').length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(title: const Text('My reports')),
        body: loading ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
            onRefresh: loadReports, 
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              children: [
                Text(
                  '${reports.length} reports, $fixedCount fixed',
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                        label: Text('All ${reports.length}'), 
                        selected: filter == 'all',
                        onSelected: (_) => setState(() => filter = 'all'),
                    ),
                    ChoiceChip(
                      label: const Text('Open'),
                      selected: filter == 'open',
                      onSelected: (_) => setState(() => filter = 'open'),
                    ),
                    ChoiceChip(
                      label: const Text('Fixed'),
                      selected: filter == 'fixed',
                      onSelected: (_) => setState(() => filter = 'fixed'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if(errorText != null)
                  Text(errorText!, style: const TextStyle(color: Colors.red)),
                if(errorText == null && shownReports.isEmpty)
                  const Padding(
                      padding: EdgeInsets.only(top: 40),
                      child: Text(
                        'No reports here yet. Tap + to report a problem.',
                        textAlign: .center,
                      ),
                  ),
                ...shownReports.map((report) => ReportCard(
                    report: report,
                  onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => StudentReportDetailPage(reportId: report['id']))
                      );
                      loadReports();
                  },
                ))
              ],
            )
        )
    );
  }
}
