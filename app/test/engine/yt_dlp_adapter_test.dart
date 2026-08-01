import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader/engine/engine_paths.dart';
import 'package:video_downloader/engine/process_runner.dart';
import 'package:video_downloader/engine/progress_parser.dart';
import 'package:video_downloader/engine/yt_dlp_adapter.dart';

class _FakeRunningProcess implements RunningProcess {
  _FakeRunningProcess({
    required List<String> stdout,
    List<String> stderr = const [],
    this.exitCodeValue = 0,
    this.pid = 4242,
  })  : _stdoutController = StreamController<String>(),
        _stderrController = StreamController<String>() {
    scheduleMicrotask(() {
      for (final line in stdout) {
        _stdoutController.add(line);
      }
      for (final line in stderr) {
        _stderrController.add(line);
      }
      _stdoutController.close();
      _stderrController.close();
    });
  }

  final StreamController<String> _stdoutController;
  final StreamController<String> _stderrController;
  final int exitCodeValue;
  @override
  final int pid;

  @override
  Stream<String> get stdoutLines => _stdoutController.stream;

  @override
  Stream<String> get stderrLines => _stderrController.stream;

  @override
  Future<int> get exitCode async => exitCodeValue;

  @override
  Future<void> kill() async {}
}

class FakeRunner implements ProcessRunner {
  FakeRunner(this._handler);

  final RunningProcess Function(String executable, List<String> args) _handler;

  @override
  Future<RunningProcess> start(
    String executable,
    List<String> args, {
    String? workingDirectory,
  }) async {
    return _handler(executable, args);
  }
}

class FakePaths implements EnginePaths {
  FakePaths({this.ytDlp = 'yt-dlp', this.ffmpeg = 'ffmpeg'});

  @override
  final String ytDlp;
  @override
  final String ffmpeg;

  @override
  Future<String> defaultSaveDir() async => r'C:\Downloads\VideoDownloader';

  @override
  Future<void> ensureReady() async {}
}

void main() {
  test('parse returns title and format options', () async {
    final json = jsonEncode({
      'title': 'Sample Video',
      'formats': [
        {'height': 1080, 'format_id': '137'},
        {'height': 720, 'format_id': '136'},
      ],
      'subtitles': {'en': []},
      'thumbnail': 'https://example.com/t.jpg',
    });

    final adapter = YtDlpAdapter(
      runner: FakeRunner((exe, args) {
        expect(exe, 'yt-dlp');
        expect(args, contains('-J'));
        return _FakeRunningProcess(stdout: [json]);
      }),
      paths: FakePaths(),
    );

    final result = await adapter.parse(
      'https://www.youtube.com/watch?v=abc',
      cookiePath: null,
    );
    expect(result.title, 'Sample Video');
    expect(result.options, isNotEmpty);
    expect(result.options.map((e) => e.id), containsAll(['best', 'audio']));
  });

  test('download emits progress updates', () async {
    final adapter = YtDlpAdapter(
      runner: FakeRunner((exe, args) {
        expect(args, contains('-f'));
        return _FakeRunningProcess(stdout: [
          '[download]  45.2% of  10.00MiB at  1.20MiB/s ETA 00:04',
          '[download] Destination: C:\\out\\video.mp4',
        ]);
      }),
      paths: FakePaths(),
    );

    String? completedPath;
    final updates = <ProgressUpdate>[];
    await for (final u in adapter.download(
      url: 'https://www.youtube.com/watch?v=abc',
      outDir: r'C:\out',
      formatSelector: 'bv*+ba/b',
      subtitles: false,
      thumbnail: false,
      cookiePath: null,
      onComplete: (path) => completedPath = path,
    )) {
      updates.add(u);
    }

    expect(updates, isNotEmpty);
    expect(updates.first.percent, closeTo(45.2, 0.01));
    expect(completedPath, isNotNull);
  });
}
