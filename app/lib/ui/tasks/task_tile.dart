import 'package:flutter/material.dart';

import '../../models/download_task.dart';
import '../../models/task_status.dart';

class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.onPause,
    required this.onResume,
    required this.onCancel,
    required this.onRetry,
    required this.onReveal,
  });

  final DownloadTask task;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onCancel;
  final VoidCallback onRetry;
  final VoidCallback onReveal;

  String get _statusLabel {
    switch (task.status) {
      case TaskStatus.parsing:
        return '解析中';
      case TaskStatus.awaitingSelection:
        return '待选清晰度';
      case TaskStatus.queued:
        return '排队中';
      case TaskStatus.downloading:
        return '下载中';
      case TaskStatus.paused:
        return '已暂停';
      case TaskStatus.completed:
        return '已完成';
      case TaskStatus.failed:
        return '失败';
      case TaskStatus.cancelled:
        return '已取消';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              task.title ?? task.url,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              '${task.site} · $_statusLabel'
              '${task.speed != null ? ' · ${task.speed}' : ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (task.status == TaskStatus.downloading ||
                task.status == TaskStatus.paused) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(value: (task.progress / 100).clamp(0, 1)),
              Text('${task.progress.toStringAsFixed(1)}%'),
            ],
            if (task.errorMessage != null) ...[
              const SizedBox(height: 6),
              Text(
                task.errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                if (task.status == TaskStatus.downloading ||
                    task.status == TaskStatus.queued)
                  TextButton(onPressed: onPause, child: const Text('暂停')),
                if (task.status == TaskStatus.paused ||
                    task.status == TaskStatus.failed)
                  TextButton(onPressed: onResume, child: const Text('继续')),
                if (task.status == TaskStatus.failed ||
                    task.status == TaskStatus.cancelled)
                  TextButton(onPressed: onRetry, child: const Text('重试')),
                if (task.status != TaskStatus.completed &&
                    task.status != TaskStatus.cancelled)
                  TextButton(onPressed: onCancel, child: const Text('取消')),
                if (task.status == TaskStatus.completed &&
                    task.savePath != null)
                  TextButton(onPressed: onReveal, child: const Text('打开位置')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
