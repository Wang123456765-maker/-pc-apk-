import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader/engine/link_extractor.dart';

void main() {
  test('extracts bare url', () {
    expect(
      LinkExtractor.extract('https://v.douyin.com/iABC123/'),
      'https://v.douyin.com/iABC123/',
    );
  });

  test('extracts douyin share text', () {
    const share =
        '6.66 复制打开抖音，看看【测试】的作品 https://v.douyin.com/iAbCdEf/ 哈喽';
    expect(
      LinkExtractor.extract(share),
      'https://v.douyin.com/iAbCdEf/',
    );
  });

  test('returns null when no url', () {
    expect(LinkExtractor.extract('没有链接'), isNull);
  });
}
