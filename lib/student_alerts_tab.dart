import 'package:flutter/material.dart';
import 'package:tarcare/app_ui.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';
import 'package:tarcare/student_report_detail.dart';

class StudentAlertsTab extends StatefulWidget {
  const StudentAlertsTab({super.key});

  @override
  State<StudentAlertsTab> createState() => _StudentAlertsTabState();
}

class _StudentAlertsTabState extends State<StudentAlertsTab> {

  late final Stream<List<Map<String, dynamic>>> alertsStream;
  String filter = 'report';
  Set<String> confirmable = {};
  Set<dynamic> latestFixedAlerts = {};

  @override
  void initState() {
    super.initState();
    alertsStream = supabase
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', supabase.auth.currentUser!.id)
        .order('created_at', ascending: false)
        .asyncMap((rows) async {
            await loadConfirmable();
            return rows;
        });
  }

  Future<void> loadConfirmable() async {
    try {
      final rows = await supabase
          .from('reports')
          .select('id, ratings(stars)')
          .eq('student_id', supabase.auth.currentUser!.id)
          .eq('status', 'fixed');
      confirmable = rows
          .where((r) => r['ratings'] == null)
          .map((r) => r['id'] as String)
          .toSet();
    } catch (e) {
      confirmable = {};
    }
  }

  Future<void> markAllRead() async {
    try {
      await supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', supabase.auth.currentUser!.id)
          .eq('is_read', false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot update. Check your internet.')),
      );
    }
  }

  Future<void> openAlert(Map<String, dynamic> alert) async {
    if (alert['is_read'] == false) {
      try {
        await supabase
            .from('notifications')
            .update({'is_read': true})
            .eq('id', alert['id']);
      } catch (e) {
        debugPrint('Mark read failed: $e');
      }
    }
    if (!mounted || alert['report_id'] == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentReportDetailPage(reportId: alert['report_id']),
      ),
    );
    await loadConfirmable();
    if (mounted) setState(() {});
  }

  IconData kindIcon(String kind) {
    switch (kind) {
      case 'campus':
        return Icons.warning_amber_rounded;
      case 'rewards':
        return Icons.card_giftcard;
      default:
        return Icons.build_outlined;
    }
  }

  Color kindColor(String kind) {
    switch (kind) {
      case 'campus':
        return AppColors.critical;
      case 'rewards':
        return AppColors.medium;
      default:
        return AppColors.primary;
    }
  }

  Widget filterTab(String value, String label, List<Map<String, dynamic>> all) {
    final unread =
        all.where((n) => n['kind'] == value && n['is_read'] == false).length;
    final selected = filter == value;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => filter = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? context.surface : Colors.transparent,
            borderRadius: .circular(10),
          ),
          child: Text(
            unread > 0 ? '$label $unread' : label,
            textAlign: .center,
            style: TextStyle(
              fontWeight: selected ? .bold : .w500,
              color: selected ? context.ink : context.faint,
            ),
          ),
        ),
      ),
    );
  }

  Widget alertTile(Map<String, dynamic> alert) {
    final unread = alert['is_read'] == false;
    final String kind = alert['kind'] ?? 'report';
    final needsConfirm = latestFixedAlerts.contains(alert['id']) &&
        confirmable.contains(alert['report_id']);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: .circular(16),
        border: Border.all(color: unread ? AppColors.primary.withValues(alpha: 0.35) : context.line),
      ),
      clipBehavior: .antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => openAlert(alert),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: .start,
              children: [
                IconTile(icon: kindIcon(kind), color: kindColor(kind)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              alert['title'],
                              style: TextStyle(fontWeight: unread ? .bold : .w500),
                            ),
                          ),
                          if (unread)
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(left: 6),
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: .circle,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        alert['body'] ?? '',
                        style: TextStyle(fontSize: 13, color: context.faint),
                      ),
                      if (needsConfirm) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 38,
                          child: FilledButton(
                            style: FilledButton.styleFrom(minimumSize: const Size(0, 38)),
                            onPressed: () => openAlert(alert),
                            child: const Text('Confirm fix'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  timeAgo(alert['created_at']),
                  style: TextStyle(fontSize: 12, color: context.faint),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alerts'),
        actions: [
          TextButton(
            onPressed: markAllRead,
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: alertsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Cannot load alerts. Check your internet.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final all = snapshot.data!;
          final shown = all.where((n) => n['kind'] == filter).toList();

          final seenReports = <dynamic>{};
          latestFixedAlerts = {};
          for (final n in all) {
            if ((n['title'] as String).endsWith('Fixed, please confirm') &&
                seenReports.add(n['report_id'])) {
              latestFixedAlerts.add(n['id']);
            }
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: context.track,
                  borderRadius: .circular(12),
                ),
                child: Row(
                  children: [
                    filterTab('report', 'My reports', all),
                    filterTab('campus', 'Campus', all),
                    filterTab('rewards', 'Rewards', all),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (shown.isEmpty)
                Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Text(
                    'No alerts here yet.',
                    textAlign: .center,
                    style: TextStyle(color: context.faint),
                  ),
                ),
              ...shown.map((alert) => alertTile(alert)),
            ],
          );
        },
      ),
    );
  }
}
