import 'package:flutter/material.dart';

class AdminChatsTab extends StatefulWidget {
  const AdminChatsTab({super.key});

  @override
  State<AdminChatsTab> createState() => _AdminChatsTabState();
}

class _AdminChatsTabState extends State<AdminChatsTab> {
  final TextEditingController messageController = TextEditingController();
  int selectedThreadIndex = 0;
  late Map<String, dynamic> currentThread;
  late List messages;

  final threads = [
  {
  'reportId': 'TC-1048',
  'studentName': 'Ang Teck Chin',
  'issue': 'Aircon dripping onto desks (Block D, D204)',
  'messages': [
    {
    'sender': 'Ang Teck Chin',
    'text': 'Water is dripping onto rows 3-4 in D204.',
    'isAdmin': false,
    },
    {
    'sender': 'Admin',
    'text': 'Likely a blocked drain pipe. Technician assigned.',
    'isAdmin': true,
    },
  ],
  },
  {
  'reportId': 'TC-1047',
  'studentName': 'Ang Teck Chin',
  'issue': 'Exposed wiring at staircase (Block K, L2)',
  'messages': [
    {
    'sender': 'Ang Teck Chin',
    'text': 'Wires are hanging near the landing.',
    'isAdmin': false,
    },
    {
    'sender': 'Admin',
    'text': 'Marked critical. Electrical team is on the way.',
    'isAdmin': true,
    },
  ],
  },
  ];

  @override
  void initState() {
    super.initState();
    syncSelectedThread();
  }

  void syncSelectedThread() {
    currentThread = threads[selectedThreadIndex];
    messages = currentThread['messages'];
  }

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }

  void sendMessage() {
    final text = messageController.text.trim();
    if (text.isEmpty) {
      return;
  }

  setState(() {
    messages.add({
      'sender': 'Admin',
      'text': text,
      'isAdmin': true,
    });
    messageController.clear();
  });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: threads.length,
              itemBuilder: (context, index) {
                final thread = threads[index];
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text('${thread['reportId']} - ${thread['studentName']}'),
                    selected: selectedThreadIndex == index,
                    onSelected: (selected) {
                      setState(() {
                        selectedThreadIndex = index;
                        syncSelectedThread();
                      });
                    },
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Text(
            currentThread['issue'] as String,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final msg = messages[index];
                final isAdmin = msg['isAdmin'] as bool;
                return Align(
                  alignment:
                  isAdmin ? Alignment.centerRight : Alignment.centerLeft,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            msg['sender'] as String,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(msg['text'] as String),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: messageController,
                  decoration: const InputDecoration(
                    hintText: 'Reply to student...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: sendMessage,
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ],
      ),
    );

  }
}
