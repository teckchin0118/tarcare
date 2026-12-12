import 'package:flutter/material.dart';
import 'package:tarcare/admin_review_report.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';
import 'package:tarcare/local_db.dart';
import 'package:tarcare/offline_banner.dart';

class AdminReportsTab extends StatefulWidget {
  const AdminReportsTab({super.key});

  @override
  State<AdminReportsTab> createState() => _AdminReportsTabState();
}

class _AdminReportsTabState extends State<AdminReportsTab> {
  static const filters = {
    'All': '',
    'New': 'submitted',
    'Reviewed': 'reviewed',
    'Assigned': 'assigned',
    'Repairing': 'repairing',
    'Fixed': 'fixed',
    'Not accepted': 'rejected',
  };

  List<Map<String, dynamic>> reports = [];
  String filter = 'submitted';
  String query = '';
  bool loading = true;
  String? errorText;
  DateTime? offlineSince;

  @override
  void initState() {
    super.initState();
    loadReports();
  }

  Future<void> loadReports() async {
    try {
      final rows = await supabase
          .from('reports')
          .select('id, code, title, severity, status, created_at, rooms(block, level, room), profiles(full_name, student_id)')
          .order('created_at', ascending: true);

      await LocalDb.saveCache('admin_reports', rows);

      if (!mounted) return;
      setState(() {
        reports = rows;
        offlineSince = null;
        loading = false;
        errorText = null;
      });
    } catch (e) {
      final cached = await LocalDb.readCache('admin_reports');
      if (!mounted) return;
      setState(() {
        if (cached != null) {
          reports = LocalDb.asRows(cached.data);
          offlineSince = cached.savedAt;
          errorText = null;
        } else {
          errorText = 'Cannot load reports. Pull down to try again.';
        }
        loading = false;
      });
    }
  }

  int countFor(String status) {
    if (status.isEmpty) return reports.length;
    return reports.where((r) => r['status'] == status).length;
  }

  String searchText(Map<String, dynamic> r) {
    final location = r['rooms'] == null ? '' : formatLocation(r['rooms']);
    final profile = r['profiles'];
    return '${r['code']} ${r['title']} $location '
        '${profile?['full_name'] ?? ''} ${profile?['student_id'] ?? ''}'
        .toLowerCase();
  }

  List<Map<String, dynamic>> get shownReports {
    final q = query.trim().toLowerCase();
    final list = reports.where((r) {
      final statusOk = filter.isEmpty || r['status'] == filter;
      final queryOk = q.isEmpty || searchText(r).contains(q);
      return statusOk && queryOk;
    }).toList();

    list.sort((a, b) {
      final bySeverity = severityRank(a['severity']).compareTo(severityRank(b['severity']));
      if (bySeverity != 0) return bySeverity;
      return a['created_at'].compareTo(b['created_at']);
    });
    return list;
  }

  Future<void> openReport(Map<String, dynamic> report) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminReviewReportPage(reportId: report['id']),
      ),
    );
    loadReports();
  }

  Widget reportTile(Map<String, dynamic> r) {
    final color = severityColor(r['severity']);
    final location = r['rooms'] == null ? '' : formatLocation(r['rooms']);
    final student = r['profiles']?['full_name'] ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => openReport(r),
        leading: Container(width: 6, height: 48, color: color),
        title: Row(
          children: [
            Text(r['code'], style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            Text(
              timeAgo(r['created_at']),
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const Spacer(),
            Text(
              statusLabel(r['status']),
              style: TextStyle(
                fontSize: 12,
                color: statusColor(r['status']),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(r['title'], overflow: TextOverflow.ellipsis),
            Text(
              [location, student].where((s) => s.toString().isNotEmpty).join('  ·  '),
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final list = shownReports;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search ID, block or student',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
            onChanged: (value) => setState(() => query = value),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final entry in filters.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('${entry.key} ${countFor(entry.value)}'),
                    selected: filter == entry.value,
                    onSelected: (_) => setState(() => filter = entry.value),
                  ),
                ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Sorted by severity, then oldest first',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: loadReports,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              children: [
                if (offlineSince != null) OfflineBanner(savedAt: offlineSince!),
                if (errorText != null)
                  Text(errorText!, style: const TextStyle(color: Colors.red)),
                if (errorText == null && list.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: Text(
                      'No matching reports.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ...list.map(reportTile),
              ],
            ),
          ),
        ),
      ],
    );
  }
}