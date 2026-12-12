import 'dart:async';
import 'package:flutter/material.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';
import 'package:tarcare/chat_page.dart';
import 'package:tarcare/admin_new_chat.dart';

class AdminChatsTab extends StatefulWidget {
  const AdminChatsTab({super.key});

  @override
  State<AdminChatsTab> createState() => _AdminChatsTabState();
}

class _AdminChatsTabState extends State<AdminChatsTab> {
  static const accentColor = Color(0xFF128C7E);

  StreamSubscription<List<Map<String, dynamic>>>? messagesSub;
  List<Map<String, dynamic>> messages = [];
  final Map<String, Map<String, dynamic>> reportInfo = {};
  bool loading = true;
  String? errorText;
  String query = '';

  @override
  void initState() {
    super.initState();
    messagesSub = supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .listen(
      onMessages,
      onError: (e) {
        if (!mounted) return;
        setState(() {
          errorText = 'Cannot load chats. Check your internet.';
          loading = false;
        });
      },
    );
  }

  @override
  void dispose() {
    messagesSub?.cancel();
    super.dispose();
  }

  Future<void> onMessages(List<Map<String, dynamic>> rows) async {
    final missing = rows
        .map((m) => m['report_id'] as String)
        .where((id) => !reportInfo.containsKey(id))
        .toSet()
        .toList();

    if (missing.isNotEmpty) {
      try {
        final infos = await supabase
            .from('reports')
            .select('id, code, title, student_id, profiles(full_name, student_id)')
            .inFilter('id', missing);
        for (final r in infos) {
          reportInfo[r['id']] = r;
        }
      } catch (e) {
        debugPrint('Load chat reports failed: $e');
      }
    }

    if (!mounted) return;
    setState(() {
      messages = rows;
      loading = false;
      errorText = null;
    });
  }

  List<Map<String, dynamic>> get threads {
    final sorted = [...messages]
      ..sort((a, b) => b['created_at'].compareTo(a['created_at']));

    final latest = <String, Map<String, dynamic>>{};
    for (final m in sorted) {
      latest.putIfAbsent(m['report_id'], () => m);
    }

    final q = query.trim().toLowerCase();
    return latest.values.where((m) {
      if (q.isEmpty) return true;
      final r = reportInfo[m['report_id']];
      final text = '${studentName(r)} ${r?['code'] ?? ''} ${r?['title'] ?? ''} ${m['body']}'
          .toLowerCase();
      return text.contains(q);
    }).toList();
  }

  String studentName(Map<String, dynamic>? report) {
    final profile = report?['profiles'];
    final String name = (profile?['full_name'] ?? '').toString();
    return name.isEmpty ? 'Student' : name;
  }

  void openChat(Map<String, dynamic> report) {
    final name = studentName(report);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatPage(
          reportId: report['id'],
          title: name,
          subtitle: '${report['code']} ${report['title']}',
          avatarText: initials(name),
        ),
      ),
    );
  }

  Widget threadTile(Map<String, dynamic> last) {
    final report = reportInfo[last['report_id']];
    if (report == null) return const SizedBox();

    final name = studentName(report);
    final needsReply = last['sender_id'] == report['student_id'];

    return ListTile(
      onTap: () => openChat(report),
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: accentColor.withValues(alpha: 0.15),
        child: Text(
          initials(name),
          style: const TextStyle(color: accentColor, fontWeight: FontWeight.bold),
        ),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            chatListTime(last['created_at']),
            style: TextStyle(
              fontSize: 12,
              color: needsReply ? accentColor : Colors.grey,
              fontWeight: needsReply ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${report['code']} ${report['title']}',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              if (!needsReply) ...[
                const Icon(Icons.done_all, size: 16, color: Colors.blue),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  last['body'],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: needsReply ? Colors.black87 : Colors.black54,
                    fontWeight: needsReply ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
              if (needsReply)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Reply',
                    style: TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (errorText != null) {
      return Center(child: Text(errorText!));
    }

    final list = threads;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        tooltip: 'New chat',
        backgroundColor: accentColor,
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AdminNewChatPage()),
          );
        },
        child: const Icon(Icons.chat),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search student, report or message',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.grey.shade100,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) => setState(() => query = value),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No chats yet. Tap the chat button below to message a student '
                      'about one of their reports.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
                : ListView.separated(
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: list.length,
              separatorBuilder: (context, i) =>
              const Divider(height: 1, indent: 80),
              itemBuilder: (context, i) => threadTile(list[i]),
            ),
          ),
        ],
      ),
    );
  }
}