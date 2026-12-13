import 'package:flutter/material.dart';
import 'package:tarcare/app_ui.dart';
import 'package:tarcare/report_card.dart';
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
          .select('id, code, title, severity, status, created_at, fixed_at, rooms(block, level, room), categories(icon)')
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
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: color),
            ),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          ],
        ),
      ),
    );
  }

  Widget severityBar() {
    const levels = ['critical', 'high', 'medium', 'low'];
    final total = levels.fold<int>(0, (sum, s) => sum + openCount(s));

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 12,
              child: total == 0
                  ? Container(color: AppColors.border)
                  : Row(
                      children: [
                        for (final level in levels)
                          if (openCount(level) > 0)
                            Expanded(
                              flex: openCount(level),
                              child: Container(color: severityColor(level)),
                            ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              for (final level in levels)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: severityColor(level),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${openCount(level)} ${severityLabel(level)}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget waitingTile(Map<String, dynamic> r) {
    return ReportCard(report: r, onTap: () => openReport(r));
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
            Text(errorText!, style: const TextStyle(color: AppColors.critical)),
          Row(
            children: [
              const CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.navy,
                child: Text(
                  'FM',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Facilities Maintenance',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  if (adminName.isNotEmpty)
                    Text(adminName, style: const TextStyle(color: AppColors.muted)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (critical.isNotEmpty) ...[
            Card(
              color: AppColors.critical,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
              statBox('New, not reviewed', '${waiting.length}', AppColors.text),
              const SizedBox(width: 8),
              statBox('In progress', '$inProgressCount', AppColors.primary),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              statBox('Fixed this week', '$fixedThisWeekCount', AppColors.low),
              const SizedBox(width: 8),
              statBox('Average rating', averageRating, AppColors.medium),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Open reports by severity',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          severityBar(),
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
                style: TextStyle(color: AppColors.muted),
              ),
            ),
          ...waiting.take(5).map(waitingTile),
        ],
      ),
    );
  }
}