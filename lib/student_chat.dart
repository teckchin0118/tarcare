import 'package:flutter/material.dart';
import 'package:tarcare/chat_page.dart';

class StudentChatPage extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return ChatPage(
      reportId: reportId,
      title: 'Facilities Maintenance',
      subtitle: '$code $title',
      avatarText: 'FM',
    );
  }
}