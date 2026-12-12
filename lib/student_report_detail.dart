import 'package:flutter/material.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';
import 'package:tarcare/student_chat.dart';
import 'package:tarcare/student_confirm_fix.dart';

class StudentReportDetailPage extends StatefulWidget {
  const StudentReportDetailPage({super.key, required this.reportId});

  final String reportId;

  @override
  State<StudentReportDetailPage> createState() => _StudentReportDetailPageState();
}

class _StudentReportDetailPageState extends State<StudentReportDetailPage> {

  Map<String,dynamic>? report;
  List<Map<String,dynamic>> history = [];
  List<Map<String,dynamic>> photos = [];
  Map<String,dynamic>? rating;
  bool loading = true;
  String? errorText;

  @override
  void initState() {
    super.initState();
    loadReport();
  }

  Future<void> loadReport() async {
    try {
      final row = await supabase
          .from('reports')
          .select('*, rooms(block, level, room), categories(name), technicians(name, phone, specialty)')
          .eq('id', widget.reportId)
          .single();

      final steps = await supabase
          .from('status_history')
          .select('status, note, created_at')
          .eq('report_id', widget.reportId)
          .order('created_at');

      final pics = await supabase
          .from('report_photos')
          .select('kind, storage_path')
          .eq('report_id', widget.reportId)
          .order('created_at');

      final myRating = await supabase
          .from('ratings')
          .select('stars, comment')
          .eq('report_id', widget.reportId)
          .maybeSingle();

      if(!mounted) return;
      setState(() {
        report = row;
        history = steps;
        photos = pics;
        rating = myRating;
        loading = false;
        errorText = null;
      });
    } catch (e) {
      if(!mounted) return;
      setState(() {
        errorText = 'Cannot load this report. Please try again.';
        loading = false;
      });
    }
  }

  List<String> stepsFor(Map<String,dynamic> r) {
    if(r['status'] == 'rejected') {
      return const ['submitted', 'rejected'];
    }
    return statusSteps;
  }

  Map<String,dynamic>? historyFor(String status) {
    Map<String,dynamic>? found;
    for(final h in history) {
      if(h['status'] == status) {
        found = h;
      }
    }
    return found;
  }

