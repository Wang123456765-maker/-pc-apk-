import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:video_downloader/data/database.dart';
import 'package:video_downloader/data/task_repository.dart';
import 'package:video_downloader/models/download_task.dart';
import 'package:video_downloader/models/task_status.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('insert and list tasks', () async {
    final db = await openAppDatabase(inMemory: true);
    final repo = TaskRepository(db);
    final now = DateTime.utc(2026, 8, 2);
    await repo.upsert(DownloadTask(
      id: 't1',
      url: 'https://www.youtube.com/watch?v=abc',
      site: 'youtube',
      status: TaskStatus.queued,
      createdAt: now,
      updatedAt: now,
    ));
    final all = await repo.listAll();
    expect(all, hasLength(1));
    expect(all.first.status, TaskStatus.queued);
    await db.close();
  });

  test('upsert updates same id without duplicating', () async {
    final db = await openAppDatabase(inMemory: true);
    final repo = TaskRepository(db);
    final now = DateTime.utc(2026, 8, 2);
    final task = DownloadTask(
      id: 't1',
      url: 'https://www.youtube.com/watch?v=abc',
      site: 'youtube',
      status: TaskStatus.queued,
      createdAt: now,
      updatedAt: now,
    );
    await repo.upsert(task);
    await repo.upsert(task.copyWith(
      status: TaskStatus.downloading,
      updatedAt: now.add(const Duration(minutes: 1)),
    ));
    final all = await repo.listAll();
    expect(all, hasLength(1));
    expect(all.first.status, TaskStatus.downloading);
    await db.close();
  });

  test('getById returns task or null', () async {
    final db = await openAppDatabase(inMemory: true);
    final repo = TaskRepository(db);
    final now = DateTime.utc(2026, 8, 2);
    await repo.upsert(DownloadTask(
      id: 't1',
      url: 'https://www.youtube.com/watch?v=abc',
      site: 'youtube',
      status: TaskStatus.queued,
      createdAt: now,
      updatedAt: now,
    ));
    final found = await repo.getById('t1');
    expect(found, isNotNull);
    expect(found!.id, 't1');
    expect(await repo.getById('missing'), isNull);
    await db.close();
  });

  test('delete removes task', () async {
    final db = await openAppDatabase(inMemory: true);
    final repo = TaskRepository(db);
    final now = DateTime.utc(2026, 8, 2);
    await repo.upsert(DownloadTask(
      id: 't1',
      url: 'https://www.youtube.com/watch?v=abc',
      site: 'youtube',
      status: TaskStatus.queued,
      createdAt: now,
      updatedAt: now,
    ));
    await repo.delete('t1');
    expect(await repo.listAll(), isEmpty);
    expect(await repo.getById('t1'), isNull);
    await db.close();
  });
}
