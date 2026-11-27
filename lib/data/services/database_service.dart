import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Manages SQLite database initialization across Windows and Android.
class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _openDatabase();
    return _db!;
  }

  Future<void> initialize() async {
    await database;
  }

  Future<Database> _openDatabase() async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final supportDir = await getApplicationSupportDirectory();
    final dbDir = Directory(p.join(supportDir.path, 'database'));
    if (!await dbDir.exists()) {
      await dbDir.create(recursive: true);
    }
    final dbPath = p.join(dbDir.path, 'personal_library.db');

    return openDatabase(
      dbPath,
      version: 2,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE items (
            id TEXT PRIMARY KEY,
            type TEXT NOT NULL,
            title TEXT NOT NULL,
            synopsis TEXT NOT NULL DEFAULT '',
            comment TEXT NOT NULL DEFAULT '',
            rating REAL NOT NULL DEFAULT 0.0,
            genres_json TEXT NOT NULL DEFAULT '[]',
            file_path TEXT,
            cover_path TEXT,
            is_adult INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE game_versions (
            id TEXT PRIMARY KEY,
            item_id TEXT NOT NULL,
            version_label TEXT NOT NULL,
            update_date TEXT NOT NULL,
            file_path TEXT,
            notes TEXT NOT NULL DEFAULT '',
            FOREIGN KEY (item_id) REFERENCES items(id) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE anime_parts (
            id TEXT PRIMARY KEY,
            item_id TEXT NOT NULL,
            part_title TEXT NOT NULL,
            part_number INTEGER NOT NULL,
            season TEXT NOT NULL,
            year INTEGER NOT NULL,
            folder_path TEXT,
            FOREIGN KEY (item_id) REFERENCES items(id) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE game_gallery (
            id TEXT PRIMARY KEY,
            item_id TEXT NOT NULL,
            image_path TEXT NOT NULL,
            sort_order INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (item_id) REFERENCES items(id) ON DELETE CASCADE
          )
        ''');

        await _createEpisodeProgressTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createEpisodeProgressTable(db);
        }
      },
    );
  }

  Future<void> _createEpisodeProgressTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS episode_progress (
        file_path TEXT PRIMARY KEY,
        item_id TEXT NOT NULL,
        position_seconds INTEGER NOT NULL DEFAULT 0,
        duration_seconds INTEGER NOT NULL DEFAULT 0,
        is_watched INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (item_id) REFERENCES items(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
