import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

Future<Database> openAppDatabase({bool inMemory = false}) async {
  if (inMemory) {
    return databaseFactory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: _onCreate,
      ),
    );
  }
  final dir = await getDatabasesPath();
  final path = p.join(dir, 'video_downloader.db');
  return openDatabase(path, version: 1, onCreate: _onCreate);
}

Future<void> _onCreate(Database db, int version) async {
  await db.execute('''
    CREATE TABLE tasks (
      id TEXT PRIMARY KEY,
      url TEXT NOT NULL,
      title TEXT,
      site TEXT NOT NULL,
      status TEXT NOT NULL,
      progress REAL NOT NULL,
      speed TEXT,
      eta TEXT,
      selected_format TEXT NOT NULL,
      download_subtitles INTEGER NOT NULL,
      download_thumbnail INTEGER NOT NULL,
      save_path TEXT,
      error_message TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE settings (
      id INTEGER PRIMARY KEY CHECK (id = 1),
      default_save_dir TEXT NOT NULL,
      max_concurrent_downloads INTEGER NOT NULL,
      default_subtitles INTEGER NOT NULL,
      default_thumbnail INTEGER NOT NULL,
      cookie_file_path TEXT
    )
  ''');
}
