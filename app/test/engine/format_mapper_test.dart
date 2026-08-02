import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader/engine/format_mapper.dart';

void main() {
  test('always includes best and audio', () {
    final opts = FormatMapper.fromHeightHints({1080, 720});
    expect(opts.map((e) => e.id).toList(), containsAll(['best', '1080p', '720p', 'audio']));
    expect(opts.firstWhere((e) => e.id == 'best').formatSelector, 'bv*+ba/b');
    expect(opts.firstWhere((e) => e.id == 'audio').formatSelector, 'ba/b');
  });

  test('douyin uses progressive best selector', () {
    final opts = FormatMapper.optionsForSite('douyin');
    expect(opts.firstWhere((e) => e.id == 'best').formatSelector, 'b');
    expect(
      FormatMapper.selectorFor(site: 'douyin', formatId: 'best'),
      'b',
    );
  });
}
