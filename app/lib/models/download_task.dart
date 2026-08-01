import 'task_status.dart';

class DownloadTask {
  DownloadTask({
    required this.id,
    required this.url,
    this.title,
    required this.site,
    required this.status,
    this.progress = 0,
    this.speed,
    this.eta,
    this.selectedFormat = 'best',
    this.downloadSubtitles = false,
    this.downloadThumbnail = false,
    this.savePath,
    this.errorMessage,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String url;
  final String? title;
  final String site;
  final TaskStatus status;
  final double progress;
  final String? speed;
  final String? eta;
  final String selectedFormat;
  final bool downloadSubtitles;
  final bool downloadThumbnail;
  final String? savePath;
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime updatedAt;

  DownloadTask copyWith({
    String? title,
    String? site,
    TaskStatus? status,
    double? progress,
    String? speed,
    String? eta,
    String? selectedFormat,
    bool? downloadSubtitles,
    bool? downloadThumbnail,
    String? savePath,
    String? errorMessage,
    DateTime? updatedAt,
    bool clearError = false,
  }) {
    return DownloadTask(
      id: id,
      url: url,
      title: title ?? this.title,
      site: site ?? this.site,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      speed: speed ?? this.speed,
      eta: eta ?? this.eta,
      selectedFormat: selectedFormat ?? this.selectedFormat,
      downloadSubtitles: downloadSubtitles ?? this.downloadSubtitles,
      downloadThumbnail: downloadThumbnail ?? this.downloadThumbnail,
      savePath: savePath ?? this.savePath,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
