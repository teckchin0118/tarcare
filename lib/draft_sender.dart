import 'dart:convert';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/local_db.dart';

class DraftSender {
  static bool _busy = false;

  static Future<bool> isOnline() async {
    final results = await Connectivity().checkConnectivity();
    return results.any((r) => r != ConnectivityResult.none);
  }

  static Future<Map<String, Object?>> saveDraft({
    required int categoryId,
    required String severity,
    required String title,
    required String description,
    required int roomId,
    required String location,
    required List<XFile> photos,
  }) async {
    final id = newDraftId();
    final appFolder = await getApplicationDocumentsDirectory();
    final paths = <String>[];

    for (var i = 0; i < photos.length; i++) {
      final file = File('${appFolder.path}/drafts/$id/$i.jpg');
      await file.create(recursive: true);
      await file.writeAsBytes(await photos[i].readAsBytes());
      paths.add(file.path);
    }

    final draft = <String, Object?>{
      'id': id,
      'user_id': supabase.auth.currentUser!.id,
      'category_id': categoryId,
      'severity': severity,
      'title': title,
      'description': description,
      'room_id': roomId,
      'location': location,
      'photo_paths': jsonEncode(paths),
      'created_at': DateTime.now().toIso8601String(),
      'last_error': null,
    };
    await LocalDb.saveDraft(draft);
    return draft;
  }

  static Future<Map<String, dynamic>> send(Map<String, Object?> draft) async {
    final userId = supabase.auth.currentUser!.id;
    final draftId = draft['id'] as String;
    final localPaths = List<String>.from(jsonDecode(draft['photo_paths'] as String));
    final uploaded = <String>[];

    for (var i = 0; i < localPaths.length; i++) {
      final file = File(localPaths[i]);
      if (!await file.exists()) continue;

      final path = '$userId/$draftId/$i.jpg';
      try {
        await supabase.storage.from('report-photos').uploadBinary(
          path,
          await file.readAsBytes(),
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
      } on StorageException catch (e) {
        final already = e.statusCode == '409' ||
            e.message.toLowerCase().contains('exists') ||
            e.message.toLowerCase().contains('duplicate');
        if (!already) rethrow;
      }
      uploaded.add(path);
    }

    final report = await supabase.rpc(
      'submit_report',
      params: {
        'p_category_id': draft['category_id'],
        'p_title': draft['title'],
        'p_description': draft['description'],
        'p_room_id': draft['room_id'],
        'p_photo_paths': uploaded,
        'p_client_draft_id': draftId,
      },
    );

    await discard(draftId);
    return Map<String, dynamic>.from(report);
  }

  static Future<void> discard(String draftId) async {
    await LocalDb.deleteDraft(draftId);
    final appFolder = await getApplicationDocumentsDirectory();
    final folder = Directory('${appFolder.path}/drafts/$draftId');
    if (await folder.exists()) {
      await folder.delete(recursive: true);
    }
  }

  static Future<int> sendAll() async {
    if (_busy || supabase.auth.currentUser == null) return 0;
    _busy = true;
    var sent = 0;
    try {
      final drafts = await LocalDb.drafts(supabase.auth.currentUser!.id);
      for (final draft in drafts) {
        try {
          await send(draft);
          sent++;
        } on PostgrestException catch (e) {
          await LocalDb.setDraftError(draft['id'] as String, e.message);
        } catch (e) {
          debugPrint('Send draft failed: $e');
          break;
        }
      }
    } finally {
      _busy = false;
    }
    return sent;
  }
}