import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/task_status.dart';
import '../../services/permission_service.dart';
import '../../services/task_manager.dart';
import 'format_picker_sheet.dart';

class NewTaskPage extends StatefulWidget {
  const NewTaskPage({super.key});

  @override
  State<NewTaskPage> createState() => _NewTaskPageState();
}

class _NewTaskPageState extends State<NewTaskPage> {
  final _controller = TextEditingController();
  final _prompted = <String>{};
  bool _busy = false;
  bool _prompting = false;
  TaskManager? _manager;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final manager = context.read<TaskManager>();
    if (!identical(_manager, manager)) {
      _manager?.removeListener(_onTasksChanged);
      _manager = manager;
      _manager!.addListener(_onTasksChanged);
    }
  }

  @override
  void dispose() {
    _manager?.removeListener(_onTasksChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onTasksChanged() {
    _promptSelections();
  }

  Future<void> _parse() async {
    final manager = context.read<TaskManager>();
    final permissions = context.read<PermissionService>();
    final ok = await permissions.ensureStorage();
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('需要存储权限才能下载，请在系统设置中授权')),
      );
      return;
    }

    setState(() => _busy = true);
    final lines = _controller.text.split(RegExp(r'\r?\n'));
    final rejected = await manager.submitUrls(lines);
    if (!mounted) return;
    setState(() => _busy = false);

    if (rejected.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('无法识别链接')),
      );
    }
  }

  Future<void> _promptSelections() async {
    if (_prompting || !mounted) return;
    final manager = _manager;
    if (manager == null) return;
    final pending = manager.tasks
        .where((t) =>
            t.status == TaskStatus.awaitingSelection &&
            !_prompted.contains(t.id))
        .toList();
    if (pending.isEmpty) return;
    _prompting = true;
    for (final task in pending) {
      _prompted.add(task.id);
      if (!mounted) break;
      final result = await showFormatPickerSheet(context, task: task);
      if (result == null) continue;
      await manager.confirmTask(
        task.id,
        formatId: result.formatId,
        downloadSubtitles: result.downloadSubtitles,
        downloadThumbnail: result.downloadThumbnail,
      );
    }
    _prompting = false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('新建任务')),
      body: Consumer<TaskManager>(
        builder: (context, manager, _) {
          final awaiting = manager.tasks
              .where((t) => t.status == TaskStatus.awaitingSelection)
              .length;
          final parsing = manager.tasks
              .where((t) => t.status == TaskStatus.parsing)
              .length;
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '每行一个链接。抖音可直接粘贴分享文案（含 v.douyin.com），建议在设置导入 Cookie。',
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: 'https://...',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (parsing > 0 || awaiting > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '解析中 $parsing · 待选清晰度 $awaiting',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                FilledButton.icon(
                  onPressed: _busy ? null : _parse,
                  icon: _busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search),
                  label: Text(_busy ? '解析中…' : '解析'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
