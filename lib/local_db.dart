import 'dart:convert';
import 'dart:math';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class LocalDb {
  static Database? _db;

  static Future<Database> open() async {
    if(_db != null) return _db!;

    final folder = await getDatabasesPath();

    _db = await openDatabase(
      join(folder, 'tarcare.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
        create table drafts (
            id           text primary key,
            user_id      text not null,
            category_id  integer not null,
            severity     text not null,
            title        text not null,
            description  text not null,
            room_id      integer not null,
            location     text not null,
            photo_paths  text not null,
            created_at   text not null,
            last_error   text
          )
          '''
        );
        await db.execute('''
          create table cache (
            key       text primary key,
            json      text not null,
            saved_at  text not null
          )
          '''
        );
      }
    );
    return _db!;
  }

  static Future<void> saveDraft(Map<String, Object?> draft) async {
    final db = await open();
    await db.insert('drafts', draft, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<List<Map<String, Object?>>> drafts(String userId) async {
    final db = await open();
    return db.query(
      'drafts',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at',
    );
  }

  static Future<void> deleteDraft(String id) async {
    final db = await open();
    await db.delete('drafts', where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> setDraftError(String id, String? error) async {
    final db = await open();
    await db.update('drafts', {'last_error': error}, where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> saveCache(String key, Object data) async {
    final db = await open();
    await db.insert(
      'cache',
      {
        'key': key,
        'json': jsonEncode(data),
        'saved_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<CachedData?> readCache(String key) async {
    final db = await open();
    final rows = await db.query('cache', where: 'key = ?', whereArgs: [key]);
    if (rows.isEmpty) return null;
    return CachedData(
      jsonDecode(rows.first['json'] as String),
      DateTime.parse(rows.first['saved_at'] as String),
    );
  }

  static List<Map<String, dynamic>> asRows(dynamic data) {
    return (data as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }
}

class CachedData {
  CachedData(this.data, this.savedAt);

  final dynamic data;
  final DateTime savedAt;
}

String newDraftId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
      '${hex.substring(16, 20)}-${hex.substring(20)}';
}