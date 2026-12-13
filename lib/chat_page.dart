import 'package:flutter/material.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';
import 'package:tarcare/app_ui.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({
    super.key,
    required this.reportId,
    required this.title,
    required this.subtitle,
    required this.avatarText,
    this.onOpenReport
  });

  final String reportId;
  final String title;
  final String subtitle;
  final String avatarText;
  final VoidCallback? onOpenReport;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {


  final messageCtrl = TextEditingController();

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
    messageCtrl.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final text = messageCtrl.text.trim();
    if (text.isEmpty) return;

    setState(() {
      sending = true;
    });

    try {
      await supabase.from('messages').insert({
        'report_id': widget.reportId,
        'body': text,
      });
      messageCtrl.clear();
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
          color: context.surface,
          borderRadius: .circular(20),
          border: Border.all(color: context.line),
        ),
        child: Text(
          formatDay(iso),
          style: TextStyle(fontSize: 12, color: context.faint, fontWeight: .w600),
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
        padding: const EdgeInsets.fromLTRB(12, 8, 10, 6),
        decoration: BoxDecoration(
          color: mine ? AppColors.primary : context.surface,
          borderRadius: .only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(mine ? 16 : 4),
            bottomRight: Radius.circular(mine ? 4 : 16),
          ),
          border: mine ? null : Border.all(color: context.line),
        ),
        child: Wrap(
          alignment: .end,
          crossAxisAlignment: .end,
          spacing: 8,
          children: [
            Text(
              message['body'],
              style: TextStyle(fontSize: 15, color: mine ? Colors.white : context.ink),
            ),
            Text(
              formatClock(message['created_at']),
              style: TextStyle(fontSize: 11, color: mine ? Colors.white70 : context.faint),
            ),
          ],
        ),
      ),
    );
  }

  Widget inputBar() {
    return Container(
      decoration: BoxDecoration(
        color: context.surface,
        border: Border(top: BorderSide(color: context.line)),
      ),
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
                    color: context.page,
                    borderRadius: .circular(24),
                  ),
                  child: TextField(
                    controller: messageCtrl,
                    minLines: 1,
                    maxLines: 5,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => send(),
                    decoration: const InputDecoration(
                      hintText: 'Type a message',
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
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
                backgroundColor: AppColors.primary,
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
                      : const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget reportBar() {
    return Material(
      color: context.surface,
      child: InkWell(
        onTap: widget.onOpenReport,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: context.line)),
          ),
          child: Row(
            children: [
              const IconTile(icon: Icons.description_outlined, color: AppColors.primary, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: .bold),
                ),
              ),
              Text(
                'Open report',
                style: TextStyle(color: context.accent, fontWeight: .bold, fontSize: 13),
              ),
              Icon(Icons.chevron_right, color: context.accent),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: context.surface,
        titleSpacing: 0,
        shape: Border(bottom: BorderSide(color: context.line)),
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.navy,
              child: Text(
                widget.avatarText,
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: .bold),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(fontSize: 16, fontWeight: .bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    widget.subtitle,
                    style: TextStyle(fontSize: 12, color: context.faint),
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
          if (widget.onOpenReport != null) reportBar(),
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
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No messages yet. Say hello about this report.',
                        textAlign: .center,
                        style: TextStyle(color: context.faint),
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