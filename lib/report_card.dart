import 'package:flutter/material.dart';
import 'package:tarcare/report_utils.dart';

class ReportCard extends StatelessWidget {
  const ReportCard({super.key, required this.report, required this.onTap});

  final Map<String, dynamic> report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final room = report['rooms'];
    final needsConfirm = report['status'] == 'fixed' &&
        report.containsKey('ratings') &&
        report['ratings'] == null;
    final label = needsConfirm ? 'Fixed, confirm it' : statusLabel(report['status']);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: .circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Row(
                children: [
                  Text(
                    report['code'],
                    style: const TextStyle(fontWeight: .bold),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    severityLabel(report['severity']),
                    style: TextStyle(
                      color: severityColor(report['severity']),
                      fontWeight: .bold,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor(report['status']).withValues(alpha: 0.12),
                      borderRadius: .circular(20),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        color: statusColor(report['status']),
                        fontSize: 12,
                        fontWeight: .w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                report['title'],
                style: const TextStyle(fontSize: 16, fontWeight: .w600),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      room == null ? '' : formatLocation(room),
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ),
                  Text(
                    timeAgo(report['created_at']),
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}