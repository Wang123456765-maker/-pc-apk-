# Android 引擎（arm64）说明

第一版策略：**有引擎则下载，无引擎则明确降级提示**（不允许白屏崩溃）。

## 为何困难

移动端运行完整 `yt-dlp` 需要可执行二进制与解释环境，体积与权限限制较大。朋友侧载场景下，优先保证 Windows 完整能力；Android 尽力支持。

## 可选接入步骤（进阶）

1. 准备 `arm64-v8a` 可用的 `yt-dlp` / `ffmpeg` 可执行文件（需自行评估来源与许可）。
2. 首次启动将文件复制到应用私有目录，例如：

   `{applicationSupportDirectory}/bin/yt-dlp`  
   `{applicationSupportDirectory}/bin/ffmpeg`

3. 使用 `PlatformEnginePaths(binDir: thatPath)` 注入路径（可在 `main.dart` 的 Android 分支扩展）。
4. 确保文件具备执行权限（`chmod +x`）。

## 当前行为

若找不到引擎，`ensureReady()` 抛出用户可读错误；设置页显示「未找到引擎」；解析/下载不会静默失败。

## 构建 APK

```powershell
cd app
flutter build apk --release
```

产物：`build/app/outputs/flutter-apk/app-release.apk`
