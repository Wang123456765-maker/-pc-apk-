import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader/engine/progress_parser.dart';

void main() {
  test('parses yt-dlp download line', () {
    const line =
        '[download]  45.2% of  10.00MiB at  1.20MiB/s ETA 00:04';
    final p = ProgressParser.parse(line);
    expect(p, isNotNull);
    expect(p!.percent, closeTo(45.2, 0.01));
    expect(p.speed, '1.20MiB/s');
    expect(p.eta, '00:04');
  });

  test('returns null for unrelated lines', () {
    expect(ProgressParser.parse('[info] downloading'), isNull);
  });
}
