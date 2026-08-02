import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/settings_repository.dart';
import '../data/task_repository.dart';
import '../engine/engine_paths.dart';
import '../engine/error_mapper.dart';
import '../engine/format_mapper.dart';
import '../engine/link_extractor.dart';
import '../engine/site_detector.dart';
import '../engine/yt_dlp_adapter.dart';
import '../models/app_settings.dart';
import '../models/download_task.dart';
import '../models/task_status.dart';

class TaskManager extends ChangeNotifier {
  TaskManager({
    required TaskRepository taskRepository,
    required SettingsRepository settingsRepository,
    required YtDlpAdapter adapter,
    required EnginePaths paths,
    this.parseConcurrency = 2,
  })  : _tasks = taskRepository,
        _settings = settingsRepository,
        _adapter = adapter,
        _paths = paths;

  final TaskRepository _tasks;
  final SettingsRepository _settings;
  final YtDlpAdapter _adapter;
  final EnginePaths _paths;
  final int parseConcurrency;
  final _uuid = const Uuid();

  final List<DownloadTask> _items = [];
  AppSettings _currentSettings = const AppSettings(defaultSaveDir: '.');
  int _activeParses = 0;
  int _activeDownloads = 0;
  final Queue<String> _parseQueue = Queue<String>();
  final Queue<String> _downloadQueue = Queue<String>();
  final Set<String> _cancelRequested = {};

  List<DownloadTask> get tasks => List.unmodifiable(_items);
  AppSettings get settings => _currentSettings;

  Future<void> load() async {
    final fallbackDir = await _paths.defaultSaveDir();
    _currentSettings = await _settings.load(
      AppSettings(defaultSaveDir: fallbackDir),
    );
    final all = await _tasks.listAll();
    _items
      ..clear()
      ..addAll(all.map((t) {
        if (t.status == TaskStatus.downloading ||
            t.status == TaskStatus.parsing) {
          return t.copyWith(
            status: TaskStatus.paused,
            errorMessage: '应用重启后任务已暂停，可继续或重试',
            updatedAt: DateTime.now().toUtc(),
          );
        }
        return t;
      }));
    for (final t in _items) {
      await _tasks.upsert(t);
    }
    notifyListeners();
  }

  /// Returns rejected (invalid) lines that contain no extractable URL.
  Future<List<String>> submitUrls(List<String> rawLines) async {
    final rejected = <String>[];
    for (final line in rawLines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      // Douyin share text often embeds https://v.douyin.com/... in a sentence.
      final url = LinkExtractor.extract(trimmed);
      if (url == null || !SiteDetector.isValidUrl(url)) {
        rejected.add(trimmed);
        continue;
      }
      final now = DateTime.now().toUtc();
      final task = DownloadTask(
        id: _uuid.v4(),
        url: url,
        site: SiteDetector.detect(url),
        status: TaskStatus.parsing,
        downloadSubtitles: _currentSettings.defaultSubtitles,
        downloadThumbnail: _currentSettings.defaultThumbnail,
        createdAt: now,
        updatedAt: now,
      );
      _items.insert(0, task);
      await _tasks.upsert(task);
      _parseQueue.add(task.id);
    }
    notifyListeners();
    _pumpParse();
    return rejected;
  }

  Future<void> confirmTask(
    String id, {
    required String formatId,
    required bool downloadSubtitles,
    required bool downloadThumbnail,
  }) async {
    final task = _byId(id);
    if (task == null) return;
    final updated = task.copyWith(
      status: TaskStatus.queued,
      selectedFormat: formatId,
      downloadSubtitles: downloadSubtitles,
      downloadThumbnail: downloadThumbnail,
      clearError: true,
      updatedAt: DateTime.now().toUtc(),
    );
    await _replace(updated);
    _downloadQueue.add(id);
    _pumpDownload();
  }

  Future<void> pause(String id) async {
    _cancelRequested.add(id);
    await _adapter.cancel();
    final task = _byId(id);
    if (task == null) return;
    if (task.status == TaskStatus.downloading ||
        task.status == TaskStatus.queued) {
      await _replace(task.copyWith(
        status: TaskStatus.paused,
        updatedAt: DateTime.now().toUtc(),
      ));
      _downloadQueue.removeWhere((e) => e == id);
      // _activeDownloads is released in _runDownload.whenComplete
      _pumpDownload();
    }
  }

  Future<void> resume(String id) async {
    _cancelRequested.remove(id);
    final task = _byId(id);
    if (task == null) return;
    if (task.status != TaskStatus.paused && task.status != TaskStatus.failed) {
      return;
    }
    await _replace(task.copyWith(
      status: TaskStatus.queued,
      clearError: true,
      updatedAt: DateTime.now().toUtc(),
    ));
    _downloadQueue.add(id);
    _pumpDownload();
  }

