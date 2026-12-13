import 'package:flutter/material.dart';
import 'package:tarcare/student_report_detail.dart';
import 'package:tarcare/app_ui.dart';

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
      backgroundColor: AppColors.primary,
      body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                const Spacer(),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      shape: .circle,
                    ),
                    child: const CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.white,
                      child: Icon(Icons.check_rounded, size: 56, color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Report sent',
                  textAlign: .center,
                  style: TextStyle(fontSize: 26, fontWeight: .bold, color: Colors.white),
                ),
                const SizedBox(height: 8),
                const Text(
                  "Facilities Maintenance has been notified. We'll tell you when someone reviews it.",
                  textAlign: .center,
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: .circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      Row(
                        children: [
                          Text(
                            code,
                            style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: .w600),
                          ),
                          const Spacer(),
                          SeverityPill(severity: severity),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(title, style: const TextStyle(fontSize: 16, fontWeight: .bold)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 14, color: AppColors.muted),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(location, style: const TextStyle(color: AppColors.muted)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 12),
                      const Row(
                        children: [
                          PointsBadge(),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '+25 points once maintenance verifies it',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                    ),
                    onPressed: () {
                      Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (context) => StudentReportDetailPage(reportId: reportId))
                      );
                    },
                    child: const Text('Track this report')
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white70),
                    ),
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
