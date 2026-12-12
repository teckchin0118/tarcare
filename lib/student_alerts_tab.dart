import 'package:flutter/material.dart';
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

  @override
  void initState() {
    super.initState();
    alertsStream = supabase
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', supabase.auth.currentUser!.id)
        .order('created_at', ascending: false);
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
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentReportDetailPage(reportId: alert['report_id']),
      ),
    );
  }

  IconData kindIcon(String kind) {
    switch (kind) {
      case 'campus':
        return Icons.warning_amber;
      case 'rewards':
        return Icons.stars;
      default:
        return Icons.build;
    }
  }

  Color kindColor(String kind) {
    switch (kind) {
      case 'campus':
        return Colors.red;
      case 'rewards':
        return Colors.amber.shade800;
      default:
        return Colors.blue;
    }
  }

  Widget filterChip(String value, String label, List<Map<String, dynamic>> all) {
    final unread =
        all.where((n) => n['kind'] == value && n['is_read'] == false).length;

    return ChoiceChip(
      label: Text(unread > 0 ? '$label $unread' : label),
      selected: filter == value,
      onSelected: (_) => setState(() => filter = value),
    );
  }

  Widget alertTile(Map<String, dynamic> alert) {
    final unread = alert['is_read'] == false;
    final String kind = alert['kind'] ?? 'report';

    return Card(
      color: unread ? Colors.blue.shade50 : null,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => openAlert(alert),
        leading: CircleAvatar(
          backgroundColor: kindColor(kind).withValues(alpha: 0.15),
          child: Icon(kindIcon(kind), color: kindColor(kind)),
        ),
        title: Text(
          alert['title'],
          style: TextStyle(
            fontWeight: unread ? .bold : .normal,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: .start,
          children: [
            Text(alert['body'] ?? ''),
            if ((alert['title'] as String).endsWith('Fixed, please confirm')) ...[
              const SizedBox(height: 6),
              FilledButton.tonal(
                onPressed: () => openAlert(alert),
                child: const Text('Confirm fix'),
              ),
            ],
          ],
        ),
        trailing: Text(
          timeAgo(alert['created_at']),
          style: const TextStyle(fontSize: 12, color: Colors.grey),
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

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              Wrap(
                spacing: 8,
                children: [
                  filterChip('report', 'My reports', all),
                  filterChip('campus', 'Campus', all),
                  filterChip('rewards', 'Rewards', all),
                ],
              ),
              const SizedBox(height: 12),
              if (shown.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Text('No alerts here yet.', textAlign: .center),
                ),
              ...shown.map((alert) => alertTile(alert)),
            ],
          );
        },
      ),
    );
  }
}
