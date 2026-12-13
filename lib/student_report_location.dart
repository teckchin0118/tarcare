import 'package:flutter/material.dart';
import 'package:tarcare/app_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/student_report_sent.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tarcare/local_db.dart';
import 'package:tarcare/draft_sender.dart';

class StudentReportLocationPage extends StatefulWidget {
  const StudentReportLocationPage({
    super.key,
    required this.categoryId,
    required this.severity,
    required this.title,
    required this.description,
    required this.photos
  });

  final int categoryId;
  final String severity;
  final String title;
  final String description;
  final List<XFile> photos;

  @override
  State<StudentReportLocationPage> createState() => _StudentReportLocationPageState();
}

class _StudentReportLocationPageState extends State<StudentReportLocationPage> {

  List<Map<String,dynamic>> rooms = [];
  String? selectedBlock;
  String? selectedLevel;
  Map<String,dynamic>? selectedRoom;
  Map<String,dynamic>? similarReport;
  bool loading = true;
  bool submitting = false;
  String? errorText;

  @override
  void initState() {
    super.initState();
    loadRooms();
  }

  List<String> get blocks {
    return rooms.map((r) => r['block'] as String).toSet().toList();
  }
  
  bool isBlank(dynamic value) {
    return value == null || value.toString().trim().isEmpty;
  }

  List<String> get levels {
    return rooms
        .where((r) => r['block'] == selectedBlock && !isBlank(r['level']))
        .map((r) => r['level'] as String)
        .toSet()
        .toList();
  }

  List<Map<String,dynamic>> get roomsInLevel {
    return rooms
        .where((r) => r['block'] == selectedBlock && r['level'] == selectedLevel && !isBlank(r['room']))
        .toList();
  }
  
  bool get showLevel => selectedBlock == null || levels.isNotEmpty;
  
  bool get showRoom => showLevel && (selectedLevel == null || roomsInLevel.isNotEmpty);
  
  String locationText(Map<String,dynamic> row) {
    return [row['block'], row['level'], row['room']].where((part) => !isBlank(part)).join(', ');
  }
  
  void pickRoom(Map<String,dynamic> row) {
    setState(() {
      selectedRoom = row;
    });
    checkSimilar(row['id']);
  }

  Future<void> loadRooms() async {
    try {
      final rows = await supabase
          .from('rooms')
          .select()
          .order('block')
          .order('level')
          .order('room');
      await LocalDb.saveCache('rooms', rows);
      if (!mounted) return;
      setState(() {
        rooms = rows;
        loading = false;
      });
    } catch (e) {
      final cached = await LocalDb.readCache('rooms');
      if (!mounted) return;
      setState(() {
        if (cached != null) {
          rooms = LocalDb.asRows(cached.data);
        } else {
          errorText = 'Cannot load locations. Check your internet.';
        }
        loading = false;
      });
    }
  }

  Future<void> checkSimilar(int roomId) async {
    setState(() {
      similarReport = null;
    });
    try {
      final rows = await supabase
          .from('reports')
          .select('code, title')
          .eq('room_id', roomId)
          .not('status', 'in', '(fixed,rejected)')
          .order('created_at',ascending: false)
          .limit(1);
      if(!mounted) return;
      setState(() {
        similarReport = rows.isEmpty ? null : rows.first;
      });
    } catch (e) {
       debugPrint('checkSimilar failed: $e');
    }
  }

