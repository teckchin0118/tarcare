import 'package:flutter/material.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({
    super.key,
    required this.reportId,
    required this.title,
    required this.subtitle,
    required this.avatarText,
  });

  final String reportId;
  final String title;
  final String subtitle;
  final String avatarText;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {

  static const headerColor = Color(0xFF075E54);
  static const sendColor = Color(0xFF128C7E);
  static const backgroundColor = Color(0xFFECE5DD);
  static const myBubbleColor = Color(0xFFDCF8C6);
  static const dayChipColor = Color(0xFFE1F2FB);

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

  Widget dayChip(String iso) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: dayChipColor,
          borderRadius: .circular(8),
        ),
        child: Text(
          formatDay(iso),
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
      ),
    );
  }

  Widget bubble(Map<String, dynamic> message) {
    final mine = message['sender_id'] == myId;
    return Align(
      alignment: mine ? .centerRight : .centerLeft,
      child: Container(
        margin: EdgeInsets.only(
          top: 2,
          bottom: 2,
          left: mine ? 60 : 0,
          right: mine ? 0 : 60,
        ),
        padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
        decoration: BoxDecoration(
          color: mine ? myBubbleColor : Colors.white,
          borderRadius: .only(
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12),
            bottomLeft: Radius.circular(mine ? 12 : 2),
            bottomRight: Radius.circular(mine ? 2 : 12),
          ),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 1, offset: Offset(0, 1)),
          ],
        ),
        child: Wrap(
          alignment: .end,
          crossAxisAlignment: .end,
          spacing: 8,
          children: [
            Text(message['body'], style: const TextStyle(fontSize: 15)),
            Text(
              formatClock(message['created_at']),
              style: const TextStyle(fontSize: 11, color: Colors.black45),
            ),
          ],
        ),
      ),
    );
  }

  Widget inputBar() {
    return Container(
      color: backgroundColor,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
          child: Row(
            crossAxisAlignment: .end,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: .circular(24),
                  ),
                  child: TextField(
                    controller: messageController,
                    minLines: 1,
                    maxLines: 5,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => send(),
                    decoration: const InputDecoration(
                      hintText: 'Message',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              CircleAvatar(
                radius: 24,
                backgroundColor: sendColor,
                child: IconButton(
                  onPressed: sending ? null : send,
                  icon: sending
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Icon(Icons.send, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: headerColor,
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: Colors.white24,
              child: Text(
                widget.avatarText,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(fontSize: 16),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    widget.subtitle,
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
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
                        'No messages yet. Say hello about this report.',
                        textAlign: .center,
                        style: TextStyle(color: Colors.black54),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  itemCount: messages.length,
                  itemBuilder: (context, i) {
                    final message = messages[i];
                    final firstOfDay = i == messages.length - 1 ||
                        !sameDay(message['created_at'], messages[i + 1]['created_at']);
                    if (!firstOfDay) return bubble(message);
                    return Column(
                      children: [
                        dayChip(message['created_at']),
                        bubble(message),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          inputBar(),
        ],
      ),
    );
  }
}