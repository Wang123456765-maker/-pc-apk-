import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader/models/download_task.dart';
import 'package:video_downloader/models/task_status.dart';

void main() {
  test('copyWith updates status and progress', () {
    final now = DateTime(2026, 1, 1);
    final task = DownloadTask(
      id: '1',
      url: 'https://www.youtube.com/watch?v=abc',
      site: 'youtube',
      status: TaskStatus.queued,
      createdAt: now,
      updatedAt: now,
      errorMessage: 'boom',
    );

    final updated = task.copyWith(
      status: TaskStatus.downloading,
      progress: 0.5,
      clearError: true,
    );

    expect(updated.status, TaskStatus.downloading);
    expect(updated.progress, 0.5);
    expect(updated.errorMessage, isNull);
    expect(updated.id, task.id);
    expect(updated.url, task.url);
  });
}
