import 'package:flutter/material.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';
import 'package:tarcare/report_card.dart';
import 'package:tarcare/student_report_detail.dart';
import 'package:tarcare/student_rewards.dart';

class StudentHomeTab extends StatefulWidget {
  const StudentHomeTab({super.key});

  @override
  State<StudentHomeTab> createState() => _StudentHomeTabState();
}

class _StudentHomeTabState extends State<StudentHomeTab> {

  String name = '';
  int points = 0;
  List<Map<String, dynamic>> reports = [];
  String query = '';
  bool loading = true;
  String? errorText;

  @override
  void initState() {
    super.initState();
    loadHome();
  }

  Future<void> loadHome() async {
    try {
      final profile = await supabase
          .from('profiles')
          .select('full_name, points')
          .eq('id', supabase.auth.currentUser!.id)
          .single();

      final weekAgo = DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 7))
          .toIso8601String();

      final rows = await supabase
          .from('reports')
          .select('id, code, title, severity, status, created_at, rooms(block, level, room)')
          .neq('status', 'rejected')
          .or('status.neq.fixed,fixed_at.gte.$weekAgo')
          .order('created_at', ascending: false)
          .limit(100);

      if (!mounted) return;
      setState(() {
        name = profile['full_name'] ?? '';
        points = profile['points'] ?? 0;
        reports = rows;
        loading = false;
        errorText = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorText = 'Cannot load campus reports. Please try again.';
        loading = false;
      });
    }
  }

  Future<void> openRewards() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const StudentRewardsPage()),
    );
    loadHome();
  }

  String get greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  int get criticalOpen {
    return reports
        .where((r) => r['severity'] == 'critical' && isOpenStatus(r['status']))
        .length;
  }

  int get beingFixed {
    return reports
        .where((r) => r['status'] == 'assigned' || r['status'] == 'repairing')
        .length;
  }

  int get fixedThisWeek {
    return reports.where((r) => r['status'] == 'fixed').length;
  }

  List<Map<String, dynamic>> get shownReports {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return reports;
    return reports.where((r) {
      final location = r['rooms'] == null ? '' : formatLocation(r['rooms']);
      final text = '${r['code']} ${r['title']} $location'.toLowerCase();
      return text.contains(q);
    }).toList();
  }

  Future<void> openReport(Map<String, dynamic> r) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentReportDetailPage(reportId: r['id']),
      ),
    );
    loadHome();
  }

  Widget statBox(String number, String label, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: .circular(12),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            number,
            style: TextStyle(fontSize: 22, fontWeight: .bold, color: color),
          ),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: loading ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: loadHome,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  children: [
                    Row(
                      children: [
                        CircleAvatar(radius: 22, child: Text(initials(name))),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: .start,
                            children: [
                              Text(greeting, style: const TextStyle(color: Colors.grey)),
                              Text(
                                shortName(name),
                                style: const TextStyle(fontSize: 18, fontWeight: .bold),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          borderRadius: .circular(20),
                          onTap: openRewards,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade100,
                              borderRadius: .circular(20),
                            ),
                            child: Row(
                              mainAxisSize: .min,
                              children: [
                                Icon(Icons.stars, size: 18, color: Colors.amber.shade800),
                                const SizedBox(width: 4),
                                Text(formatPoints(points), style: const TextStyle(fontWeight: .bold)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Search block, room or issue',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: .circular(12),
                        ),
                      ),
                      onChanged: (value) => setState(() => query = value),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Campus right now',
                      style: TextStyle(fontSize: 16, fontWeight: .bold),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: statBox('$criticalOpen', 'Critical open', Colors.red)),
                        const SizedBox(width: 8),
                        Expanded(child: statBox('$beingFixed', 'Being fixed', Colors.orange.shade800)),
                        const SizedBox(width: 8),
                        Expanded(child: statBox('$fixedThisWeek', 'Fixed this week', Colors.green)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Reports on campus',
                      style: TextStyle(fontSize: 16, fontWeight: .bold),
                    ),
                    const SizedBox(height: 8),
                    if (errorText != null)
                      Text(errorText!, style: const TextStyle(color: Colors.red)),
                    if (errorText == null && shownReports.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 24),
                        child: Text('No reports found.', textAlign: .center),
                      ),
                    ...shownReports.map(
                          (r) => ReportCard(report: r, onTap: () => openReport(r)),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
