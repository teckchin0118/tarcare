import 'package:flutter/material.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';
import 'package:tarcare/login.dart';
import 'package:tarcare/student_report_detail.dart';
import 'package:tarcare/student_rewards.dart';
import 'package:tarcare/student_notification_settings.dart';

class StudentProfileTab extends StatefulWidget {
  const StudentProfileTab({super.key, this.onSeeAllReports});

  final VoidCallback? onSeeAllReports;

  @override
  State<StudentProfileTab> createState() => _StudentProfileTabState();
}

class _StudentProfileTabState extends State<StudentProfileTab> {

  Map<String, dynamic>? profile;
  List<Map<String, dynamic>> reports = [];
  bool loading = true;
  String? errorText;
  String get myId => supabase.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    try {
      final row = await supabase
          .from('profiles')
          .select('full_name, student_id, faculty, points')
          .eq('id', myId)
          .single();

      final rows = await supabase
          .from('reports')
          .select('id, title, status, created_at, ratings(stars)')
          .eq('student_id', myId)
          .order('created_at', ascending: false);

      if (!mounted) return;
      setState(() {
        profile = row;
        reports = rows;
        loading = false;
        errorText = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorText = 'Cannot load your profile. Pull down to try again.';
        loading = false;
      });
    }
  }

  String? get yearText {
    final String id = (profile?['student_id'] ?? '').toString();
    if (id.length < 2) return null;
    final joined = int.tryParse(id.substring(0, 2));
    if (joined == null) return null;
    final year = DateTime.now().year - (2000 + joined) + 1;
    if (year < 1 || year > 6) return null;
    return 'Year $year';
  }

  int get fixedCount => reports.where((r) => r['status'] == 'fixed').length;

  String reportStatus(Map<String, dynamic> r) {
    if (r['status'] == 'fixed' && r['ratings'] == null) return 'Fixed, waiting for you';
    return statusLabel(r['status']);
  }

  Future<void> openPage(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => page));
    loadProfile();
  }

  Future<void> logout() async {
    await supabase.auth.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
          (route) => false,
    );
  }

  Widget statBox(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: .bold)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget header() {
    final String name = profile?['full_name'] ?? '';
    final details = [
      (profile?['faculty'] ?? '').toString(),
      if (yearText != null) yearText!,
    ].where((s) => s.isNotEmpty).join(', ');

    return Column(
      children: [
        CircleAvatar(
          radius: 40,
          child: Text(
            name.isEmpty ? '?' : initials(name),
            style: const TextStyle(fontSize: 26),
          ),
        ),
        const SizedBox(height: 12),
        Text(name, style: const TextStyle(fontSize: 20, fontWeight: .bold)),
        Text(profile?['student_id'] ?? '', style: const TextStyle(color: Colors.grey)),
        if (details.isNotEmpty) Text(details, style: const TextStyle(color: Colors.grey)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final int points = profile?['points'] ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: loadProfile,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          children: [
            if (errorText != null)
              Text(errorText!, style: const TextStyle(color: Colors.red)),
            header(),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Row(
                  children: [
                    statBox('${reports.length}', 'Reports made'),
                    statBox('$fixedCount', 'Fixed'),
                    statBox(shortPoints(points), 'Points'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text(
                  'My reports',
                  style: TextStyle(fontSize: 16, fontWeight: .bold),
                ),
                const Spacer(),
                if (widget.onSeeAllReports != null && reports.isNotEmpty)
                  TextButton(
                    onPressed: widget.onSeeAllReports,
                    child: Text('See all ${reports.length}'),
                  ),
              ],
            ),
            if (reports.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('No reports yet.', style: TextStyle(color: Colors.grey)),
              ),
            for (final r in reports.take(2))
              Card(
                child: ListTile(
                  onTap: () => openPage(StudentReportDetailPage(reportId: r['id'])),
                  title: Text(r['title'], overflow: TextOverflow.ellipsis),
                  trailing: Text(
                    reportStatus(r),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: .w600,
                      color: statusColor(r['status']),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.stars_outlined),
                    title: const Text('Rewards'),
                    trailing: Text('${formatPoints(points)} P'),
                    onTap: () => openPage(const StudentRewardsPage()),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.notifications_outlined),
                    title: const Text('Notification settings'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openPage(const StudentNotificationSettingsPage()),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.logout, color: Colors.red.shade700),
                    title: Text('Log out', style: TextStyle(color: Colors.red.shade700)),
                    onTap: logout,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}