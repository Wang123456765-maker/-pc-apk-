import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

abstract class EnginePaths {
  String get ytDlp;
  String get ffmpeg;
  Future<String> defaultSaveDir();
  Future<void> ensureReady();
}

class PlatformEnginePaths implements EnginePaths {
  PlatformEnginePaths({String? binDir}) : _binDirOverride = binDir;

  final String? _binDirOverride;

  String get _binDir {
    if (_binDirOverride != null) return _binDirOverride;
    // Prefer app-adjacent bin/ (dev: app/bin, release: next to executable).
    final candidates = <String>[
      p.join(File(Platform.resolvedExecutable).parent.path, 'bin'),
      p.join(Directory.current.path, 'bin'),
      // When cwd is repo root instead of app/
      p.join(Directory.current.path, 'app', 'bin'),
    ];
    for (final dir in candidates) {
      if (Directory(dir).existsSync()) return dir;
    }
    return candidates.first;
  }

  @override
  String get ytDlp {
    final name = Platform.isWindows ? 'yt-dlp.exe' : 'yt-dlp';
    return p.join(_binDir, name);
  }

  @override
  String get ffmpeg {
    final name = Platform.isWindows ? 'ffmpeg.exe' : 'ffmpeg';
    return p.join(_binDir, name);
  }

  @override
  Future<String> defaultSaveDir() async {
    if (Platform.isAndroid) {
      final dir = await getDownloadsDirectory();
      final base = dir?.path ?? (await getApplicationDocumentsDirectory()).path;
      final target = Directory(p.join(base, 'VideoDownloader'));
      if (!target.existsSync()) {
        await target.create(recursive: true);
      }
      return target.path;
    }
    final home = Platform.environment['USERPROFILE'] ??
        Platform.environment['HOME'] ??
        Directory.current.path;
    final target = Directory(p.join(home, 'Downloads', 'VideoDownloader'));
    if (!target.existsSync()) {
      await target.create(recursive: true);
    }
    return target.path;
  }

  @override
  Future<void> ensureReady() async {
    final yt = File(ytDlp);
    final ff = File(ffmpeg);
    if (!yt.existsSync() || !ff.existsSync()) {
      if (Platform.isAndroid) {
        throw StateError(
          '当前设备缺少下载引擎。请使用 Windows 版，或按 scripts/fetch_engines_android.md 自行接入后重试',
        );
      }
      throw StateError(
        '下载引擎缺失或无法执行，请运行 scripts/fetch_engines_windows.ps1 后重试',
      );
    }
  }
}
