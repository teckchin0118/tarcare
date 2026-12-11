import 'package:flutter/material.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';
import 'package:tarcare/student_report_detail.dart';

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
          .select('id, code, title, severity, status, created_at, rooms(block, level, room)')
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
      return reports.where((r) => r['status'] != 'fixed').toList();
    }
    if(filter == 'fixed') {
      return reports.where((r) => r['status'] == 'fixed').toList();
    }
    return reports;
  }
  
  int get fixedCount {
    return reports.where((r) => r['status'] == 'fixed').length;
  }
  
  Widget reportCard(Map<String,dynamic> report) {
    final room = report['room'];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: .circular(12),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => StudentReportDetailPage(reportId: report['id']))
          );
          loadReports();
        },
        child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Row(
                  children: [
                    Text(
                      report['code'],
                      style: const TextStyle(fontWeight: .bold),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      severityLabel(report['severity']),
                      style: TextStyle(
                        color: severityColor(report['severity']),
                        fontWeight: .bold
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8,vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor(report['status']).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20)
                      ),
                      child: Text(
                        statusLabel(report['status']),
                        style: TextStyle(
                          color: statusColor(report['status']),
                          fontSize: 12,
                          fontWeight: .w600
                        ),
                      ),
                    )
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  report['title'],
                  style: const TextStyle(fontSize: 16,fontWeight: .w600),
                ),
                const SizedBox(height: 2),
                Text(
                  room == null ? '' : formatLocation(room),
                  style: const TextStyle(color: Colors.grey),
                )
              ],
            ),
        ),
      ),
    );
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
                ...shownReports.map((report) => reportCard(report))
              ],
            )
        )
    );
  }
}
