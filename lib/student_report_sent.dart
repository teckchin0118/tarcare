import 'package:flutter/material.dart';
import 'package:tarcare/report_utils.dart';
import 'package:tarcare/student_report_detail.dart';

class StudentReportSentPage extends StatelessWidget {
  const StudentReportSentPage({
    super.key,
    required this.reportId,
    required this.code,
    required this.title,
    required this.severity,
    required this.location
  });

  final String reportId;
  final String code;
  final String title;
  final String severity;
  final String location;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                const Spacer(),
                const Icon(Icons.check_circle, size: 72, color: Colors.green),
                const SizedBox(height: 16),
                const Text(
                  'Report sent',
                  textAlign: .center,
                  style: TextStyle(fontSize: 22, fontWeight: .bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  "Facilities Maintenance has been notified. We'll tell you when someone reviews it.",
                  textAlign: .center,
                ),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: .start,
                      children: [
                        Row(
                          children: [
                            Text(code, style: const TextStyle(fontWeight: .bold)),
                            const SizedBox(width: 8),
                            Text(
                              severityLabel(severity),
                              style: TextStyle(
                                color: severityColor(severity),
                                fontWeight: .bold
                              ),
                            )
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(title, style: const TextStyle(fontSize: 16)),
                        Text(location, style: const TextStyle(color: Colors.grey))
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  '+25 points once maintenance verifies it',
                  textAlign: .center,
                ),
                const Spacer(),
                FilledButton(
                    onPressed: () {
                      Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (context) => StudentReportDetailPage(reportId: reportId))
                      );
                    }, 
                    child: const Text('Track this report')
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                    }, 
                    child: const Text('Back to home')
                )
              ],
            ),
          )
      ),
    );
  }
}
