import 'dart:convert';

import '../models/parse_result.dart';
import 'engine_paths.dart';
import 'format_mapper.dart';
import 'process_runner.dart';
import 'progress_parser.dart';
import 'site_detector.dart';

class YtDlpAdapter {
  YtDlpAdapter({
    required ProcessRunner runner,
    required EnginePaths paths,
  })  : _runner = runner,
        _paths = paths;

  final ProcessRunner _runner;
  final EnginePaths _paths;
  RunningProcess? _current;

  Future<String?> version() async {
    await _paths.ensureReady();
    final proc = await _runner.start(_paths.ytDlp, ['--version']);
    final lines = await proc.stdoutLines.toList();
    final code = await proc.exitCode;
    if (code != 0 || lines.isEmpty) return null;
    return lines.first.trim();
  }

  Future<ParseResult> parse(String url, {String? cookiePath}) async {
    await _paths.ensureReady();
    final args = <String>['-J', '--no-playlist'];
    _appendSiteArgs(args, url);
    if (cookiePath != null && cookiePath.isNotEmpty) {
      args.addAll(['--cookies', cookiePath]);
    }
    args.add(url);

    final proc = await _runner.start(_paths.ytDlp, args);
    _current = proc;
    final stdout = await proc.stdoutLines.toList();
    final stderr = await proc.stderrLines.toList();
    final code = await proc.exitCode;
    _current = null;

    if (code != 0) {
      throw StateError(stderr.join('\n').isEmpty
          ? 'parse failed with exit $code'
          : stderr.join('\n'));
    }

    final raw = stdout.join('\n');
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final title = (map['title'] as String?)?.trim().isNotEmpty == true
        ? map['title'] as String
        : url;
    final formats = (map['formats'] as List?) ?? const [];
    final heights = <int>{};
    for (final f in formats) {
      if (f is Map && f['height'] is int) {
        heights.add(f['height'] as int);
      }
    }
    final site = SiteDetector.detect(url);
    final options = FormatMapper.optionsForSite(site, heights: heights);
    final hasSubtitles =
        (map['subtitles'] is Map && (map['subtitles'] as Map).isNotEmpty) ||
            (map['automatic_captions'] is Map &&
                (map['automatic_captions'] as Map).isNotEmpty);
    final hasThumbnail = map['thumbnail'] != null ||
        (map['thumbnails'] is List && (map['thumbnails'] as List).isNotEmpty);

    return ParseResult(
      title: title,
      options: options,
      hasSubtitles: hasSubtitles,
      hasThumbnail: hasThumbnail,
    );
  }

  Stream<ProgressUpdate> download({
    required String url,
    required String outDir,
    required String formatSelector,
    required bool subtitles,
    required bool thumbnail,
    String? cookiePath,
    required void Function(String filePath) onComplete,
  }) async* {
    await _paths.ensureReady();
    final args = <String>[
      '-f',
      formatSelector,
      '-o',
      '$outDir/%(title)s.%(ext)s',
      '--newline',
      '--ffmpeg-location',
      _paths.ffmpeg,
      '--no-playlist',
    ];
    _appendSiteArgs(args, url);
    if (subtitles) {
      args.addAll(['--write-subs', '--write-auto-subs']);
    }
    if (thumbnail) {
      args.add('--write-thumbnail');
    }
    if (cookiePath != null && cookiePath.isNotEmpty) {
      args.addAll(['--cookies', cookiePath]);
    }
    args.add(url);

    final proc = await _runner.start(_paths.ytDlp, args);
    _current = proc;

    String? lastPath;
    final stderrBuf = <String>[];
    final stderrDone = proc.stderrLines.listen(stderrBuf.add).asFuture<void>();

    await for (final line in proc.stdoutLines) {
      final progress = ProgressParser.parse(line);
      if (progress != null) {
        yield progress;
      }
      final dest = RegExp(r'Destination:\s*(.+)$').firstMatch(line);
      if (dest != null) {
        lastPath = dest.group(1)!.trim();
      }
      final merged = RegExp(r'Merging formats into "(.+)"').firstMatch(line);
      if (merged != null) {
        lastPath = merged.group(1)!.trim();
      }
    }

    await stderrDone;
    final code = await proc.exitCode;
    _current = null;
    if (code != 0) {
      throw StateError(
        stderrBuf.isEmpty ? 'download failed with exit $code' : stderrBuf.join('\n'),
      );
    }
    onComplete(lastPath ?? '$outDir/download');
  }

  Future<void> cancel([int? pid]) async {
    final current = _current;
    if (current == null) return;
    if (pid != null && current.pid != pid) return;
    await current.kill();
  }

  void _appendSiteArgs(List<String> args, String url) {
    if (SiteDetector.detect(url) != 'douyin') return;
    // Helps Douyin extractor behave closer to a mobile/web client.
    args.addAll([
      '--add-header',
      'Referer:https://www.douyin.com/',
      '--add-header',
      'User-Agent:Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36',
    ]);
  }
}
