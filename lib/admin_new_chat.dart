import 'package:flutter/material.dart';
import 'package:tarcare/app_ui.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';
import 'package:tarcare/chat_page.dart';
import 'package:tarcare/admin_review_report.dart';

class AdminNewChatPage extends StatefulWidget {
  const AdminNewChatPage({super.key});

  @override
  State<AdminNewChatPage> createState() => _AdminNewChatPageState();
}

class _AdminNewChatPageState extends State<AdminNewChatPage> {

  List<Map<String, dynamic>> reports = [];
  bool loading = true;
  String? errorText;
  String query = '';

  @override
  void initState() {
    super.initState();
    loadReports();
  }

  Future<void> loadReports() async {
    try {
      final rows = await supabase
          .from('reports')
          .select('id, code, title, status, created_at, profiles(full_name, student_id)')
          .order('created_at', ascending: false);

      if (!mounted) return;
      setState(() {
        reports = rows;
        loading = false;
        errorText = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorText = 'Cannot load reports. Pull down to try again.';
        loading = false;
      });
    }
  }

  String studentName(Map<String, dynamic> r) {
    final String name = (r['profiles']?['full_name'] ?? '').toString();
    return name.isEmpty ? 'Student' : name;
  }

  List<Map<String, dynamic>> get shownReports {
    final q = query.trim().toLowerCase();
    final list = reports.where((r) {
      if (q.isEmpty) return true;
      final text = '${studentName(r)} ${r['profiles']?['student_id'] ?? ''} '
          '${r['code']} ${r['title']}'
          .toLowerCase();
      return text.contains(q);
    }).toList();

    final open = list.where((r) => isOpenStatus(r['status'])).toList();
    final closed = list.where((r) => !isOpenStatus(r['status'])).toList();
    return [...open, ...closed];
  }

  void openChat(Map<String, dynamic> r) {
    final name = studentName(r);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ChatPage(
          reportId: r['id'],
          title: name,
          subtitle: '${r['code']} ${r['title']}',
          avatarText: initials(name),
          onOpenReport: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AdminReviewReportPage(reportId: r['id']),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = shownReports;

    return Scaffold(
      appBar: AppBar(title: const Text('New chat')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Search student, student ID or report',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) => setState(() => query = value),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Choose the report you want to talk about',
                style: TextStyle(fontSize: 12, color: context.faint),
              ),
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
              onRefresh: loadReports,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  if (errorText != null)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(errorText!, style: const TextStyle(color: AppColors.critical)),
                    ),
                  if (errorText == null && list.isEmpty)
                    Padding(
                      padding: EdgeInsets.only(top: 40),
                      child: Text(
                        'No matching reports.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: context.faint),
                      ),
                    ),
                  for (final r in list)
                    ListTile(
                      onTap: () => openChat(r),
                      leading: CircleAvatar(child: Text(initials(studentName(r)))),
                      title: Text(
                        '${r['code']}  ${r['title']}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${studentName(r)}  ·  ${r['profiles']?['student_id'] ?? ''}',
                      ),
                      trailing: Text(
                        statusLabel(r['status']),
                        style: TextStyle(
                          fontSize: 12,
                          color: statusColor(r['status']),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}