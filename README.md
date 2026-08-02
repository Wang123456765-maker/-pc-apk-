# Video Downloader

跨端（Windows + Android）本地下载工具：Flutter UI + yt-dlp / ffmpeg。

开发分支工作区示例：`feature/video-downloader`。

## 合规

- 仅供个人与小范围朋友合法用途（侧载安装包）。
- 请遵守当地法律法规及各网站服务条款。
- 禁止下载无权保存的内容；本工具不是破解会员或去水印商用方案。
- 不上架应用商店（第一版）。

## 支持站点

| 站点 | 目标 |
|------|------|
| B站 / YouTube | 优先保证公开视频 |
| **抖音** | **正式支持**：可粘贴分享文案 / `v.douyin.com` 短链；**强烈建议导入 Cookie** |
| 快手 | 尽力支持 |
| iOS | 明确不做 |

### 抖音使用要点

1. 分享页复制链接（可整段文案粘贴）。
2. 浏览器登录 [抖音网页版](https://www.douyin.com) 后，用扩展导出 Netscape `cookies.txt`，在应用「设置」中导入。
3. 无 Cookie 或 Cookie 过期时，解析常会失败。

## Windows 使用

1. 安装 [Flutter 3.x](https://docs.flutter.dev/get-started/install/windows)，建议开启「开发人员模式」。
2. 获取代码后：

```powershell
cd app
flutter pub get
powershell -ExecutionPolicy Bypass -File scripts/fetch_engines_windows.ps1
flutter run -d windows
```

3. 引擎位于 `app/bin/`（**不要提交**到 git）。发布绿色包时将 `video_downloader.exe` 与 `bin\` 一并打包。

### Cookie

设置页导入 Netscape 格式 Cookie 文件（浏览器扩展导出）。仅存本机，可删除。

## Android

```powershell
cd app
flutter build apk --release
```

需要本机已配置 Android SDK（`ANDROID_HOME`）。若未安装 SDK，无法产出 APK。

当前默认：**无内置 yt-dlp 时降级提示**，不崩溃。进阶接入见 `app/scripts/fetch_engines_android.md`。

首次运行需授予存储相关权限。

## 发布检查清单

- [ ] Windows：exe + `bin/yt-dlp.exe` + `bin/ffmpeg.exe`（及所需 DLL）
- [ ] Android：签名 APK（需本机 SDK）
- [ ] 仓库中无 Cookie 样例、无引擎大文件
- [ ] 附带本 README 与 `THIRD_PARTY_NOTICES.md`

## 架构摘要

`UI` → `TaskManager` → `YtDlpAdapter` → 本地文件；任务与设置使用 SQLite。

设计规格：`docs/superpowers/specs/2026-08-02-video-downloader-design.md`  
实现计划：`docs/superpowers/plans/2026-08-02-video-downloader.md`