  Future<void> openConfirm(Map<String, dynamic> r) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentConfirmFixPage(report: r, photos: photos),
      ),
    );
    loadReport();
  }

  String stepTitle(String status) {
    switch (status) {
      case 'submitted':
        return 'Submitted';
      case 'reviewed':
        return 'Reviewed by admin';
      case 'assigned':
        return 'Technician assigned';
      case 'repairing':
        return 'Repairing';
      case 'rejected':
        return 'Not accepted';
      default:
        return 'Fixed';
    }
  }

  Widget infoCard(Map<String,dynamic> r) {
    final String description = r['description'] ?? '';
    return Card(
      child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Row(
                children: [
                  Text(
                    severityLabel(r['severity']),
                    style: TextStyle(
                      color: severityColor(r['severity']),
                      fontWeight: .bold
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    r['categories']?['name'] ?? '',
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const Spacer(),
                  Text(
                    statusLabel(r['status']),
                    style: TextStyle(
                      color: statusColor(r['status']),
                      fontWeight: .w600
                    ),
                  )
                ],
              ),
              const SizedBox(height: 8),
              Text(
                r['title'],
                style: const TextStyle(fontSize: 18, fontWeight: .bold),
              ),
              const SizedBox(height: 4),
              Text(
                r['rooms'] == null ? '' : formatLocation(r['rooms']),
                style: const TextStyle(color: Colors.grey),
              ),
              if(description.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(description)
              ]
            ],
          ),
      ),
    );
  }

  Widget technicianCard(Map<String,dynamic> t) {
    final String name = t['name'];
    final String specialty = (t['specialty'] ?? '').toString();
    final String role = specialty.isEmpty
        ? 'Technician, Facilities Dept.'
        : '$specialty technician, Facilities Dept.';
    return Card(
      child: ListTile(
        leading: CircleAvatar(child: Text(initials(name))),
        title: Text(name),
        subtitle: Text(t['phone'] == null ? role : '$role\n${t['phone']}'),
        isThreeLine: t['phone'] != null,
      ),
    );
  }

  String photoUrl(String path) {
    return supabase.storage.from('report-photos').getPublicUrl(path);
  }

  Widget photoSection() {
    return Column(
      crossAxisAlignment: .start,
      children: [
        const Text(
            'Photos',
          style: TextStyle(fontSize: 18, fontWeight: .bold),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 100,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for(final p in photos)
                Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: .circular(8),
                          child: Image.network(
                            photoUrl(p['storage_path']),
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Text(
                          p['kind'] == 'proof' ? 'After' : 'Before',
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        )
                      ],
                    ),
                )
            ],
          ),
        )
      ],
    );
  }

  Widget timelineStep(String status, bool isLast, Map<String,dynamic> r) {
    final entry = historyFor(status);
    final done = entry != null;
    final rejected = status == 'rejected';
    final Color doneColor = rejected ? Colors.red.shade700 : Colors.green;

    final lines = <String>[];
    if(entry != null) {
      lines.add(formatTime(entry['created_at']));
      if(status == 'assigned' && r['technicians'] != null) {
        lines.add(r['technicians']['name']);
      }
      if((entry['note'] ?? '').toString().isNotEmpty) {
        lines.add(entry['note']);
      }
      if (status == 'fixed') {
        lines.add(rating == null
            ? 'Waiting for confirmation'
            : 'Confirmed, ${rating!['stars']} stars');
      }
    }

    return Row(
      crossAxisAlignment: .start,
      children: [
        Column(
          children: [
            Icon(
              rejected ? Icons.cancel : (done ? Icons.check_circle : Icons.radio_button_unchecked),
              color: done ? doneColor : Colors.grey,
              size: 22,
            ),
            if(!isLast)
              Container(
                width: 2,
                height: 40,
                color: done ? doneColor : Colors.grey.shade300,
              )
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Text(
                stepTitle(status),
                style: TextStyle(
                  fontWeight: .w600,
                    color: rejected ? Colors.red.shade700 : (done ? Colors.black : Colors.grey)
                ),
              ),
              ...lines.map(
                  (line) => Text(
                    line,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  )
              )
            ],
          ),
        )
      ],
    );
  }

  @override
  Widget build(BuildContext context) {

    final r = report;

    return Scaffold(
      appBar: AppBar(title: Text(r == null ? 'Report' : r['code'])),
      body: loading ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
          onRefresh: loadReport,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if(errorText != null)
                Text(errorText!, style: const TextStyle(color: Colors.red)),
              if(r != null) ...[
                infoCard(r),
                if (r['status'] == 'fixed' &&
                    r['student_id'] == supabase.auth.currentUser!.id &&
                    rating == null) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: Colors.green.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: .stretch,
                        children: [
                          const Text(
                            'This report is fixed. Is it really fixed?',
                            style: TextStyle(fontWeight: .bold),
                          ),
                          const SizedBox(height: 4),
                          const Text('Confirm and rate the repair to collect +10 points.'),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () => openConfirm(r),
                            child: const Text('Confirm fix'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if(r['technicians'] != null) ...[
                  const SizedBox(height: 12),
                  technicianCard(r['technicians'])
                ],
                if (r['student_id'] == supabase.auth.currentUser!.id) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: ListTile(
                      leading: const CircleAvatar(child: Text('FM')),
                      title: const Text('Facilities Maintenance'),
                      subtitle: const Text('Chat about this report'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => StudentChatPage(
                              reportId: widget.reportId,
                              code: r['code'],
                              title: r['title'],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                if(photos.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  photoSection()
                ],
                const SizedBox(height: 24),
                const Text(
                  'Report status',
                  style: TextStyle(fontSize: 18, fontWeight: .bold),
                ),
                const SizedBox(height: 12),
                for(var i = 0; i < stepsFor(r).length; i ++)
                  timelineStep(stepsFor(r)[i], i == stepsFor(r).length - 1, r),
                const SizedBox(height: 12),
                const Text(
                  'You will get an alert each time the status changes.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                )
              ]
            ]
          )
      )
    );
  }
}
