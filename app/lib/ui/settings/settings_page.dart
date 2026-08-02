import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../data/settings_repository.dart';
import '../../engine/yt_dlp_adapter.dart';
import '../../models/app_settings.dart';
import '../../services/task_manager.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String? _engineVersion;
  String? _engineError;
  bool _loadingVersion = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadVersion());
  }

  Future<void> _loadVersion() async {
    final adapter = context.read<YtDlpAdapter>();
    try {
      final v = await adapter.version();
      if (!mounted) return;
      setState(() {
        _engineVersion = v;
        _engineError = v == null ? '未找到引擎' : null;
        _loadingVersion = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _engineVersion = null;
        _engineError = '未找到引擎';
        _loadingVersion = false;
      });
    }
  }

  Future<void> _save(AppSettings next) async {
    final settingsRepo = context.read<SettingsRepository>();
    final manager = context.read<TaskManager>();
    await settingsRepo.save(next);
    await manager.reloadSettings();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final manager = context.watch<TaskManager>();
    final s = manager.settings;

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('默认保存目录'),
            subtitle: Text(s.defaultSaveDir),
            trailing: TextButton(
              onPressed: () async {
                final dir = await FilePicker.platform.getDirectoryPath();
                if (dir == null) return;
                await _save(s.copyWith(defaultSaveDir: dir));
              },
              child: const Text('选择'),
            ),
          ),
          const SizedBox(height: 8),
          Text('同时下载数：${s.maxConcurrentDownloads}'),
          Slider(
            value: s.maxConcurrentDownloads.toDouble(),
            min: 1,
            max: 3,
            divisions: 2,
            label: '${s.maxConcurrentDownloads}',
            onChanged: (v) => _save(
              s.copyWith(maxConcurrentDownloads: v.round()),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('默认下载字幕'),
            value: s.defaultSubtitles,
            onChanged: (v) => _save(s.copyWith(defaultSubtitles: v)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('默认下载封面'),
            value: s.defaultThumbnail,
            onChanged: (v) => _save(s.copyWith(defaultThumbnail: v)),
          ),
          const Divider(height: 32),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Cookie 文件'),
            subtitle: Text(
              s.cookieFilePath ??
                  '未导入（下载抖音强烈建议导入已登录 douyin.com 的 Netscape Cookie）',
            ),
          ),
          Text(
            '抖音：浏览器登录 www.douyin.com → 用扩展导出 cookies.txt → 点下方导入。',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              FilledButton(
                onPressed: () async {
                  final result = await FilePicker.platform.pickFiles(
                    type: FileType.any,
                  );
                  if (result == null || result.files.single.path == null) {
                    return;
                  }
                  final src = File(result.files.single.path!);
                  final support = await getApplicationSupportDirectory();
                  final destPath = p.join(support.path, 'cookies.txt');
                  await src.copy(destPath);
                  await _save(s.copyWith(cookieFilePath: destPath));
                },
                child: const Text('导入 Cookie'),
              ),
              OutlinedButton(
                onPressed: s.cookieFilePath == null
                    ? null
                    : () async {
                        final path = s.cookieFilePath;
                        if (path != null) {
                          final f = File(path);
                          if (await f.exists()) await f.delete();
                        }
                        await _save(s.copyWith(clearCookie: true));
                      },
                child: const Text('删除 Cookie'),
              ),
            ],
          ),
          const Divider(height: 32),
          Text('yt-dlp 版本', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          if (_loadingVersion)
            const Text('检查中…')
          else if (_engineError != null)
            Text(
              _engineError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            )
          else
            Text(_engineVersion ?? '未知'),
          TextButton(
            onPressed: () {
              setState(() => _loadingVersion = true);
              _loadVersion();
            },
            child: const Text('重新检查引擎'),
          ),
        ],
      ),
    );
  }
}
