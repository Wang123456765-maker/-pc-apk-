import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:video_downloader/data/database.dart';
import 'package:video_downloader/data/settings_repository.dart';
import 'package:video_downloader/models/app_settings.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('save then load returns persisted settings', () async {
    final db = await openAppDatabase(inMemory: true);
    final repo = SettingsRepository(db);
    const defaults = AppSettings(defaultSaveDir: '/defaults');
    final saved = AppSettings(
      defaultSaveDir: '/downloads',
      maxConcurrentDownloads: 3,
      defaultSubtitles: true,
      defaultThumbnail: true,
      cookieFilePath: '/path/to/cookies.txt',
    );
    await repo.save(saved);
    final loaded = await repo.load(defaults);
    expect(loaded.cookieFilePath, '/path/to/cookies.txt');
    expect(loaded.maxConcurrentDownloads, 3);
    expect(loaded.defaultSaveDir, '/downloads');
    expect(loaded.defaultSubtitles, isTrue);
    expect(loaded.defaultThumbnail, isTrue);
    await db.close();
  });

  test('load returns defaults when no row exists', () async {
    final db = await openAppDatabase(inMemory: true);
    final repo = SettingsRepository(db);
    const defaults = AppSettings(
      defaultSaveDir: '/defaults',
      maxConcurrentDownloads: 2,
      cookieFilePath: null,
    );
    final loaded = await repo.load(defaults);
    expect(loaded.defaultSaveDir, defaults.defaultSaveDir);
    expect(loaded.maxConcurrentDownloads, defaults.maxConcurrentDownloads);
    expect(loaded.cookieFilePath, isNull);
    await db.close();
  });
}
