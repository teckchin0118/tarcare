import 'package:flutter/material.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';
import 'package:tarcare/report_card.dart';
import 'package:tarcare/student_report_detail.dart';
import 'package:tarcare/student_rewards.dart';
import 'package:tarcare/app_ui.dart';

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
  String filter = 'all';
  DateTime? loadedAt;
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
          .select('id, code, title, severity, status, created_at, student_id, rooms(block, level, room), categories(icon)')
          .neq('status', 'rejected')
          .or('status.neq.fixed,fixed_at.gte.$weekAgo')
          .order('created_at', ascending: false)
          .limit(100);

      if (!mounted) return;
      setState(() {
        name = profile['full_name'] ?? '';
        points = profile['points'] ?? 0;
        reports = rows;
        loadedAt = DateTime.now();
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

  String get myId => supabase.auth.currentUser!.id;

  bool passesFilter(Map<String, dynamic> r) {
    switch (filter) {
      case 'mine':
        return r['student_id'] == myId;
      case 'critical':
        return r['severity'] == 'critical' && isOpenStatus(r['status']);
      case 'progress':
        return r['status'] == 'reviewed' || r['status'] == 'assigned' || r['status'] == 'repairing';
      default:
        return true;
    }
  }

  List<Map<String, dynamic>> get shownReports {
    final q = query.trim().toLowerCase();
    return reports.where((r) {
      if (!passesFilter(r)) return false;
      if (q.isEmpty) return true;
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

  Widget campusStat(String number, String label, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            number,
            style: const TextStyle(fontSize: 26, fontWeight: .bold, color: Colors.white),
          ),
          Text(label, style: TextStyle(fontSize: 12, color: color)),
        ],
      ),
    );
  }

  Widget campusCard() {
    final updated = loadedAt == null ? '' : 'updated ${formatClock(loadedAt!.toIso8601String())}';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: .circular(20),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              const Text(
                'Campus right now',
                style: TextStyle(color: Colors.white70, fontWeight: .w600),
              ),
              const Spacer(),
              Text(updated, style: const TextStyle(color: Colors.white54, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              campusStat('$criticalOpen', 'Critical open', const Color(0xFFFF9C9C)),
              campusStat('$beingFixed', 'Being fixed', const Color(0xFFFFC98A)),
              campusStat('$fixedThisWeek', 'Fixed this week', const Color(0xFF8EDCB0)),
            ],
          ),
        ],
      ),
    );
  }

  Widget filterChip(String value, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: filter == value,
        onSelected: (_) => setState(() => filter = value),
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
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: AppColors.primarySoft,
                          child: Text(
                            initials(name),
                            style: const TextStyle(color: AppColors.primary, fontWeight: .bold),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: .start,
                            children: [
                              Text(greeting, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                              Text(
                                shortName(name),
                                style: const TextStyle(fontSize: 18, fontWeight: .bold),
                              ),
                            ],
                          ),
                        ),
                        Material(
                          color: Colors.white,
                          shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
                          child: InkWell(
                            customBorder: const StadiumBorder(),
                            onTap: openRewards,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              child: Row(
                                mainAxisSize: .min,
                                children: [
                                  const PointsBadge(),
                                  const SizedBox(width: 6),
                                  Text(formatPoints(points), style: const TextStyle(fontWeight: .bold)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      decoration: const InputDecoration(
                        hintText: 'Search block, room or issue',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (value) => setState(() => query = value),
                    ),
                    const SizedBox(height: 16),
                    campusCard(),
                    const SizedBox(height: 16),
                    SingleChildScrollView(
                      scrollDirection: .horizontal,
                      child: Row(
                        children: [
                          filterChip('all', 'All ${reports.length}'),
                          filterChip('mine', 'My reports'),
                          filterChip('critical', 'Critical'),
                          filterChip('progress', 'In progress'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (errorText != null)
                      Text(errorText!, style: const TextStyle(color: AppColors.critical)),
                    if (errorText == null && shownReports.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 24),
                        child: Text(
                          'No reports found.',
                          textAlign: .center,
                          style: TextStyle(color: AppColors.muted),
                        ),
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
