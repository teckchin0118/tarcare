import 'package:flutter/material.dart';
import 'package:tarcare/admin_review_report.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';

class AdminDashboardTab extends StatefulWidget {
  const AdminDashboardTab({super.key});

  @override
  State<AdminDashboardTab> createState() => _AdminDashboardTabState();
}

class _AdminDashboardTabState extends State<AdminDashboardTab> {
  var reports = [];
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
          .select(
        'id, code, title, severity, status, created_at, updated_at, rooms(block, level, room)',
      )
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

  int get pendingReviewCount => waitingForReviewReports.length;

  int get inProgressCount => reports
      .where((item) =>
  item['status'] == 'accepted' ||
      item['status'] == 'assigned' ||
      item['status'] == 'repairing')
      .length;

  int get fixedThisWeekCount {
    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
    return reports.where((item) {
      if (item['status'] != 'fixed') return false;
      final dateStr = (item['updated_at'] ?? item['created_at'])?.toString();
      if (dateStr == null) return false;
      final dt = DateTime.tryParse(dateStr);
      return dt != null && dt.isAfter(sevenDaysAgo);
    }).length;
  }

  String get averageRatingText => '-';

  List get sortedReports {
    final list = List.from(reports);
    list.sort(
          (a, b) => getSeverityOrder((a['severity'] ?? '').toString())
          .compareTo(getSeverityOrder((b['severity'] ?? '').toString())),
    );
    return list;
  }

  bool isWaitingForReview(dynamic item) {
    final status = (item['status'] ?? '').toString();
    return status != 'accepted' &&
        status != 'rejected' &&
        status != 'assigned' &&
        status != 'repairing' &&
        status != 'fixed';
  }

  List get waitingForReviewReports {
    return sortedReports.where((item) => isWaitingForReview(item)).toList();
  }

  List get unreviewedCriticalReports {
    return waitingForReviewReports
        .where((item) => item['severity'] == 'critical')
        .toList();
  }

  int get criticalCount => unreviewedCriticalReports.length;

  int getSeverityOrder(String severity) {
    switch (severity) {
      case 'critical':
        return 1;
      case 'high':
        return 2;
      case 'medium':
        return 3;
      case 'low':
        return 4;
      default:
        return 5;
    }
  }

  Color getSeverityColor(String severity) {
    switch (severity) {
      case 'critical':
        return Colors.red;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.amber;
      default:
        return Colors.green;
    }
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

  String reportLocationText(Map item) {
    if (item['rooms'] == null) return '';
    return formatLocation(item['rooms']);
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
            if (criticalCount > 0) ...[
              Card(
                color: Colors.red.shade700,
                child: ListTile(
                  leading: const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.white,
                  ),
                  title: Text(
                    '$criticalCount critical report(s) need review',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: const Text(
                    'Urgent reports float to the top',
                    style: TextStyle(color: Colors.white70),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: Colors.white),
                  onTap: () {
                    if (unreviewedCriticalReports.isNotEmpty) {
                      openReport(unreviewedCriticalReports.first);
                    }
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('New, not reviewed'),
                          const SizedBox(height: 6),
                          Text(
                            '$pendingReviewCount',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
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
                        children: [
                          Text('In progress'),
                          SizedBox(height: 5),
                          Text(
                            '$inProgressCount',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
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
                        children: [
                          Text('Fixed this week'),
                          SizedBox(height: 6),
                          Text(
                            '$fixedThisWeekCount',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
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
                        children: [
                          Text('Average rating'),
                          SizedBox(height: 6),
                          Text(
                            averageRatingText,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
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
              child: waitingForReviewReports.isEmpty
                  ? const Center(child: Text('No reports waiting for review.'))
                  : ListView.builder(
                itemCount: waitingForReviewReports.length,
                itemBuilder: (context, index) {
                  final item = waitingForReviewReports[index];
                  final sev = (item['severity'] ?? 'low').toString();
                  final sevColor = getSeverityColor(sev);
                  final loc = reportLocationText(item);
                  final waited = timeAgo(item['created_at']);
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: sevColor.withValues(alpha: 0.15),
                        child: Icon(Icons.report_problem, color: sevColor),
                      ),
                      title: Text('${item['code'] ?? ''} - ${item['title'] ?? ''}'),
                      subtitle: Text(
                        '$sev | $loc | $waited',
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