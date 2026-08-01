import 'package:flutter/material.dart';

import 'ui/shell_page.dart';

class VideoDownloaderApp extends StatelessWidget {
  const VideoDownloaderApp({super.key});

  static const Color primary = Color(0xFF1B4F72);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '视频下载器',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: primary,
          foregroundColor: Colors.white,
        ),
      ),
      home: const ShellPage(),
    );
  }
}
