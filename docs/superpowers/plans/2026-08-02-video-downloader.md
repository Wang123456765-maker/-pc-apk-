# 跨端视频下载工具 实现计划

> **面向 AI 代理的工作者：** 必需子技能：使用 superpowers:subagent-driven-development（推荐）或 superpowers:executing-plans 逐任务实现此计划。步骤使用复选框（`- [ ]`）语法来跟踪进度。

**目标：** 用 Flutter 做出 Windows + Android 本地下载客户端，经 yt-dlp/ffmpeg 完成 B站/YouTube（必须）与抖音/快手（尽力）的解析、选清晰度、批量、进度/暂停继续、字幕封面与 Cookie。

**架构：** UI（Flutter）→ TaskManager（队列/状态/并发）→ YtDlpAdapter（进程封装）→ 本地文件；平台差异只落在 `engine_paths` 与权限/打开文件。任务与设置用 SQLite 持久化。

**技术栈：** Flutter 3.x、Dart、sqflite + sqflite_common_ffi、provider、path_provider、file_picker、permission_handler、yt-dlp、ffmpeg

**规格依据：** `docs/superpowers/specs/2026-08-02-video-downloader-design.md`

---

## 文件结构（将创建）

```
app/                                      # Flutter 工程根目录
  pubspec.yaml
  analysis_options.yaml
  README.md                               # 应用内简短说明（可与仓库根 README 互链）
  assets/bin/.gitkeep                     # 二进制放置说明；实际 yt-dlp/ffmpeg 不入库，由脚本下载
  scripts/
    fetch_engines_windows.ps1             # 下载 Windows x64 yt-dlp.exe / ffmpeg
    fetch_engines_android.sh              # 预留：Android arm64 引擎获取说明/脚本
  lib/
    main.dart                             # 入口：FFI 初始化、Provider、runApp
    app.dart                              # MaterialApp + 底部/导航壳
    models/
      task_status.dart                    # 状态枚举
      download_task.dart                  # Task 模型
      app_settings.dart                   # Settings 模型
      format_option.dart                  # 简化清晰度选项
      parse_result.dart                   # 解析结果（标题、格式列表）
    data/
      database.dart                       # 打开/迁移 SQLite
      task_repository.dart                # Task CRUD
      settings_repository.dart            # Settings 读写
    engine/
      process_runner.dart                 # 抽象：可注入假进程便于测试
      real_process_runner.dart            # Process.start 实现
      engine_paths.dart                   # 各平台二进制与默认目录
      site_detector.dart                  # URL → site 标签
      progress_parser.dart                # yt-dlp 进度行 → percent/speed/eta
      format_mapper.dart                  # 原始格式 → FormatOption + -f 表达式
      error_mapper.dart                   # stderr → 用户可读短句
      yt_dlp_adapter.dart                 # parse / download / kill / version
    services/
      task_manager.dart                   # 队列、并发、暂停继续取消重试
      permission_service.dart             # Android 存储权限
      open_path_service.dart              # 打开文件夹/文件
    ui/
      shell_page.dart                     # 新建 / 任务 / 设置 三页导航
      new_task/
        new_task_page.dart
        format_picker_sheet.dart
      tasks/
        task_list_page.dart
        task_tile.dart
      settings/
        settings_page.dart
  test/
    models/download_task_test.dart
    engine/site_detector_test.dart
    engine/progress_parser_test.dart
    engine/format_mapper_test.dart
    engine/error_mapper_test.dart
    engine/yt_dlp_adapter_test.dart
    data/task_repository_test.dart
    data/settings_repository_test.dart
    services/task_manager_test.dart
docs/superpowers/specs/2026-08-02-video-downloader-design.md
docs/superpowers/plans/2026-08-02-video-downloader.md
README.md                                 # 仓库根：合规、安装、Cookie、支持站点
```

---

### 任务 1：搭建 Flutter 工程与依赖