  Future<void> cancel(String id) async {
    _cancelRequested.add(id);
    await _adapter.cancel();
    _parseQueue.removeWhere((e) => e == id);
    _downloadQueue.removeWhere((e) => e == id);
    final task = _byId(id);
    if (task == null) return;
    await _replace(task.copyWith(
      status: TaskStatus.cancelled,
      updatedAt: DateTime.now().toUtc(),
    ));
    _pumpDownload();
  }

  Future<void> retry(String id) => resume(id);

  Future<void> reloadSettings() async {
    _currentSettings = await _settings.load(_currentSettings);
    notifyListeners();
  }

  void _pumpParse() {
    while (_activeParses < parseConcurrency && _parseQueue.isNotEmpty) {
      final id = _parseQueue.removeFirst();
      _activeParses++;
      unawaited(_runParse(id).whenComplete(() {
        _activeParses--;
        _pumpParse();
      }));
    }
  }

  Future<void> _runParse(String id) async {
    final task = _byId(id);
    if (task == null || task.status == TaskStatus.cancelled) return;
    try {
      final result = await _adapter.parse(
        task.url,
        cookiePath: _currentSettings.cookieFilePath,
      );
      if (_cancelRequested.contains(id)) return;
      final latest = _byId(id);
      if (latest == null || latest.status == TaskStatus.cancelled) return;
      await _replace(latest.copyWith(
        title: result.title,
        status: TaskStatus.awaitingSelection,
        clearError: true,
        updatedAt: DateTime.now().toUtc(),
      ));
    } catch (e) {
      final latest = _byId(id);
      if (latest == null) return;
      await _replace(latest.copyWith(
        status: TaskStatus.failed,
        errorMessage: ErrorMapper.toUserMessage('$e', site: latest.site),
        updatedAt: DateTime.now().toUtc(),
      ));
    }
  }

  void _pumpDownload() {
    final max = _currentSettings.maxConcurrentDownloads.clamp(1, 3);
    while (_activeDownloads < max && _downloadQueue.isNotEmpty) {
      final id = _downloadQueue.removeFirst();
      final task = _byId(id);
      if (task == null || task.status != TaskStatus.queued) continue;
      _activeDownloads++;
      unawaited(_runDownload(id).whenComplete(() {
        _activeDownloads--;
        _pumpDownload();
      }));
    }
  }

  Future<void> _runDownload(String id) async {
    var task = _byId(id);
    if (task == null) return;
    await _replace(task.copyWith(
      status: TaskStatus.downloading,
      updatedAt: DateTime.now().toUtc(),
    ));
    task = _byId(id)!;

    final formatSelector = FormatMapper.selectorFor(
      site: task.site,
      formatId: task.selectedFormat,
    );

    String? completedPath;
    try {
      await for (final progress in _adapter.download(
        url: task.url,
        outDir: _currentSettings.defaultSaveDir,
        formatSelector: formatSelector,
        subtitles: task.downloadSubtitles,
        thumbnail: task.downloadThumbnail,
        cookiePath: _currentSettings.cookieFilePath,
        onComplete: (path) => completedPath = path,
      )) {
        if (_cancelRequested.contains(id)) {
          await _adapter.cancel();
          return;
        }
        final latest = _byId(id);
        if (latest == null) return;
        if (latest.status == TaskStatus.paused ||
            latest.status == TaskStatus.cancelled) {
          return;
        }
        await _replace(latest.copyWith(
          progress: progress.percent,
          speed: progress.speed,
          eta: progress.eta,
          updatedAt: DateTime.now().toUtc(),
        ));
      }
      final latest = _byId(id);
      if (latest == null) return;
      if (latest.status == TaskStatus.paused ||
          latest.status == TaskStatus.cancelled) {
        return;
      }
      await _replace(latest.copyWith(
        status: TaskStatus.completed,
        progress: 100,
        savePath: completedPath,
        clearError: true,
        updatedAt: DateTime.now().toUtc(),
      ));
    } catch (e) {
      final latest = _byId(id);
      if (latest == null) return;
      if (latest.status == TaskStatus.paused ||
          latest.status == TaskStatus.cancelled) {
        return;
      }
      await _replace(latest.copyWith(
        status: TaskStatus.failed,
        errorMessage: ErrorMapper.toUserMessage('$e', site: latest.site),
        updatedAt: DateTime.now().toUtc(),
      ));
    }
  }

  DownloadTask? _byId(String id) {
    for (final t in _items) {
      if (t.id == id) return t;
    }
    return null;
  }

  Future<void> _replace(DownloadTask task) async {
    final idx = _items.indexWhere((t) => t.id == task.id);
    if (idx >= 0) {
      _items[idx] = task;
    } else {
      _items.insert(0, task);
    }
    await _tasks.upsert(task);
    notifyListeners();
  }
}
