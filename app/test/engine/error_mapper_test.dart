import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader/engine/error_mapper.dart';

void main() {
  test('maps bot/sign-in errors to Cookie message', () {
    expect(
      ErrorMapper.toUserMessage('Sign in to confirm you are not a bot', site: 'youtube'),
      contains('Cookie'),
    );
  });

  test('maps douyin extract failure to actionable message', () {
    expect(
      ErrorMapper.toUserMessage('Unable to extract', site: 'douyin'),
      contains('抖音'),
    );
  });

  test('maps douyin cookie errors specifically', () {
    expect(
      ErrorMapper.toUserMessage('Fresh cookies are needed', site: 'douyin'),
      contains('Cookie'),
    );
  });
}
