import 'package:sqflite/sqflite.dart';
import 'package:video_downloader/models/app_settings.dart';

class SettingsRepository {
  SettingsRepository(this._db);

  final Database _db;

  Future<AppSettings> load(AppSettings defaults) async {
    final rows = await _db.query(
      'settings',
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );
    if (rows.isEmpty) return defaults;
    final map = rows.first;
    return AppSettings(
      defaultSaveDir: map['default_save_dir']! as String,
      maxConcurrentDownloads: map['max_concurrent_downloads']! as int,
      defaultSubtitles: (map['default_subtitles']! as int) == 1,
      defaultThumbnail: (map['default_thumbnail']! as int) == 1,
      cookieFilePath: map['cookie_file_path'] as String?,
    );
  }

  Future<void> save(AppSettings settings) async {
    await _db.insert(
      'settings',
      {
        'id': 1,
        'default_save_dir': settings.defaultSaveDir,
        'max_concurrent_downloads': settings.maxConcurrentDownloads,
        'default_subtitles': settings.defaultSubtitles ? 1 : 0,
        'default_thumbnail': settings.defaultThumbnail ? 1 : 0,
        'cookie_file_path': settings.cookieFilePath,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
