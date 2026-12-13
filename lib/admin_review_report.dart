import 'package:flutter/material.dart';
import 'package:tarcare/app_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';
import 'package:tarcare/chat_page.dart';
import 'package:tarcare/local_db.dart';
import 'package:tarcare/offline_banner.dart';

class AdminReviewReportPage extends StatefulWidget {
  const AdminReviewReportPage({super.key, required this.reportId});

  final String reportId;

  @override
  State<AdminReviewReportPage> createState() => _AdminReviewReportPageState();
}

class _AdminReviewReportPageState extends State<AdminReviewReportPage> {

  Map<String, dynamic>? report;
  List<Map<String, dynamic>> technicians = [];
  Map<int,int> jobCount = {};
  List<Map<String, dynamic>> photos = [];
  List<Map<String, dynamic>> history = [];
  Map<String, dynamic>? rating;
  int studentReportCount = 0;
  int? verifiedPercent;
  DateTime? offlineSince;

  bool loading = true;
  bool saving = false;
  String? errorText;

  String severity = 'low';
  int? technicianId;
  final noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadReport();
  }

  @override
  void dispose() {
    noteController.dispose();
    super.dispose();
  }

  Future<void> loadReport() async {
    final cacheKey = 'admin_report_${widget.reportId}';
    try {
      final row = await supabase
          .from('reports')
          .select('*, rooms(block, level, room), categories(name, icon), technicians(id, name, phone, specialty), profiles(full_name, student_id)')
          .eq('id', widget.reportId)
          .single();

      final techs = await supabase
          .from('technicians')
          .select('id, name, phone, specialty')
          .eq('active', true)
          .order('name');

      final busy = await supabase
          .from('reports')
          .select('technician_id')
          .inFilter('status', ['assigned', 'repairing']);

      final counts = <int, int>{};
      for (final b in busy) {
        final id = b['technician_id'];
        if (id == null) continue;
        counts[id] = (counts[id] ?? 0) + 1;
      }

      final pics = await supabase
          .from('report_photos')
          .select('id, kind, storage_path')
          .eq('report_id', widget.reportId)
          .order('created_at');

      final steps = await supabase
          .from('status_history')
          .select('status, note, created_at')
          .eq('report_id', widget.reportId)
          .order('created_at');

      final myRating = await supabase
          .from('ratings')
          .select('stars, comment')
          .eq('report_id', widget.reportId)
          .maybeSingle();

      final studentReports = await supabase
          .from('reports')
          .select('status')
          .eq('student_id', row['student_id']);

      final approved = studentReports
          .where((s) => s['status'] != 'submitted' && s['status'] != 'rejected')
          .length;
      final rejected = studentReports.where((s) => s['status'] == 'rejected').length;
      final decided = approved + rejected;

      final data = <String, dynamic>{
        'report': row,
        'technicians': techs,
        'jobCount': counts.map((k, v) => MapEntry('$k', v)),
        'photos': pics,
        'history': steps,
        'rating': myRating,
        'studentReportCount': studentReports.length,
        'verifiedPercent': decided == 0 ? null : (approved * 100 / decided).round(),
      };
      await LocalDb.saveCache(cacheKey, data);

      if (!mounted) return;
      offlineSince = null;
      applyData(data);
    } catch (e) {
      final cached = await LocalDb.readCache(cacheKey);
      if (!mounted) return;
      if (cached != null) {
        offlineSince = cached.savedAt;
        applyData(Map<String, dynamic>.from(cached.data));
      } else {
        setState(() {
          errorText = 'Cannot load this report. Please try again.';
          loading = false;
        });
      }
    }
  }

  void applyData(Map<String, dynamic> data) {
    final row = Map<String, dynamic>.from(data['report']);
    setState(() {
      report = row;
      technicians = LocalDb.asRows(data['technicians']);
      jobCount = Map<String, dynamic>.from(data['jobCount'])
          .map((k, v) => MapEntry(int.parse(k), v as int));
      photos = LocalDb.asRows(data['photos']);
      history = LocalDb.asRows(data['history']);
      rating = data['rating'] == null ? null : Map<String, dynamic>.from(data['rating']);
      studentReportCount = data['studentReportCount'] as int;
      verifiedPercent = data['verifiedPercent'] as int?;
      severity = row['severity'];
      technicianId = row['technician_id'];
      loading = false;
      errorText = null;
    });
  }

  void showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Map<String, dynamic> withNote(Map<String, dynamic> changes) {
    final note = noteController.text.trim();
    if (note.isNotEmpty) {
      changes['admin_note'] = note;
    }
    return changes;
  }

  Future<bool> updateReport(Map<String, dynamic> changes) async {
    try {
      await supabase.from('reports').update(changes).eq('id', widget.reportId);
      return true;
    } on PostgrestException catch (e) {
      showMessage(e.message);
      return false;
    } catch (e) {
      showMessage('Update failed. Check your internet.');
      return false;
    }
  }

  Future<void> runAction(Future<bool> Function() action, String doneMessage) async {
    setState(() {
      saving = true;
    });
    final ok = await action();
    if (!mounted) return;
    if (ok) {
      noteController.clear();
      showMessage(doneMessage);
    }
    await loadReport();
    if (mounted) {
      setState(() {
        saving = false;
      });
    }
  }

  Future<void> approve() async {
    final assignNow = technicianId != null;
    await runAction(() async {
      final reviewed = await updateReport(withNote({
        'status': 'reviewed',
        'severity': severity,
      }));
      if (!reviewed || !assignNow) return reviewed;
      return updateReport({'status': 'assigned', 'technician_id': technicianId});
    }, assignNow ? 'Approved and assigned' : 'Approved');
  }

  Future<void> reject() async {
    if (noteController.text.trim().isEmpty) {
      showMessage('Write the reason in "Note to student" before rejecting.');
      return;
    }
    await runAction(
          () => updateReport(withNote({'status': 'rejected'})),
      'Report rejected. The student has been told why.',
    );
  }

  Future<void> assign() async {
    if (technicianId == null) {
      showMessage('Choose a technician first.');
      return;
    }
    await runAction(
          () => updateReport(withNote({'status': 'assigned', 'technician_id': technicianId})),
      'Technician assigned',
    );
  }

  Future<void> reopenRepair() async {
    if (noteController.text.trim().isEmpty) {
      showMessage('Write why the repair is reopened, so the student knows.');
      return;
    }
    final reason = noteController.text.trim();
    await runAction(() async {
      final ok = await updateReport(withNote({'status': 'assigned'}));
      if (!ok) return false;
      try {
        await supabase.from('messages').insert({
          'report_id': widget.reportId,
          'body': 'Repair reopened: $reason',
        });
      } catch (_) {}
      return true;
    }, 'Repair reopened. Upload a new proof photo when it is fixed.');
  }

  Future<void> markFixed() async {
    await runAction(
          () => updateReport(withNote({'status': 'fixed'})),
      'Marked as fixed. The student will be asked to confirm.',
    );
  }

  Future<void> addProofPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Take photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (file == null) return;

    setState(() {
      saving = true;
    });
    try {
      final bytes = await file.readAsBytes();
      final path = 'proof/${widget.reportId}/${DateTime.now().millisecondsSinceEpoch}.jpg';
      await supabase.storage.from('report-photos').uploadBinary(
        path,
        bytes,
        fileOptions: const FileOptions(contentType: 'image/jpeg'),
      );
      await supabase.from('report_photos').insert({
        'report_id': widget.reportId,
        'kind': 'proof',
        'storage_path': path,
      });
      await loadReport();
    } on StorageException catch (e) {
      showMessage('Photo upload failed: ${e.message}');
    } catch (e) {
      showMessage('Photo upload failed. Check your internet.');
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  Future<void> removeProofPhoto(Map<String, dynamic> p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this photo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove', style: TextStyle(color: AppColors.critical)),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() {
      saving = true;
    });
    try {
      await supabase.from('report_photos').delete().eq('id', p['id']);
      try {
        await supabase.storage.from('report-photos').remove([p['storage_path']]);
      } catch (_) {}
      await loadReport();
    } catch (e) {
      showMessage('Cannot remove photo. Check your internet.');
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  void openChat() {
    final r = report!;
    final String name = r['profiles']?['full_name'] ?? 'Student';
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatPage(
          reportId: widget.reportId,
          title: name,
          subtitle: '${r['code']} ${r['title']}',
          avatarText: initials(name),
        ),
      ),
    );
  }

  String photoUrl(String path) {
    return supabase.storage.from('report-photos').getPublicUrl(path);
  }

  List<Map<String, dynamic>> photosOf(String kind) {
    return photos.where((p) => p['kind'] == kind).toList();
  }

  Widget photoThumb(Map<String, dynamic> p) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        photoUrl(p['storage_path']),
        width: 90,
        height: 90,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => Container(
          width: 90,
          height: 90,
          color: Colors.grey.shade200,
          child: Icon(Icons.broken_image, color: context.faint),
        ),
      ),
    );
  }

  Widget removablePhoto(Map<String, dynamic> p) {
    return Stack(
      children: [
        photoThumb(p),
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: saving ? null : () => removeProofPhoto(p),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 16, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
    );
  }

  Widget infoCard(Map<String, dynamic> r) {
    final String description = r['description'] ?? '';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CategoryTile(icon: r['categories']?['icon'], size: 44),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    r['categories']?['name'] ?? '',
                    style: TextStyle(color: context.faint, fontWeight: FontWeight.w600),
                  ),
                ),
                SeverityPill(severity: r['severity']),
              ],
            ),
            const SizedBox(height: 12),
            Text(r['title'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            StatusDot(status: r['status']),
            const SizedBox(height: 4),
            Text(
              r['rooms'] == null ? '' : formatLocation(r['rooms']),
              style: TextStyle(color: context.faint),
            ),
            Text(
              'Reported ${formatTime(r['created_at'])}',
              style: TextStyle(fontSize: 12, color: context.faint),
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(description),
            ],
            if (photosOf('report').isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: photosOf('report').map(photoThumb).toList()),
            ],
          ],
        ),
      ),
    );
  }

  Widget studentCard(Map<String, dynamic> r) {
    final String name = r['profiles']?['full_name'] ?? 'Student';
    final String studentId = r['profiles']?['student_id'] ?? '';
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: context.soft,
          child: Text(
            initials(name),
            style: TextStyle(color: context.accent, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(name),
        subtitle: Text(
          [
            studentId,
            '$studentReportCount report${studentReportCount == 1 ? '' : 's'}',
            if (verifiedPercent != null) '$verifiedPercent% verified',
          ].where((s) => s.isNotEmpty).join('  ·  '),
        ),
        trailing: IconButton(
          tooltip: 'Chat with student',
          icon: const Icon(Icons.chat_outlined),
          onPressed: openChat,
        ),
      ),
    );
  }

  String techTitle(Map<String, dynamic> t) {
    final String specialty = (t['specialty'] ?? '').toString();
    return specialty.isEmpty ? t['name'] : '${t['name']}, $specialty';
  }

  Widget availability(int techId) {
    final jobs = jobCount[techId] ?? 0;
    final free = jobs == 0;
    return Text(
      free ? 'Available' : '$jobs job${jobs == 1 ? '' : 's'}',
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: free ? AppColors.low : AppColors.high,
      ),
    );
  }

  Widget technicianDropdown() {
    return DropdownButtonFormField<int>(
      key: ValueKey('tech-${report?['status']}'),
      initialValue: technicianId,
      decoration: const InputDecoration(
        labelText: 'Assign technician',
      ),
      isExpanded: true,
      items: technicians.map((t) => DropdownMenuItem<int>(
        value: t['id'] as int,
        child: Row(
          children: [
            CircleAvatar(
              radius: 14,
              child: Text(initials(t['name']), style: const TextStyle(fontSize: 11)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(techTitle(t), overflow: TextOverflow.ellipsis),
            ),
            availability(t['id'] as int),
          ],
        ),
      )).toList(),
      onChanged: saving ? null : (value) => setState(() => technicianId = value),
    );
  }

  Widget noteField(String label) {
    return TextField(
      controller: noteController,
      enabled: !saving,
      maxLines: 3,
      decoration: InputDecoration(
        labelText: label,
        alignLabelWithHint: true,
      ),
    );
  }

  Widget mainButton(String text, VoidCallback? onPressed) {
    return FilledButton(
      onPressed: saving ? null : onPressed,
      child: saving
          ? const SizedBox(
        height: 20,
        width: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      )
          : Text(text),
    );
  }

  List<Widget> actionSection(Map<String, dynamic> r) {
    switch (r['status']) {
      case 'submitted':
        return [
          sectionTitle('Severity'),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: context.track,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                for (final s in ['low', 'medium', 'high', 'critical'])
                  Expanded(
                    child: GestureDetector(
                      onTap: saving ? null : () => setState(() => severity = s),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: severity == s ? context.surface : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          severityLabel(s),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: severity == s ? severityColor(s) : context.faint,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Set by category. Change it if the student\'s report is more or less urgent.',
            style: TextStyle(fontSize: 12, color: context.faint),
          ),
          sectionTitle('Technician (optional)'),
          technicianDropdown(),
          const SizedBox(height: 16),
          noteField('Note to student (required to reject)'),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.critical),
                  onPressed: saving ? null : reject,
                  child: const Text('Reject'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: mainButton(
                  technicianId == null ? 'Approve' : 'Approve and assign',
                  approve,
                ),
              ),
            ],
          ),
        ];

      case 'reviewed':
        return [
          sectionTitle('Assign a technician'),
          technicianDropdown(),
          const SizedBox(height: 16),
          noteField('Note to student (optional)'),
          const SizedBox(height: 16),
          mainButton('Assign technician', assign),
        ];

      case 'assigned':

      case 'repairing':
        final proofs = photosOf('proof');
        return [
          if (report?['still_broken_at'] != null) ...[
            const SizedBox(height: 16),
            Card(
              margin: EdgeInsets.zero,
              color: AppColors.critical.withValues(alpha: 0.08),
              child: const ListTile(
                leading: Icon(Icons.report_problem_outlined, color: AppColors.critical),
                title: Text('Reopened by the student: still broken'),
                subtitle: Text('Read their message in the chat, fix it, then upload a new proof photo.'),
              ),
            ),
          ],
          sectionTitle('Proof photo (required for Fixed)'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...proofs.map(removablePhoto),
              InkWell(
                onTap: saving ? null : addProofPhoto,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    border: Border.all(color: context.faint),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_a_photo),
                      SizedBox(height: 4),
                      Text('Add photo', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          noteField('Note to student (optional)'),
          const SizedBox(height: 16),
          mainButton(
            proofs.isEmpty ? 'Add a proof photo first' : 'Mark as fixed',
            proofs.isEmpty ? null : markFixed,
          ),
        ];

      case 'fixed':
        final fixedProofs = photosOf('proof');
        return [
          if (fixedProofs.isNotEmpty) ...[
            sectionTitle('Proof photo'),
            Wrap(spacing: 8, runSpacing: 8, children: fixedProofs.map(photoThumb).toList()),
          ],
          sectionTitle('Student confirmation'),
          if (rating == null) ...[
            Text(
              'Waiting for the student to confirm the fix. '
                  'If they say it is still broken, the report goes back to Assigned by itself.',
              style: TextStyle(color: context.faint),
            ),
            const SizedBox(height: 16),
            noteField('Note to student:'),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: saving ? null : reopenRepair,
              icon: const Icon(Icons.replay),
              label: const Text('Reopen repair'),
            ),
          ] else
            ratingView(),
        ];

      case 'rejected':
        return [
          const SizedBox(height: 16),
          Card(
            color: AppColors.critical.withValues(alpha: 0.08),
            child: ListTile(
              leading: Icon(Icons.block, color: AppColors.critical),
              title: const Text('Not accepted'),
              subtitle: Text(r['admin_note'] ?? ''),
            ),
          ),
        ];

      default:
        return [];
    }
  }

  Widget ratingView() {
    final stars = rating!['stars'] as int;
    final String comment = (rating!['comment'] ?? '').toString();

    var tags = <String>[];
    var words = comment;
    final match = RegExp(r'^\[(.*?)\]\s*(.*)$', dotAll: true).firstMatch(comment);
    if (match != null) {
      tags = match.group(1)!.split(', ').where((t) => t.isNotEmpty).toList();
      words = match.group(2)!;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 1; i <= 5; i++)
              Icon(
                i <= stars ? Icons.star : Icons.star_border,
                color: AppColors.points,
              ),
            const SizedBox(width: 8),
            Text('$stars / 5', style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        if (tags.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final t in tags)
                Chip(
                  label: Text(t, style: const TextStyle(fontSize: 12)),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ],
        if (words.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('"$words"'),
        ],
      ],
    );
  }

  Widget offlineLockedCard() {
    return Card(
      margin: const EdgeInsets.only(top: 16),
      color: context.track,
      child: const ListTile(
        leading: Icon(Icons.lock_outline),
        title: Text('Changes need internet'),
        subtitle: Text('You can read this report offline. Approve, assign and update '
            'again when you are back online.'),
      ),
    );
  }

  Widget historySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('History'),
        for (final h in history)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.circle, size: 10, color: statusColor(h['status'])),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    [
                      statusLabel(h['status']),
                      formatTime(h['created_at']),
                      if ((h['note'] ?? '').toString().isNotEmpty) '"${h['note']}"',
                    ].join('  ·  '),
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = report;

    return Scaffold(
      appBar: AppBar(
        title: Text(r == null ? 'Review report' : 'Review ${r['code']}'),
        actions: [
          if (r != null)
            IconButton(
              tooltip: 'Chat with student',
              icon: const Icon(Icons.chat_outlined),
              onPressed: openChat,
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
          onRefresh: loadReport,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if (offlineSince != null) OfflineBanner(savedAt: offlineSince!),
              if (errorText != null)
                Text(errorText!, style: const TextStyle(color: AppColors.critical)),
              if (r != null) ...[
                infoCard(r),
                studentCard(r),
                if (r['technicians'] != null)
                  Card(
                    child: ListTile(
                      leading: CircleAvatar(child: Text(initials(r['technicians']['name']))),
                      title: Text(techTitle(r['technicians'])),
                      subtitle: Text(r['technicians']['phone'] ?? 'Technician'),
                      trailing: availability(r['technicians']['id'] as int),
                    ),
                  ),
                if (offlineSince == null)
                  ...actionSection(r)
                else
                  offlineLockedCard(),
                historySection(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
