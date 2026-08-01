import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader/app.dart';

void main() {
  test('app primary color is configured', () {
    expect(VideoDownloaderApp.primary, const Color(0xFF1B4F72));
  });
}