**文件：**
- 创建：`app/`（整个 Flutter 工程）
- 创建：`app/assets/bin/.gitkeep`
- 创建：仓库根 `README.md`（可先放标题与合规三句话，任务 14 补全）

- [ ] **步骤 1：确认本机 Flutter**

运行：
```powershell
flutter --version
```
预期：显示 Flutter 3.x；若未安装，先按 https://docs.flutter.dev/get-started/install/windows 安装并执行 `flutter doctor`。

- [ ] **步骤 2：创建工程**

运行：
```powershell
cd "C:\Users\33281\Desktop\新建文件夹"
flutter create --org com.local.videodl --project-name video_downloader app
```
预期：生成 `app/lib/main.dart` 等。

- [ ] **步骤 3：写入依赖**

修改 `app/pubspec.yaml` 的 `dependencies` / `dev_dependencies` / `assets`：

```yaml
dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8
  provider: ^6.1.2
  sqflite: ^2.4.1
  sqflite_common_ffi: ^2.3.4
  path: ^1.9.0
  path_provider: ^2.1.5
  file_picker: ^8.1.4
  permission_handler: ^11.3.1
  uuid: ^4.5.1
  intl: ^0.19.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0

flutter:
  uses-material-design: true
  assets:
    - assets/bin/
```

运行：
```powershell
cd app
flutter pub get
```
预期：`Got dependencies!`

- [ ] **步骤 4：创建空目录占位**

创建 `app/lib/models`、`data`、`engine`、`services`、`ui` 及对应 `test/` 子目录；`app/assets/bin/.gitkeep`。

- [ ] **步骤 5：Commit**

```powershell
git add app README.md
git commit -m "chore: scaffold Flutter app for video downloader"
```

---

### 任务 2：领域模型与站点识别

**文件：**
- 创建：`app/lib/models/task_status.dart`
- 创建：`app/lib/models/download_task.dart`
- 创建：`app/lib/models/app_settings.dart`
- 创建：`app/lib/models/format_option.dart`
- 创建：`app/lib/models/parse_result.dart`
- 创建：`app/lib/engine/site_detector.dart`
- 测试：`app/test/engine/site_detector_test.dart`
- 测试：`app/test/models/download_task_test.dart`

- [ ] **步骤 1：编写失败的站点识别测试**

```dart
// app/test/engine/site_detector_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader/engine/site_detector.dart';

void main() {
  test('detects bilibili youtube douyin kuaishou', () {
    expect(SiteDetector.detect('https://www.bilibili.com/video/BV1xx411c7mD'), 'bilibili');
    expect(SiteDetector.detect('https://youtu.be/dQw4w9WgXcQ'), 'youtube');
    expect(SiteDetector.detect('https://www.douyin.com/video/123'), 'douyin');
    expect(SiteDetector.detect('https://www.kuaishou.com/short-video/abc'), 'kuaishou');
    expect(SiteDetector.detect('https://example.com/a'), 'other');
  });

  test('rejects non-url', () {
    expect(SiteDetector.isValidUrl('not a url'), false);
    expect(SiteDetector.isValidUrl('https://www.youtube.com/watch?v=abc'), true);
  });
}
```

- [ ] **步骤 2：运行测试确认失败**

```powershell
cd app
flutter test test/engine/site_detector_test.dart
```
预期：FAIL（库不存在）

- [ ] **步骤 3：实现模型与 SiteDetector**

```dart
// app/lib/models/task_status.dart
enum TaskStatus {
  parsing,
  awaitingSelection,
  queued,
  downloading,
  paused,
  completed,
  failed,
  cancelled,
}

extension TaskStatusX on TaskStatus {
  String get storageName => name;
  static TaskStatus fromStorage(String raw) =>
      TaskStatus.values.firstWhere((e) => e.name == raw, orElse: () => TaskStatus.failed);
}
```

```dart
// app/lib/models/download_task.dart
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
```

```dart
// app/lib/models/app_settings.dart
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
```