  Future<int> uploadPhotos(String reportId) async {
    var failed = 0;
    for(var i = 0; i < widget.photos.length; i ++) {
      try {
        final bytes = await widget.photos[i].readAsBytes();
        final path = '$reportId/${DateTime.now().millisecondsSinceEpoch}_$i.jpg';

        await supabase.storage.from('report-photos').uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg')
        );

        await supabase.from('report_photos').insert({
          'report_id': reportId,
          'kind': 'report',
          'storage_path': path
        });
      } catch (e) {
        debugPrint('Upload photo $i failed: $e');
        failed++;
      }
    }
    return failed;
  }

  Future<void> submit() async {
    if (selectedRoom == null) {
      setState(() {
        errorText = 'Please choose the block, level and room';
      });
      return;
    }

    setState(() {
      submitting = true;
      errorText = null;
    });

    Map<String, Object?>? draft;
    try {
      draft = await DraftSender.saveDraft(
        categoryId: widget.categoryId,
        severity: widget.severity,
        title: widget.title,
        description: widget.description,
        roomId: selectedRoom!['id'],
        location: locationText(selectedRoom!),
        photos: widget.photos,
      );

      if (!await DraftSender.isOnline()) {
        showDraftSaved();
        return;
      }

      final report = await DraftSender.send(draft);

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => StudentReportSentPage(
            reportId: report['id'],
            code: report['code'],
            title: widget.title,
            severity: widget.severity,
            location: locationText(selectedRoom!),
          ),
        ),
            (route) => route.isFirst,
      );
    } on PostgrestException catch (e) {
      if (draft != null) await DraftSender.discard(draft['id'] as String);
      setState(() {
        errorText = e.message;
      });
    } catch (e) {
      if (draft == null) {
        setState(() {
          errorText = 'Cannot save the report on this phone. Please try again.';
        });
      } else {
        showDraftSaved();
      }
    } finally {
      if (mounted) {
        setState(() {
          submitting = false;
        });
      }
    }
  }

  void showDraftSaved() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Draft saved, not sent yet. It will send when you're back online."),
      ),
    );
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: .start,
          children: [
            Text('Where is it?'),
            Text('Step 2 of 2', style: TextStyle(fontSize: 12, color: AppColors.muted))
          ],
        ),
        bottom: const StepBar(step: 2, total: 2),
      ),
      body: loading ? const Center(
          child: CircularProgressIndicator()
      ) : SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              const Text(
                'Pick from the list. Your report goes straight to Facilities with this location.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Block'),
                  menuMaxHeight: 300,
                  items: blocks.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedBlock = value;
                      selectedLevel = null;
                      selectedRoom = null;
                      similarReport = null;
                    });
                    if(levels.isEmpty) {
                      pickRoom(rooms.firstWhere((r) => r['block'] == value));
                    }
                  }
              ),
              if(showLevel) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                    key: ValueKey('level-$selectedBlock'),
                    decoration: const InputDecoration(labelText: 'Level'),
                    items: levels.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
                    onChanged: selectedBlock == null ? null : (value) {
                      setState(() {
                        selectedLevel = value;
                        selectedRoom = null;
                        similarReport = null;
                      });
                      if(roomsInLevel.isEmpty) {
                        pickRoom(rooms.firstWhere((r) => r['block'] == selectedBlock && r['level'] == value));
                      }
                    }
                )
              ],
              if(showRoom) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                    key: ValueKey('room-$selectedBlock-$selectedLevel'),
                    decoration: const InputDecoration(labelText: 'Room'),
                    items: roomsInLevel.map((r) => DropdownMenuItem(
                        value: r['id'] as int,
                        child: Text(r['room'])
                    )).toList(),
                    onChanged: selectedLevel == null ? null : (value) {
                      pickRoom(rooms.firstWhere((r) => r['id'] == value));
                    }
                )
              ],
              if(similarReport != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                    borderRadius: BorderRadius.circular(14)
                  ),
                  child: Row(
                    crossAxisAlignment: .start,
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: AppColors.primary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'There is already an open report in this room: '
                          '"${similarReport!['title']}" (${similarReport!['code']}). '
                          'Check it is not the same problem before sending.',
                          style: const TextStyle(fontSize: 13, color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                )
              ],
              const SizedBox(height: 24),
              if(errorText != null)
                Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    errorText!,
                    style: const TextStyle(color: AppColors.critical),
                  ),
                ),
              FilledButton(
                  onPressed: submitting ? null : submit,
                  child: submitting ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ) : const Text('Submit report')
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text('Back')
              )
            ],
          ),
        ),
      )
    );
  }
}
