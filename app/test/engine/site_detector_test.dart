import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader/engine/site_detector.dart';

void main() {
  test('detects bilibili youtube douyin kuaishou', () {
    expect(SiteDetector.detect('https://www.bilibili.com/video/BV1xx411c7mD'), 'bilibili');
    expect(SiteDetector.detect('https://youtu.be/dQw4w9WgXcQ'), 'youtube');
    expect(SiteDetector.detect('https://www.douyin.com/video/123'), 'douyin');
    expect(SiteDetector.detect('https://v.douyin.com/iABC123/'), 'douyin');
    expect(SiteDetector.detect('https://www.kuaishou.com/short-video/abc'), 'kuaishou');
    expect(SiteDetector.detect('https://example.com/a'), 'other');
  });

  test('rejects non-url', () {
    expect(SiteDetector.isValidUrl('not a url'), false);
    expect(SiteDetector.isValidUrl('https://www.youtube.com/watch?v=abc'), true);
  });
}