```dart
// app/lib/models/format_option.dart
class FormatOption {
  const FormatOption({
    required this.id,
    required this.label,
    required this.formatSelector,
  });

  final String id; // best | 1080p | 720p | audio
  final String label;
  final String formatSelector; // passed to yt-dlp -f
}
```

```dart
// app/lib/models/parse_result.dart
import 'format_option.dart';

class ParseResult {
  const ParseResult({
    required this.title,
    required this.options,
    this.hasSubtitles = false,
    this.hasThumbnail = false,
  });

  final String title;
  final List<FormatOption> options;
  final bool hasSubtitles;
  final bool hasThumbnail;
}
```

```dart
// app/lib/engine/site_detector.dart
class SiteDetector {
  static String detect(String url) {
    final u = url.toLowerCase();
    if (u.contains('bilibili.com') || u.contains('b23.tv')) return 'bilibili';
    if (u.contains('youtube.com') || u.contains('youtu.be')) return 'youtube';
    if (u.contains('douyin.com') || u.contains('iesdouyin.com')) return 'douyin';
    if (u.contains('kuaishou.com') || u.contains('gifshow.com')) return 'kuaishou';
    return 'other';
  }

  static bool isValidUrl(String raw) {
    final uri = Uri.tryParse(raw.trim());
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }
}
```

- [ ] **步骤 4：运行测试确认通过**

```powershell
flutter test test/engine/site_detector_test.dart
```
预期：PASS

- [ ] **步骤 5：Commit**

```powershell
git add app/lib/models app/lib/engine/site_detector.dart app/test
git commit -m "feat: add domain models and site detector"
```

---

### 任务 3：进度解析、格式映射、错误映射

**文件：**
- 创建：`app/lib/engine/progress_parser.dart`
- 创建：`app/lib/engine/format_mapper.dart`
- 创建：`app/lib/engine/error_mapper.dart`
- 测试：`app/test/engine/progress_parser_test.dart`
- 测试：`app/test/engine/format_mapper_test.dart`
- 测试：`app/test/engine/error_mapper_test.dart`

- [ ] **步骤 1：编写失败的进度解析测试**

```dart
// app/test/engine/progress_parser_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader/engine/progress_parser.dart';

void main() {
  test('parses yt-dlp download line', () {
    const line =
        '[download]  45.2% of  10.00MiB at  1.20MiB/s ETA 00:04';
    final p = ProgressParser.parse(line);
    expect(p, isNotNull);
    expect(p!.percent, closeTo(45.2, 0.01));
    expect(p.speed, '1.20MiB/s');
    expect(p.eta, '00:04');
  });

  test('returns null for unrelated lines', () {
    expect(ProgressParser.parse('[info] downloading'), isNull);
  });
}
```

- [ ] **步骤 2：运行测试确认失败后实现**

```dart
// app/lib/engine/progress_parser.dart
class ProgressUpdate {
  const ProgressUpdate({required this.percent, this.speed, this.eta});
  final double percent;
  final String? speed;
  final String? eta;
}

class ProgressParser {
  static final _re = RegExp(
    r'\[download\]\s+(\d+(?:\.\d+)?)%.*?at\s+(\S+)\s+ETA\s+(\S+)',
  );

  static ProgressUpdate? parse(String line) {
    final m = _re.firstMatch(line);
    if (m == null) return null;
    return ProgressUpdate(
      percent: double.parse(m.group(1)!),
      speed: m.group(2),
      eta: m.group(3),
    );
  }
}
```

```powershell
flutter test test/engine/progress_parser_test.dart
```
预期：PASS

- [ ] **步骤 3：格式映射测试与实现**

```dart
// app/test/engine/format_mapper_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader/engine/format_mapper.dart';

void main() {
  test('always includes best and audio', () {
    final opts = FormatMapper.fromHeightHints({1080, 720});
    expect(opts.map((e) => e.id).toList(), containsAll(['best', '1080p', '720p', 'audio']));
    expect(opts.firstWhere((e) => e.id == 'best').formatSelector, 'bv*+ba/b');
    expect(opts.firstWhere((e) => e.id == 'audio').formatSelector, 'ba/b');
  });
}
```

