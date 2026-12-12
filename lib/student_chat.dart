import 'package:flutter/material.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';

class StudentChatPage extends StatefulWidget {
  const StudentChatPage({
    super.key,
    required this.reportId,
    required this.code,
    required this.title,
  });

  final String reportId;
  final String code;
  final String title;

  @override
  State<StudentChatPage> createState() => _StudentChatPageState();
}

class _StudentChatPageState extends State<StudentChatPage> {

  final messageController = TextEditingController();

  late final Stream<List<Map<String, dynamic>>> messagesStream;
  bool sending = false;
  String get myId => supabase.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    messagesStream = supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('report_id', widget.reportId)
        .order('created_at', ascending: true);
  }

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final text = messageController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      sending = true;
    });

    try {
      await supabase.from('messages').insert({
        'report_id': widget.reportId,
        'body': text,
      });
      messageController.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot send. Check your internet.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          sending = false;
        });
      }
    }
  }

  Widget bubble(Map<String, dynamic> message) {
    final mine = message['sender_id'] == myId;
    return Align(
      alignment: mine ? .centerRight : .centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          color: mine
              ? Theme.of(context).colorScheme.primary
              : Colors.grey.shade200,
          borderRadius: .circular(16),
        ),
        child: Column(
          crossAxisAlignment: .end,
          children: [
            Text(
              message['body'],
              style: TextStyle(color: mine ? Colors.white : Colors.black),
            ),
            const SizedBox(height: 2),
            Text(
              formatClock(message['created_at']),
              style: TextStyle(
                fontSize: 10,
                color: mine ? Colors.white70 : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: .start,
          children: [
            const Text('Facilities Maintenance'),
            Text(
              '${widget.code} ${widget.title}',
              style: const TextStyle(fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: messagesStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Cannot load messages. Check your internet.'),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final messages = snapshot.data!.reversed.toList();
                if (messages.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No messages yet. Ask Facilities anything about this report.',
                        textAlign: .center,
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length,
                  itemBuilder: (context, i) => bubble(messages[i]),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: messageController,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: .send,
                      onSubmitted: (_) => send(),
                      decoration: InputDecoration(
                        hintText: 'Type a message',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: .circular(24),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: sending ? null : send,
                    icon: const Icon(Icons.send),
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