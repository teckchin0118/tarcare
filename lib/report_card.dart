import 'package:flutter/material.dart';
import 'package:tarcare/report_utils.dart';
import 'package:tarcare/app_ui.dart';

class ReportCard extends StatelessWidget {
  const ReportCard({super.key, required this.report, required this.onTap, this.note});

  final Map<String, dynamic> report;
  final VoidCallback onTap;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final room = report['rooms'];
    final place = [room == null ? '' : formatLocation(room), note ?? '']
        .where((part) => part.isNotEmpty)
        .join('  ·  ');
    final needsConfirm = report['status'] == 'fixed' &&
        report.containsKey('ratings') &&
        report['ratings'] == null;
    final label = needsConfirm ? 'Fixed, confirm it' : statusLabel(report['status']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: .circular(16),
        border: Border.all(color: context.line),
      ),
      clipBehavior: .antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: .stretch,
              children: [
                Container(width: 5, color: severityColor(report['severity'])),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        CategoryTile(icon: report['categories']?['icon']),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: .start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    report['code'],
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: context.faint,
                                      fontWeight: .w600,
                                    ),
                                  ),
                                  const Spacer(),
                                  SeverityPill(severity: report['severity']),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                report['title'],
                                maxLines: 2,
                                overflow: .ellipsis,
                                style: const TextStyle(fontSize: 16, fontWeight: .bold),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(Icons.location_on_outlined, size: 14, color: context.faint),
                                  const SizedBox(width: 2),
                                  Expanded(
                                    child: Text(
                                      place,
                                      overflow: .ellipsis,
                                      style: TextStyle(fontSize: 13, color: context.faint),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: StatusDot(
                                      status: needsConfirm ? 'fixed' : report['status'],
                                      label: label,
                                    ),
                                  ),
                                  Text(
                                    timeAgo(report['created_at']),
                                    style: TextStyle(fontSize: 12, color: context.faint),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