```dart
// app/lib/engine/format_mapper.dart
import '../models/format_option.dart';

class FormatMapper {
  static List<FormatOption> fromHeightHints(Set<int> heights) {
    final list = <FormatOption>[
      const FormatOption(id: 'best', label: '最好', formatSelector: 'bv*+ba/b'),
    ];
    for (final h in [1080, 720, 480]) {
      if (heights.contains(h) || h == 1080 || h == 720) {
        // 始终提供 1080/720 选项；yt-dlp 会回退到最接近
        list.add(FormatOption(
          id: '${h}p',
          label: '${h}p',
          formatSelector: 'bv*[height<=$h]+ba/b[height<=$h]',
        ));
      }
    }
    // 去重 id
    final seen = <String>{};
    final dedup = <FormatOption>[];
    for (final o in list) {
      if (seen.add(o.id)) dedup.add(o);
    }
    dedup.add(const FormatOption(id: 'audio', label: '仅音频', formatSelector: 'ba/b'));
    return dedup;
  }

  /// 从 yt-dlp -J JSON 的 formats[].height 提取；无 JSON 时用默认档位。
  static List<FormatOption> defaultOptions() => fromHeightHints({1080, 720});
}
```

- [ ] **步骤 4：错误映射测试与实现**

```dart
// app/test/engine/error_mapper_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader/engine/error_mapper.dart';

void main() {
  test('maps login and short-video failures', () {
    expect(
      ErrorMapper.toUserMessage('Sign in to confirm you are not a bot', site: 'youtube'),
      contains('Cookie'),
    );
    expect(
      ErrorMapper.toUserMessage('Unable to extract', site: 'douyin'),
      contains('暂不可用'),
    );
  });
}
```

```dart
// app/lib/engine/error_mapper.dart
class ErrorMapper {
  static String toUserMessage(String stderrOrMessage, {required String site}) {
    final s = stderrOrMessage.toLowerCase();
    if (s.contains('sign in') ||
        s.contains('login') ||
        s.contains('cookie') ||
        s.contains('private video') ||
        s.contains('members only')) {
      return '需要登录或 Cookie 无效，请到设置中更新 Cookie 后重试';
    }
    if (site == 'douyin' || site == 'kuaishou') {
      return '该平台暂不可用（解析失败），可稍后重试或升级 yt-dlp';
    }
    if (s.contains('no space') || s.contains('errno 28')) {
      return '磁盘空间不足';
    }
    if (s.contains('network') || s.contains('timed out') || s.contains('urlopen')) {
      return '网络中断，请检查网络后重试';
    }
    return '下载失败，请检查链接后重试';
  }
}
```

```powershell
flutter test test/engine/format_mapper_test.dart test/engine/error_mapper_test.dart
```
预期：PASS

- [ ] **步骤 5：Commit**

```powershell
git add app/lib/engine app/test/engine
git commit -m "feat: add progress, format, and error mappers"
```

---

### 任务 4：SQLite 仓库（Task / Settings）

**文件：**
- 创建：`app/lib/data/database.dart`
- 创建：`app/lib/data/task_repository.dart`
- 创建：`app/lib/data/settings_repository.dart`
- 测试：`app/test/data/task_repository_test.dart`
- 测试：`app/test/data/settings_repository_test.dart`

- [ ] **步骤 1：测试初始化 FFI 与失败用例**

```dart
// app/test/data/task_repository_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:video_downloader/data/database.dart';
import 'package:video_downloader/data/task_repository.dart';
import 'package:video_downloader/models/download_task.dart';
import 'package:video_downloader/models/task_status.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('insert and list tasks', () async {
    final db = await openAppDatabase(inMemory: true);
    final repo = TaskRepository(db);
    final now = DateTime.utc(2026, 8, 2);
    await repo.upsert(DownloadTask(
      id: 't1',
      url: 'https://www.youtube.com/watch?v=abc',
      site: 'youtube',
      status: TaskStatus.queued,
      createdAt: now,
      updatedAt: now,
    ));
    final all = await repo.listAll();
    expect(all, hasLength(1));
    expect(all.first.status, TaskStatus.queued);
    await db.close();
  });
}
```

