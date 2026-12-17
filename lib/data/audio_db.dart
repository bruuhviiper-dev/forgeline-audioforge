import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'audio_job.dart';

class AudioDb {
  static Database? _db;

  static Future<Database> get db async {
    _db ??= await _open();
    return _db!;
  }

  static Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'audioforge.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, _) => db.execute('''
        CREATE TABLE jobs(
          id TEXT PRIMARY KEY,
          source_path TEXT NOT NULL,
          output_path TEXT,
          operation TEXT NOT NULL,
          output_format TEXT NOT NULL DEFAULT 'mp3',
          bitrate_kbps INTEGER,
          trim_start REAL,
          trim_end REAL,
          speed_factor REAL,
          created_at INTEGER NOT NULL,
          status TEXT NOT NULL DEFAULT 'pending',
          output_size_bytes INTEGER,
          source_size_bytes INTEGER
        )
      '''),
    );
  }

  static Future<void> insert(AudioJob job) async {
    final d = await db;
    await d.insert('jobs', job.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> update(AudioJob job) async {
    final d = await db;
    await d.update('jobs', job.toMap(),
        where: 'id = ?', whereArgs: [job.id]);
  }

  static Future<List<AudioJob>> recent({int limit = 50}) async {
    final d = await db;
    final rows =
        await d.query('jobs', orderBy: 'created_at DESC', limit: limit);
    return rows.map(AudioJob.fromMap).toList();
  }

  static Future<void> delete(String id) async {
    final d = await db;
    await d.delete('jobs', where: 'id = ?', whereArgs: [id]);
  }
}
