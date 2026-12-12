import 'package:flutter/material.dart';
import 'package:tarcare/report_utils.dart';

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, required this.savedAt});

  final DateTime savedAt;

  @override
  Widget build(BuildContext context) {
    final iso = savedAt.toIso8601String();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade50,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 20, color: Colors.blueGrey.shade700),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Offline. Showing data from ${formatDay(iso)} ${formatClock(iso)}. '
                  'Try to refresh when you are back online.',
              style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade800),
            ),
          ),
        ],
      ),
    );
  }
}