- [ ] **步骤 2：实现 database 与 repositories**

```dart
// app/lib/data/database.dart
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

Future<Database> openAppDatabase({bool inMemory = false}) async {
  if (inMemory) {
    return databaseFactory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: _onCreate,
      ),
    );
  }
  final dir = await getDatabasesPath();
  final path = p.join(dir, 'video_downloader.db');
  return openDatabase(path, version: 1, onCreate: _onCreate);
}

Future<void> _onCreate(Database db, int version) async {
  await db.execute('''
    CREATE TABLE tasks (
      id TEXT PRIMARY KEY,
      url TEXT NOT NULL,
      title TEXT,
      site TEXT NOT NULL,
      status TEXT NOT NULL,
      progress REAL NOT NULL,
      speed TEXT,
      eta TEXT,
      selected_format TEXT NOT NULL,
      download_subtitles INTEGER NOT NULL,
      download_thumbnail INTEGER NOT NULL,
      save_path TEXT,
      error_message TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE settings (
      id INTEGER PRIMARY KEY CHECK (id = 1),
      default_save_dir TEXT NOT NULL,
      max_concurrent_downloads INTEGER NOT NULL,
      default_subtitles INTEGER NOT NULL,
      default_thumbnail INTEGER NOT NULL,
      cookie_file_path TEXT
    )
  ''');
}
```

`TaskRepository`：`upsert`、`listAll`、`getById`、`delete`，字段与 `DownloadTask` 互转（bool↔0/1，DateTime↔ISO8601）。  
`SettingsRepository`：`load`（无行则返回传入的 defaults）、`save`。

- [ ] **步骤 3：Settings 测试**

```dart
// app/test/data/settings_repository_test.dart
// setUpAll FFI 同上；save 后 load，期望 cookieFilePath 与 maxConcurrentDownloads 一致
```

实现后运行：
```powershell
flutter test test/data
```
预期：PASS

- [ ] **步骤 4：Commit**

```powershell
git add app/lib/data app/test/data
git commit -m "feat: add SQLite task and settings repositories"
```

---

### 任务 5：进程抽象与 YtDlpAdapter

**文件：**
- 创建：`app/lib/engine/process_runner.dart`
- 创建：`app/lib/engine/real_process_runner.dart`
- 创建：`app/lib/engine/engine_paths.dart`
- 创建：`app/lib/engine/yt_dlp_adapter.dart`
- 测试：`app/test/engine/yt_dlp_adapter_test.dart`

- [ ] **步骤 1：定义 ProcessRunner**

```dart
// app/lib/engine/process_runner.dart
abstract class RunningProcess {
  Stream<String> get stdoutLines;
  Stream<String> get stderrLines;
  Future<int> get exitCode;
  int get pid;
  Future<void> kill();
}

abstract class ProcessRunner {
  Future<RunningProcess> start(String executable, List<String> args, {String? workingDirectory});
}
```

`RealProcessRunner` 用 `Process.start`，按行拆分 stdout/stderr。

- [ ] **步骤 2：用 FakeProcessRunner 写适配器测试**

Fake 在 `parse` 时输出一段最小合法 JSON（含 `title`、`formats`），exitCode=0；`download` 时输出一行进度再退出 0。

```dart
// 测试要点
test('parse returns title and format options', () async {
  final adapter = YtDlpAdapter(
    runner: FakeRunner(...),
    paths: FakePaths(ytDlp: 'yt-dlp', ffmpeg: 'ffmpeg'),
  );
  final result = await adapter.parse('https://www.youtube.com/watch?v=abc', cookiePath: null);
  expect(result.title, isNotEmpty);
  expect(result.options, isNotEmpty);
});
```

