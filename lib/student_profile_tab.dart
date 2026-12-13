import 'package:flutter/material.dart';
import 'package:tarcare/app_ui.dart';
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

  Widget statBox(String value, String label, {bool showPoints = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: .circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Row(
              children: [
                if (showPoints) ...[
                  const PointsBadge(),
                  const SizedBox(width: 6),
                ],
                Text(value, style: const TextStyle(fontSize: 22, fontWeight: .bold)),
              ],
            ),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          ],
        ),
      ),
    );
  }

  Widget header() {
    final String name = profile?['full_name'] ?? '';
    final details = [
      (profile?['faculty'] ?? '').toString(),
      if (yearText != null) yearText!,
    ].where((s) => s.isNotEmpty).join(', ');

    return Row(
      children: [
        CircleAvatar(
          radius: 34,
          backgroundColor: AppColors.primarySoft,
          child: Text(
            name.isEmpty ? '?' : initials(name),
            style: const TextStyle(fontSize: 22, color: AppColors.primary, fontWeight: .bold),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Text(name, style: const TextStyle(fontSize: 20, fontWeight: .bold)),
              Text(profile?['student_id'] ?? '', style: const TextStyle(color: AppColors.muted)),
              if (details.isNotEmpty) Text(details, style: const TextStyle(color: AppColors.muted)),
            ],
          ),
        ),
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
              Text(errorText!, style: const TextStyle(color: AppColors.critical)),
            header(),
            const SizedBox(height: 20),
            Row(
              children: [
                statBox('${reports.length}', 'Reports made'),
                const SizedBox(width: 8),
                statBox('$fixedCount', 'Fixed'),
                const SizedBox(width: 8),
                statBox(shortPoints(points), 'Points', showPoints: true),
              ],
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
                child: Text('No reports yet.', style: TextStyle(color: AppColors.muted)),
              ),
            for (final r in reports.take(2))
              Card(
                child: ListTile(
                  onTap: () => openPage(StudentReportDetailPage(reportId: r['id'])),
                  title: Text(
                    r['title'],
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: .bold),
                  ),
                  subtitle: StatusDot(status: r['status'], label: reportStatus(r)),
                  trailing: const Icon(Icons.chevron_right),
                ),
              ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const IconTile(icon: Icons.card_giftcard, color: AppColors.medium, size: 36),
                    title: const Text('Rewards'),
                    trailing: Text('${formatPoints(points)} P'),
                    onTap: () => openPage(const StudentRewardsPage()),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const IconTile(icon: Icons.notifications_outlined, color: AppColors.primary, size: 36),
                    title: const Text('Notification settings'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openPage(const StudentNotificationSettingsPage()),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const IconTile(icon: Icons.logout, color: AppColors.critical, size: 36),
                    title: const Text('Log out', style: TextStyle(color: AppColors.critical)),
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