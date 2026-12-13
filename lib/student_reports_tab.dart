import 'package:flutter/material.dart';
import 'package:tarcare/app_ui.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/student_report_detail.dart';
import 'package:tarcare/report_card.dart';
import 'package:tarcare/report_utils.dart';
import 'package:tarcare/local_db.dart';
import 'package:tarcare/draft_sender.dart';

class StudentReportsTab extends StatefulWidget {
  const StudentReportsTab({super.key});

  @override
  State<StudentReportsTab> createState() => _StudentReportsTabState();
}

class _StudentReportsTabState extends State<StudentReportsTab> {

  List<Map<String,dynamic>> reports = [];
  List<Map<String,Object?>> drafts = [];
  bool sendingDrafts = false;
  String filter = 'all';
  bool loading = true;
  String? errorText;

  @override
  void initState() {
    super.initState();
    loadReports();
  }

  Future<void> loadReports() async {
    final myDrafts = await LocalDb.drafts(supabase.auth.currentUser!.id);

    if(mounted) {
      setState(() {
        drafts = myDrafts;
      });
    }

    try {
      final rows = await supabase
          .from('reports')
          .select('id, code, title, severity, status, created_at, rooms(block, level, room), categories(icon), ratings(stars)')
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

  Future<void> sendDrafts() async {
    setState(() {
      sendingDrafts = true;
    });
    final sent = await DraftSender.sendAll();
    if(!mounted) return;
    setState(() {
      sendingDrafts = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(sent == 0
            ? 'Could not send. Check your internet and try again.'
            : '$sent draft${sent == 1 ? '' : 's'} sent'),
      ),
    );
    loadReports();
  }

  Future<void> deleteDraft(Map<String,Object?> draft) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this draft?'),
        content: const Text('It has not been sent, so Facilities will never see it.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if(sure != true) return;
    await DraftSender.discard(draft['id'] as String);
    loadReports();
  }

  Widget draftCard(Map<String,Object?> draft) {
    final error = draft['last_error'] as String?;
    return Card(
      color: Colors.amber.shade50,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Row(
              children: [
                Icon(Icons.cloud_off, size: 20, color: Colors.amber.shade800),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Draft saved, not sent yet',
                    style: TextStyle(fontWeight: .bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              error == null
                  ? "No signal. It will send when you're back online."
                  : 'Could not send: $error',
              style: TextStyle(
                fontSize: 12,
                color: error == null ? Colors.black54 : AppColors.critical,
              ),
            ),
            const SizedBox(height: 10),
            Text(draft['title'] as String, style: const TextStyle(fontWeight: .w600)),
            Text(draft['location'] as String, style: const TextStyle(color: AppColors.muted)),
            Text(
              'Saved ${formatTime(draft['created_at'] as String)}',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            Row(
              mainAxisAlignment: .end,
              children: [
                TextButton(
                  onPressed: sendingDrafts ? null : () => deleteDraft(draft),
                  child: const Text('Delete'),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: sendingDrafts ? null : sendDrafts,
                  child: Text(sendingDrafts ? 'Sending...' : 'Send now'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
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
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 12),
                ...drafts.map(draftCard),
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
                  Text(errorText!, style: const TextStyle(color: AppColors.critical)),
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