- [ ] **步骤 3：实现 EnginePaths 与 YtDlpAdapter**

`EnginePaths` 职责：
- Windows：可执行文件优先 `assets` 解压目录或 `app` 旁 `bin/yt-dlp.exe`、`bin/ffmpeg.exe`；默认保存目录 `%USERPROFILE%\Downloads\VideoDownloader`
- Android：应用支持目录下 `bin/yt-dlp`、`ffmpeg`；默认保存目录用 `getExternalStoragePublicDirectory` 等价（path_provider 下载目录）
- `ensureReady()`：文件存在且（Android）可执行；失败抛出带用户文案的异常

`YtDlpAdapter` 方法：
- `Future<String?> version()`
- `Future<ParseResult> parse(String url, {String? cookiePath})`  
  参数示例：`[ytDlp, '-J', '--no-playlist', url]` + 可选 `--cookies`
- `Stream<ProgressUpdate> download({required url, required outDir, required formatSelector, required bool subtitles, required bool thumbnail, String? cookiePath, required void Function(String filePath) onComplete})`  
  参数含：`-f`、`-o`、`--newline`、`--ffmpeg-location`、`--write-subs`/`--write-thumbnail`（按布尔）、断点续传默认开启
- `Future<void> cancel(int pid)` / 内部保存当前 `RunningProcess` 以便 pause

解析 JSON：用 `dart:convert`；`formats` 里收集 `height`；标题取 `title`。

- [ ] **步骤 4：测试通过并 Commit**

```powershell
flutter test test/engine/yt_dlp_adapter_test.dart
git add app/lib/engine app/test/engine
git commit -m "feat: add yt-dlp adapter with injectable process runner"
```

---

### 任务 6：TaskManager（队列、并发、暂停继续）

**文件：**
- 创建：`app/lib/services/task_manager.dart`
- 测试：`app/test/services/task_manager_test.dart`

- [ ] **步骤 1：编写失败测试（假 Adapter）**

覆盖：
1. `enqueueUrls` 非法 URL 不入库，合法 URL 进入 `parsing` 再 `awaitingSelection`
2. `confirmAndQueue` 后变为 `queued`/`downloading`，并发上限为 1 时第二条只 1 个 `downloading`
3. `pause` → `paused`；`resume` → 重新进入下载
4. `cancel` → `cancelled`
5. 引擎抛错 → `failed` 且 `errorMessage` 非空

- [ ] **步骤 2：实现 TaskManager**

职责摘要：
- 依赖 `TaskRepository`、`SettingsRepository`、`YtDlpAdapter`
- `ChangeNotifier`（配合 provider）
- 解析并发默认 2；下载并发读 settings（1–3）
- 启动时 `load()` 把 DB 中 `downloading` 纠正为 `paused` 或 `failed`（进程已死），然后 `notifyListeners`
- 方法：`submitUrls`、`confirmTask`、`pause`、`resume`、`cancel`、`retry`

- [ ] **步骤 3：测试通过并 Commit**

```powershell
flutter test test/services/task_manager_test.dart
git commit -m "feat: add TaskManager queue and lifecycle"
```

---

### 任务 7：UI 壳 + 三页主流程

**文件：**
- 修改：`app/lib/main.dart`
- 创建：`app/lib/app.dart`
- 创建：`app/lib/ui/shell_page.dart`
- 创建：`app/lib/ui/new_task/new_task_page.dart`
- 创建：`app/lib/ui/new_task/format_picker_sheet.dart`
- 创建：`app/lib/ui/tasks/task_list_page.dart`
- 创建：`app/lib/ui/tasks/task_tile.dart`
- 创建：`app/lib/ui/settings/settings_page.dart`
- 创建：`app/lib/services/permission_service.dart`
- 创建：`app/lib/services/open_path_service.dart`

- [ ] **步骤 1：main 初始化**

```dart
// Windows/Linux 桌面：sqfliteFfiInit + databaseFactoryFfi
// 创建 repositories、YtDlpAdapter、TaskManager
// MultiProvider + VideoDownloaderApp
```

