import 'package:sqflite/sqflite.dart';
import 'package:video_downloader/models/download_task.dart';
import 'package:video_downloader/models/task_status.dart';

class TaskRepository {
  TaskRepository(this._db);

  final Database _db;

  Future<void> upsert(DownloadTask task) async {
    await _db.insert(
      'tasks',
      _toMap(task),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<DownloadTask>> listAll() async {
    final rows = await _db.query(
      'tasks',
      orderBy: 'updated_at DESC',
    );
    return rows.map(_fromMap).toList();
  }

  Future<DownloadTask?> getById(String id) async {
    final rows = await _db.query(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _fromMap(rows.first);
  }

  Future<void> delete(String id) async {
    await _db.delete(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Map<String, Object?> _toMap(DownloadTask task) {
    return {
      'id': task.id,
      'url': task.url,
      'title': task.title,
      'site': task.site,
      'status': task.status.name,
      'progress': task.progress,
      'speed': task.speed,
      'eta': task.eta,
      'selected_format': task.selectedFormat,
      'download_subtitles': task.downloadSubtitles ? 1 : 0,
      'download_thumbnail': task.downloadThumbnail ? 1 : 0,
      'save_path': task.savePath,
      'error_message': task.errorMessage,
      'created_at': task.createdAt.toIso8601String(),
      'updated_at': task.updatedAt.toIso8601String(),
    };
  }

  DownloadTask _fromMap(Map<String, Object?> map) {
    return DownloadTask(
      id: map['id']! as String,
      url: map['url']! as String,
      title: map['title'] as String?,
      site: map['site']! as String,
      status: TaskStatusX.fromStorage(map['status']! as String),
      progress: (map['progress']! as num).toDouble(),
      speed: map['speed'] as String?,
      eta: map['eta'] as String?,
      selectedFormat: map['selected_format']! as String,
      downloadSubtitles: (map['download_subtitles']! as int) == 1,
      downloadThumbnail: (map['download_thumbnail']! as int) == 1,
      savePath: map['save_path'] as String?,
      errorMessage: map['error_message'] as String?,
      createdAt: DateTime.parse(map['created_at']! as String),
      updatedAt: DateTime.parse(map['updated_at']! as String),
    );
  }
}
