import 'package:flutter/material.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';

class AdminReviewReportPage extends StatefulWidget {
  final String reportId;

  const AdminReviewReportPage({super.key, required this.reportId});

  @override
  State<AdminReviewReportPage> createState() => _AdminReviewReportPageState();
}

class _AdminReviewReportPageState extends State<AdminReviewReportPage> {
  bool isLoading = true;
  bool isSaving = false;
  String? errorText;

  String reportCode = 'Report';
  String title = '';
  String location = '';
  String student = '';
  String status = 'submitted';
  String selectedSeverity = 'medium';
  int? selectedTechnicianId;
  String selectedTechnicianName = '';

  final TextEditingController noteController = TextEditingController();

  final List<String> severities = const [
    'critical',
    'high',
    'medium',
    'low',
  ];

  List<dynamic> technicians = [];

  bool get isPendingReview => status == 'submitted' || status == 'pending_review';

  @override
  void initState() {
    super.initState();
    loadReport();
  }

  Future<void> loadReport() async {
    try {
      final row = await supabase
          .from('reports')
          .select('*, rooms(block, level, room), categories(name), technicians(id, name, phone)')
          .eq('id', widget.reportId)
          .single();

      final techRows = await supabase
          .from('technicians')
          .select('id, name')
          .order('name');

      if (!mounted) return;
      setState(() {
        reportCode = row['code']?.toString() ?? 'Report';
        title = row['title']?.toString() ?? '';
        location = row['rooms'] == null ? '' : formatLocation(row['rooms']);
        student = row['student_id']?.toString() ?? '';
        status = (row['status'] ?? 'pending_review').toString();
        selectedSeverity = (row['severity'] ?? 'medium').toString();

        technicians = List.from(techRows);

        if (row['technicians'] != null) {
          selectedTechnicianId = row['technicians']['id'];
          selectedTechnicianName = row['technicians']['name']?.toString() ?? '';
        } else if (technicians.isNotEmpty) {
          selectedTechnicianId = technicians.first['id'];
          selectedTechnicianName = technicians.first['name']?.toString() ?? '';
        }

        noteController.text = row['admin_note']?.toString() ?? '';
        isLoading = false;
        errorText = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorText = 'Cannot load report details.';
        isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    noteController.dispose();
    super.dispose();
  }

  Future<void> updateReportStatus(
      String newStatus, {
        bool includeSeverity = false,
        bool includeTechnician = false,
        bool includeAdminNote = false,
        bool popAfterSave = false,
        String? successMessage,
      }
      ) async {
    setState(() {
      isSaving = true;
    });

    final Map<String, dynamic> payload = {
      'status': newStatus,
    };

    if (includeSeverity) {
      payload['severity'] = selectedSeverity;
    }
    if (includeTechnician && selectedTechnicianId != null) {
      payload['technician_id'] = selectedTechnicianId;
    }
    if (includeAdminNote) {
      payload['admin_note'] = noteController.text.trim();
    }

    try {
      await supabase
          .from('reports')
          .update(payload)
          .eq('id', widget.reportId);
      if (!mounted) {
        return;
      }

      setState(() {
        status = newStatus;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(successMessage ?? 'Status updated to $newStatus'),
        ),
      );

      if (popAfterSave) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  Future<void> acceptReport() async {
    await updateReportStatus(
      'accepted',
      includeSeverity: true,
      includeAdminNote: true,
      successMessage: 'Report accepted',
    );
  }

  Future<void> rejectReport() async {
    if (noteController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a reason in Admin note before rejecting.'),
        ),
      );
      return;
    }

    await updateReportStatus(
      'rejected',
      includeAdminNote: true,
      popAfterSave: true,
      successMessage: 'Report rejected',
    );
  }

  Future<void> assignTechnician() async {
    await updateReportStatus(
      'assigned',
      includeTechnician: true,
      successMessage: 'Assigned to $selectedTechnicianName',
    );
  }

  Future<void> startRepairing() async {
    await updateReportStatus(
      'repairing',
      successMessage: 'Status updated to Repairing',
    );
  }

  Future<void> markAsFixed() async {
    await updateReportStatus(
      'fixed',
      popAfterSave: true,
      successMessage: 'Report marked as Fixed',
    );
  }


  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (errorText != null) {
      return Scaffold(
        appBar: AppBar(title: Text('Review $reportCode')),
        body: Center(child: Text(errorText!)),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Review $reportCode'),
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
                    const SizedBox(height: 4),
                    Text('Severity: $selectedSeverity'),
                    if (status == 'assigned' ||
                        status == 'repairing' ||
                        status == 'fixed') ...[
                      const SizedBox(height: 4),
                      Text('Technician: $selectedTechnicianName'),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (isPendingReview) ...[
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
                onChanged: isSaving
                    ? null
                    : (value) {
                  if (value != null) {
                    setState(() {
                      selectedSeverity = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: noteController,
                maxLines: 3,
                enabled: !isSaving,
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
                      onPressed: isSaving ? null : rejectReport,
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isSaving ? null : acceptReport,
                      child: const Text('Accept'),
                    ),
                  ),
                ],
              ),
            ],
            if (status == 'accepted') ...[
              DropdownButtonFormField<int>(
                initialValue: selectedTechnicianId,
                decoration: const InputDecoration(
                  labelText: 'Assign technician',
                  border: OutlineInputBorder(),
                ),
                items: technicians
                    .map(
                      (tech) => DropdownMenuItem<int>(
                    value: tech['id'] as int,
                    child: Text(tech['name']?.toString() ?? ''),
                  ),
                )
                    .toList(),
                onChanged: isSaving
                    ? null
                    : (value) {
                  if (value != null) {
                    final chosen = technicians.firstWhere(
                          (t) => t['id'] == value,
                    );
                    setState(() {
                      selectedTechnicianId = value;
                      selectedTechnicianName =
                          chosen['name']?.toString() ?? '';
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isSaving ? null : assignTechnician,
                  child: Text(isSaving ? 'Saving...' : 'Assign technician'),
                ),
              ),
            ],
            if (status == 'assigned') ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: isSaving ? null : startRepairing,
                  child: const Text('Start repairing'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isSaving ? null : markAsFixed,
                  child: const Text('Mark as fixed'),
                ),
              ),
            ],
            if (status == 'repairing')
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isSaving ? null : markAsFixed,
                  child: const Text('Mark as fixed'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