- [ ] **步骤 2：Shell 三 Tab**

新建任务 | 任务列表 | 设置。中文文案；避免炫光效与紫色默认主题——使用简单的蓝灰中性色（`Color(0xFF1B4F72)` 主色即可）。

- [ ] **步骤 3：新建任务页**

- 多行 `TextField`（每行一 URL）
- 按钮「解析」→ `taskManager.submitUrls`
- 对 `awaitingSelection` 的任务弹出/展示 `FormatPickerSheet`（清晰度 + 字幕/封面开关）→ `confirmTask`
- 非法链接用 `SnackBar`：「无法识别链接」

- [ ] **步骤 4：任务列表页**

- `Consumer<TaskManager>` 列出任务
- 显示标题、站点、进度、速度、状态
- 按钮：暂停/继续/取消/重试
- 完成：调用 `OpenPathService`（Windows：`explorer /select, path`；Android：用 `file_picker` 不适用，改用 `Process` 不适用——使用 `open_filex` 或 `share_plus`；若不想加包，第一版用 `Process.run('explorer', ...)` 仅 Windows，Android 显示路径文本 + 复制）

为减少依赖：第一版 Android 完成态显示路径并「复制路径」；Windows 用 `Process.run('explorer', ['/select,', path])`。

- [ ] **步骤 5：设置页**

- 选择默认目录（`file_picker` getDirectoryPath）
- 并发 1–3
- 默认字幕/封面开关
- 导入 Cookie 文件（复制到应用支持目录并 `settings.cookieFilePath = ...`）
- 删除 Cookie
- 显示 `yt-dlp` 版本（`adapter.version()`）或「未找到引擎」

- [ ] **步骤 6：Android 权限**

`PermissionService.ensureStorage()`：Android 13+ 用 photos/videos 或 manage；若拒绝，下载前阻断并 SnackBar。在 `AndroidManifest.xml` 添加所需权限（按 permission_handler 文档与目标 SDK）。

- [ ] **步骤 7：手动跑通 UI（无引擎时）**

```powershell
cd app
flutter run -d windows
```
预期：三页可切换；无二进制时设置页显示引擎缺失，开始下载有明确提示。

- [ ] **步骤 8：Commit**

```powershell
git add app/lib app/android app/windows
git commit -m "feat: add app shell, new task, list, and settings UI"
```

---

### 任务 8：Windows 引擎获取脚本与本地下载验收

**文件：**
- 创建：`app/scripts/fetch_engines_windows.ps1`
- 修改：`README.md`
- 创建：`app/assets/bin/README.txt`（说明勿提交体积巨大的二进制到 git，本地放入路径）

- [ ] **步骤 1：编写 fetch 脚本**

脚本将 `yt-dlp.exe` 与 `ffmpeg.exe`（或 ffmpeg 套件中的 exe）下载到 `app/bin/`（或 `EnginePaths` 约定目录）。使用 yt-dlp 官方 release 与 BtbN/ffmpeg builds 等可信来源；脚本内写死校验或提示用户手动放置。

- [ ] **步骤 2：EnginePaths 指向该目录**

