import 'package:flutter/material.dart';
import 'package:tarcare/admin_review_report.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';
import 'package:tarcare/local_db.dart';
import 'package:tarcare/offline_banner.dart';

class AdminDashboardTab extends StatefulWidget {
  const AdminDashboardTab({super.key, this.onSeeAll});

  final VoidCallback? onSeeAll;

  @override
  State<AdminDashboardTab> createState() => _AdminDashboardTabState();
}

class _AdminDashboardTabState extends State<AdminDashboardTab> {
  List<Map<String, dynamic>> reports = [];
  List<Map<String, dynamic>> ratings = [];
  String adminName = '';
  bool loading = true;
  String? errorText;
  DateTime? offlineSince;

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    try {
      final profile = await supabase
          .from('profiles')
          .select('full_name')
          .eq('id', supabase.auth.currentUser!.id)
          .single();

      final rows = await supabase
          .from('reports')
          .select('id, code, title, severity, status, created_at, fixed_at, rooms(block, level, room)')
          .order('created_at', ascending: true);

      final stars = await supabase.from('ratings').select('stars');

      await LocalDb.saveCache('admin_dashboard', {
        'adminName': profile['full_name'] ?? '',
        'reports': rows,
        'ratings': stars,
      });

      if (!mounted) return;
      setState(() {
        adminName = profile['full_name'] ?? '';
        reports = rows;
        ratings = stars;
        offlineSince = null;
        loading = false;
        errorText = null;
      });
    } catch (e) {
      final cached = await LocalDb.readCache('admin_dashboard');
      if (!mounted) return;
      setState(() {
        if (cached != null) {
          final data = Map<String, dynamic>.from(cached.data);
          adminName = data['adminName'] ?? '';
          reports = LocalDb.asRows(data['reports']);
          ratings = LocalDb.asRows(data['ratings']);
          offlineSince = cached.savedAt;
          errorText = null;
        } else {
          errorText = 'Cannot load the dashboard. Pull down to try again.';
        }
        loading = false;
      });
    }
  }

  List<Map<String, dynamic>> get waitingForReview {
    final list = reports.where((r) => r['status'] == 'submitted').toList();
    list.sort((a, b) {
      final bySeverity = severityRank(a['severity']).compareTo(severityRank(b['severity']));
      if (bySeverity != 0) return bySeverity;
      return a['created_at'].compareTo(b['created_at']);
    });
    return list;
  }

  List<Map<String, dynamic>> get criticalWaiting {
    return waitingForReview.where((r) => r['severity'] == 'critical').toList();
  }

  int get inProgressCount {
    return reports
        .where((r) =>
    r['status'] == 'reviewed' ||
        r['status'] == 'assigned' ||
        r['status'] == 'repairing')
        .length;
  }

  int get fixedThisWeekCount {
    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    return reports.where((r) {
      if (r['status'] != 'fixed' || r['fixed_at'] == null) return false;
      return DateTime.parse(r['fixed_at']).toLocal().isAfter(weekAgo);
    }).length;
  }

  String get averageRating {
    if (ratings.isEmpty) return '-';
    final total = ratings.fold<int>(0, (sum, r) => sum + (r['stars'] as int));
    return (total / ratings.length).toStringAsFixed(1);
  }

  int openCount(String severity) {
    return reports
        .where((r) => r['severity'] == severity && isOpenStatus(r['status']))
        .length;
  }

  Future<void> openReport(Map<String, dynamic> report) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminReviewReportPage(reportId: report['id']),
      ),
    );
    loadDashboard();
  }

  Widget statBox(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color),
            ),
          ],
        ),
      ),
    );
  }

  Widget severityCount(String severity) {
    final color = severityColor(severity);
    return Chip(
      avatar: CircleAvatar(backgroundColor: color, radius: 6),
      label: Text('${openCount(severity)} ${severityLabel(severity)}'),
      backgroundColor: color.withValues(alpha: 0.08),
      side: BorderSide.none,
    );
  }

  Widget waitingTile(Map<String, dynamic> r) {
    final color = severityColor(r['severity']);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => openReport(r),
        leading: Container(width: 6, height: 40, color: color),
        title: Text(
          r['title'],
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${r['code']}  ${r['rooms'] == null ? '' : formatLocation(r['rooms'])}',
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              severityLabel(r['severity']),
              style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12),
            ),
            Text(timeAgo(r['created_at']), style: const TextStyle(fontSize: 12, color: Colors.grey)),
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

    final waiting = waitingForReview;
    final critical = criticalWaiting;

    return RefreshIndicator(
      onRefresh: loadDashboard,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (offlineSince != null) OfflineBanner(savedAt: offlineSince!),
          if (errorText != null)
            Text(errorText!, style: const TextStyle(color: Colors.red)),
          Row(
            children: [
              const CircleAvatar(child: Text('FM')),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Facilities Maintenance',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  if (adminName.isNotEmpty)
                    Text(adminName, style: const TextStyle(color: Colors.grey)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (critical.isNotEmpty) ...[
            Card(
              color: Colors.red.shade700,
              child: ListTile(
                onTap: () => openReport(critical.first),
                leading: const Icon(Icons.warning_amber_rounded, color: Colors.white),
                title: Text(
                  '${critical.length} critical report${critical.length == 1 ? '' : 's'} need review',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'Oldest waiting ${timeAgo(critical.first['created_at'])}',
                  style: const TextStyle(color: Colors.white70),
                ),
                trailing: const Icon(Icons.chevron_right, color: Colors.white),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              statBox('New, not reviewed', '${waiting.length}', Colors.blueGrey),
              const SizedBox(width: 8),
              statBox('In progress', '$inProgressCount', Colors.orange.shade800),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              statBox('Fixed this week', '$fixedThisWeekCount', Colors.green),
              const SizedBox(width: 8),
              statBox('Average rating', averageRating, Colors.amber.shade800),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Open reports by severity',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              severityCount('critical'),
              severityCount('high'),
              severityCount('medium'),
              severityCount('low'),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Text(
                'Waiting for review',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              if (widget.onSeeAll != null)
                TextButton(
                  onPressed: widget.onSeeAll,
                  child: Text('See all ${waiting.length}'),
                ),
            ],
          ),
          if (waiting.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Text(
                'Nothing waiting. All new reports have been reviewed.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ),
          ...waiting.take(5).map(waitingTile),
        ],
      ),
    );
  }
}