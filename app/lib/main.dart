import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app.dart';
import 'data/database.dart';
import 'data/settings_repository.dart';
import 'data/task_repository.dart';
import 'engine/engine_paths.dart';
import 'engine/real_process_runner.dart';
import 'engine/yt_dlp_adapter.dart';
import 'services/open_path_service.dart';
import 'services/permission_service.dart';
import 'services/task_manager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  final db = await openAppDatabase();
  final taskRepo = TaskRepository(db);
  final settingsRepo = SettingsRepository(db);
  final paths = PlatformEnginePaths();
  final adapter = YtDlpAdapter(
    runner: RealProcessRunner(),
    paths: paths,
  );
  final manager = TaskManager(
    taskRepository: taskRepo,
    settingsRepository: settingsRepo,
    adapter: adapter,
    paths: paths,
  );
  await manager.load();

  runApp(
    MultiProvider(
      providers: [
        Provider<SettingsRepository>.value(value: settingsRepo),
        Provider<YtDlpAdapter>.value(value: adapter),
        Provider<PermissionService>(create: (_) => PermissionService()),
        Provider<OpenPathService>(create: (_) => OpenPathService()),
        ChangeNotifierProvider<TaskManager>.value(value: manager),
      ],
      child: const VideoDownloaderApp(),
    ),
  );
}