开发模式：`File(Directory.current.path)/bin/yt-dlp.exe` 或与可执行文件同级 `data/flutter_assets` 旁的 `bin`。发布模式：与 `video_downloader.exe` 同级的 `bin\`。

- [ ] **步骤 3：真机验收（Windows）**

1. 运行 fetch 脚本  
2. `flutter run -d windows`  
3. 公开 B站链接：解析 → 选清晰度 → 下载完成  
4. 公开 YouTube 链接：同上  
5. 批量 3 条：并发=1 时顺序下载  
6. 下载中暂停再继续  
7. 勾选字幕/封面：有则落盘，无则任务仍成功  

- [ ] **步骤 4：Commit（不含 exe）**

```powershell
git add app/scripts app/assets/bin/README.txt README.md app/lib/engine/engine_paths.dart
git commit -m "chore: add Windows engine fetch script and path wiring"
```

---

### 任务 9：Android 引擎接入与降级

**文件：**
- 创建：`app/scripts/fetch_engines_android.md`（步骤说明：将 arm64 yt-dlp/ffmpeg 放到 jniLibs 或应用 files/bin 并 chmod）
- 修改：`app/lib/engine/engine_paths.dart`
- 修改：`app/android/app/src/main/AndroidManifest.xml`

- [ ] **步骤 1：实现首次启动解压/复制二进制到 `applicationSupportDirectory/bin`**

若资产中无二进制：`ensureReady()` 返回明确错误：「当前设备缺少下载引擎，请使用 Windows 版或等待后续更新」。

- [ ] **步骤 2：打 APK**

```powershell
cd app
flutter build apk --release
```
预期：产出 `build/app/outputs/flutter-apk/app-release.apk`。

- [ ] **步骤 3：真机或模拟器验收**

- 有引擎：至少 1 条 YouTube 或 B站链路可完成或给出 Cookie/网络类可读错误  
- 无引擎：不白屏，设置与下载入口均提示降级文案  

- [ ] **步骤 4：Commit**

```powershell
git commit -m "feat: Android engine path and graceful degrade"
```

---

### 任务 10：README、合规说明与发布清单

**文件：**
- 修改：仓库根 `README.md`
- 创建：`THIRD_PARTY_NOTICES.md`（yt-dlp、ffmpeg、Flutter 许可证提示）

- [ ] **步骤 1：撰写 README 必备节**

必须包含：
- 项目用途（个人/朋友侧载）
- 合规：仅下载有权保存的内容；遵守平台条款；非破解工具
- Windows：如何运行 fetch 脚本、如何启动
- Android：如何安装 APK、权限、引擎限制说明
- Cookie：Netscape 格式如何导出与导入
- 支持站点：B站/YouTube 优先；抖音/快手尽力
- 明确不做 iOS

- [ ] **步骤 2：发布检查清单（写入 README）**

- [ ] Windows 绿色包：exe + bin/yt-dlp + bin/ffmpeg  
- [ ] Android APK 签名  
- [ ] 无密钥/Cookie 样例进仓库  

- [ ] **步骤 3：Commit & Push**

```powershell
git add README.md THIRD_PARTY_NOTICES.md
git commit -m "docs: add usage, compliance, and third-party notices"
git push
```

---

## 规格覆盖自检

| 规格条目 | 任务 |
|----------|------|
| Flutter Windows + Android | 1, 7, 8, 9 |
| 本地下载 yt-dlp/ffmpeg | 5, 8, 9 |
| B站/YouTube 必须、抖音/快手尽力 | 2, 3(error_mapper), 8 验收 |
| 选清晰度 / 批量 / 进度暂停继续 | 3, 5, 6, 7 |
| 字幕封面 / Cookie | 5, 6, 7 |
| SQLite 持久化 | 4, 6 |
| 错误文案与权限 | 3, 7 |
| 打包分发与 README | 8, 9, 10 |
| 不做 iOS / 不上架 | README 写明 |

**占位符扫描：** 无 TODO/待定步骤；Android 二进制获取用独立说明文件承载具体 URL，以免计划内链接过期——实现时按 yt-dlp release 页最新资产填写。

**类型一致性：** `TaskStatus`、`DownloadTask`、`FormatOption`、`ParseResult`、`ProgressUpdate`、`AppSettings` 在任务 2–6 中名称固定；UI 只依赖 `TaskManager` 与上述模型。

---

## 执行交接

计划已保存到 `docs/superpowers/plans/2026-08-02-video-downloader.md`。两种执行方式：

1. **子代理驱动（推荐）** — 每个任务调度一个新的子代理，任务间进行审查，快速迭代  
2. **内联执行** — 在当前会话中使用 executing-plans 执行任务，批量执行并设有检查点  

选哪种方式？
