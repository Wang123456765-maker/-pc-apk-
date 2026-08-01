import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/open_path_service.dart';
import '../../services/task_manager.dart';
import 'task_tile.dart';

class TaskListPage extends StatelessWidget {
  const TaskListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('任务列表')),
      body: Consumer<TaskManager>(
        builder: (context, manager, _) {
          if (manager.tasks.isEmpty) {
            return const Center(child: Text('暂无任务'));
          }
          return ListView.builder(
            itemCount: manager.tasks.length,
            itemBuilder: (context, index) {
              final task = manager.tasks[index];
              return TaskTile(
                task: task,
                onPause: () => manager.pause(task.id),
                onResume: () => manager.resume(task.id),
                onCancel: () => manager.cancel(task.id),
                onRetry: () => manager.retry(task.id),
                onReveal: () async {
                  final path = task.savePath;
                  if (path == null) return;
                  final msg =
                      await context.read<OpenPathService>().revealOrCopy(path);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(msg)));
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}
