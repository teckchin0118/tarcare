import 'package:flutter/material.dart';

class AdminReviewReportPage extends StatefulWidget {
  final Map<String, String> report;

  const AdminReviewReportPage({super.key, required this.report});

  @override
  State<AdminReviewReportPage> createState() => _AdminReviewReportPageState();
}

class _AdminReviewReportPageState extends State<AdminReviewReportPage> {
  late String reportId;
  late String title;
  late String location;
  late String student;
  late String status;

  late String selectedSeverity;
  String selectedTechnician = 'Ahmad Rizal (HVAC)';
  final TextEditingController noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    reportId = widget.report['id'] ?? 'Report';
    title = widget.report['title'] ?? '';
    location = widget.report['location'] ?? '';
    student = widget.report['student'] ?? '';
    status = widget.report['status'] ?? 'Pending Review';
    selectedSeverity = widget.report['severity'] ?? 'Medium';
  }

  final List<String> severities = const [
    'Critical',
    'High',
    'Medium',
    'Low',
  ];

  final List<String> technicians = const [
    'Ahmad Rizal (HVAC)',
    'Lim Wei Ming (Electrical)',
    'Faizal Hakim (Plumbing)',
    'Nurul Huda (General Maintenance)',
  ];

  @override
  void dispose() {
    noteController.dispose();
    super.dispose();
  }

  void rejectReport() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Report rejected and student notified')),
    );
    Navigator.pop(context);
  }

  void approveAndAssign() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Approved ($selectedSeverity) and assigned $selectedTechnician',
        ),
      ),
    );
    Navigator.pop(context);
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Review $reportId'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('Location: $location'),
                    const SizedBox(height: 4),
                    Text('Reported by: $student'),
                    const SizedBox(height: 4),
                    Text('Current status: $status'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: selectedSeverity,
              decoration: const InputDecoration(
                labelText: 'Confirm severity',
                border: OutlineInputBorder(),
              ),
              items: severities
                  .map(
                    (sev) => DropdownMenuItem<String>(
                  value: sev,
                  child: Text(sev),
                ),
              )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedSeverity = value;
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: selectedTechnician,
              decoration: const InputDecoration(
                labelText: 'Assign technician',
                border: OutlineInputBorder(),
              ),
              items: technicians
                  .map(
                    (tech) => DropdownMenuItem<String>(
                  value: tech,
                  child: Text(tech),
                ),
              )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedTechnician = value;
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: noteController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Admin note for student',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: rejectReport,
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: approveAndAssign,
                    child: const Text('Approve and assign'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
