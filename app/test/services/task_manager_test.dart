import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:video_downloader/data/database.dart';
import 'package:video_downloader/data/settings_repository.dart';
import 'package:video_downloader/data/task_repository.dart';
import 'package:video_downloader/engine/engine_paths.dart';
import 'package:video_downloader/engine/process_runner.dart';
import 'package:video_downloader/engine/yt_dlp_adapter.dart';
import 'package:video_downloader/models/app_settings.dart';
import 'package:video_downloader/models/task_status.dart';
import 'package:video_downloader/services/task_manager.dart';

class _Proc implements RunningProcess {
  _Proc({
    required List<String> stdout,
    this.exitCodeValue = 0,
    this.pid = 1,
    Future<void>? gate,
  })  : _stdout = StreamController<String>(),
        _stderr = StreamController<String>() {
    () async {
      if (gate != null) await gate;
      for (final l in stdout) {
        _stdout.add(l);
      }
      await _stdout.close();
      await _stderr.close();
    }();
  }

  final StreamController<String> _stdout;
  final StreamController<String> _stderr;
  final int exitCodeValue;
  @override
  final int pid;

  @override
  Stream<String> get stdoutLines => _stdout.stream;
  @override
  Stream<String> get stderrLines => _stderr.stream;
  @override
  Future<int> get exitCode async => exitCodeValue;
  @override
  Future<void> kill() async {}
}

class _Paths implements EnginePaths {
  @override
  String get ytDlp => 'yt-dlp';
  @override
  String get ffmpeg => 'ffmpeg';
  @override
  Future<String> defaultSaveDir() async => '/tmp/dl';
  @override
  Future<void> ensureReady() async {}
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Database db;
  late TaskRepository tasks;
  late SettingsRepository settings;

  setUp(() async {
    db = await openAppDatabase(inMemory: true);
    tasks = TaskRepository(db);
    settings = SettingsRepository(db);
    await settings.save(const AppSettings(
      defaultSaveDir: '/tmp/dl',
      maxConcurrentDownloads: 1,
    ));
  });

  tearDown(() async {
    await db.close();
  });

  YtDlpAdapter adapterWith({
    bool parseFail = false,
    Completer<void>? downloadGate,
  }) {
    final json = jsonEncode({
      'title': 'Clip',
      'formats': [
        {'height': 720},
      ],
    });
    return YtDlpAdapter(
      paths: _Paths(),
      runner: _Runner((exe, args) {
        if (args.contains('-J')) {
          if (parseFail) {
            return _Proc(stdout: [], exitCodeValue: 1);
          }
          return _Proc(stdout: [json]);
        }
        return _Proc(
          stdout: [
            '[download]  10.0% of  1.00MiB at  1.00MiB/s ETA 00:01',
            '[download] Destination: /tmp/dl/Clip.mp4',
          ],
          gate: downloadGate?.future,
        );
      }),
    );
  }

  test('invalid urls skipped; valid reaches awaitingSelection', () async {
    final manager = TaskManager(
      taskRepository: tasks,
      settingsRepository: settings,
      adapter: adapterWith(),
      paths: _Paths(),
    );
    await manager.load();
    final rejected = await manager.submitUrls([
      'not-a-url',
      'https://www.youtube.com/watch?v=abc',
    ]);
    expect(rejected, contains('not-a-url'));
    await pumpEventQueue();
    final list = manager.tasks;
    expect(list, hasLength(1));
    expect(list.first.status, TaskStatus.awaitingSelection);
    expect(list.first.title, 'Clip');
  });

  test('concurrency limit keeps only one downloading', () async {
    final gate = Completer<void>();
    final manager = TaskManager(
      taskRepository: tasks,
      settingsRepository: settings,
      adapter: adapterWith(downloadGate: gate),
      paths: _Paths(),
    );
    await manager.load();
    await manager.submitUrls([
      'https://www.youtube.com/watch?v=a',
      'https://www.youtube.com/watch?v=b',
    ]);
    await pumpEventQueue();
    for (final t in List.of(manager.tasks)) {
      await manager.confirmTask(
        t.id,
        formatId: 'best',
        downloadSubtitles: false,
        downloadThumbnail: false,
      );
    }
    await pumpEventQueue();
    final downloading =
        manager.tasks.where((t) => t.status == TaskStatus.downloading);
    final queued = manager.tasks.where((t) => t.status == TaskStatus.queued);
    expect(downloading.length, 1);
    expect(queued.length, 1);
    gate.complete();
    await pumpEventQueue(times: 20);
  });

  test('pause resume cancel and failure paths', () async {
    final gate = Completer<void>();
    final manager = TaskManager(
      taskRepository: tasks,
      settingsRepository: settings,
      adapter: adapterWith(downloadGate: gate),
      paths: _Paths(),
    );
    await manager.load();
    await manager.submitUrls(['https://www.youtube.com/watch?v=a']);
    await pumpEventQueue();
    final id = manager.tasks.first.id;
    await manager.confirmTask(
      id,
      formatId: 'best',
      downloadSubtitles: false,
      downloadThumbnail: false,
    );
    await pumpEventQueue();
    expect(manager.tasks.first.status, TaskStatus.downloading);

    await manager.pause(id);
    expect(manager.tasks.first.status, TaskStatus.paused);

    await manager.resume(id);
    await pumpEventQueue();
    expect(
      manager.tasks.first.status,
      anyOf(TaskStatus.queued, TaskStatus.downloading),
    );

    await manager.cancel(id);
    expect(manager.tasks.first.status, TaskStatus.cancelled);
    gate.complete();

    final failManager = TaskManager(
      taskRepository: tasks,
      settingsRepository: settings,
      adapter: adapterWith(parseFail: true),
      paths: _Paths(),
    );
    await failManager.load();
    await failManager.submitUrls(['https://www.youtube.com/watch?v=fail']);
    await pumpEventQueue(times: 10);
    final failed = failManager.tasks.where((t) => t.url.contains('fail')).first;
    expect(failed.status, TaskStatus.failed);
    expect(failed.errorMessage, isNotNull);
  });
}

class _Runner implements ProcessRunner {
  _Runner(this._h);
  final RunningProcess Function(String, List<String>) _h;
  @override
  Future<RunningProcess> start(
    String executable,
    List<String> args, {
    String? workingDirectory,
  }) async =>
      _h(executable, args);
}
