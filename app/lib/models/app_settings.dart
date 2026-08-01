class AppSettings {
  const AppSettings({
    required this.defaultSaveDir,
    this.maxConcurrentDownloads = 1,
    this.defaultSubtitles = false,
    this.defaultThumbnail = false,
    this.cookieFilePath,
  });

  final String defaultSaveDir;
  final int maxConcurrentDownloads;
  final bool defaultSubtitles;
  final bool defaultThumbnail;
  final String? cookieFilePath;

  AppSettings copyWith({
    String? defaultSaveDir,
    int? maxConcurrentDownloads,
    bool? defaultSubtitles,
    bool? defaultThumbnail,
    String? cookieFilePath,
    bool clearCookie = false,
  }) {
    return AppSettings(
      defaultSaveDir: defaultSaveDir ?? this.defaultSaveDir,
      maxConcurrentDownloads: maxConcurrentDownloads ?? this.maxConcurrentDownloads,
      defaultSubtitles: defaultSubtitles ?? this.defaultSubtitles,
      defaultThumbnail: defaultThumbnail ?? this.defaultThumbnail,
      cookieFilePath: clearCookie ? null : (cookieFilePath ?? this.cookieFilePath),
    );
  }
}
