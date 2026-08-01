# Video Downloader

跨端（Windows + Android）本地下载工具：Flutter UI + yt-dlp / ffmpeg。

## 合规

本项目仅供个人与小范围朋友合法用途。请遵守当地法律法规及各网站服务条款。禁止下载无权保存的内容。本工具不是破解会员或去水印商用方案。

## 开发（Windows）

1. 安装 [Flutter](https://docs.flutter.dev/get-started/install/windows) 3.x，并建议开启 Windows「开发人员模式」（symlink）。
2. 进入工程：

```powershell
cd app
flutter pub get
```

3. 下载引擎到 `app/bin/`（不要提交到 git）：

```powershell
powershell -ExecutionPolicy Bypass -File scripts/fetch_engines_windows.ps1
```

4. 运行：

```powershell
flutter run -d windows
```

## 支持站点

- 优先：B站、YouTube  
- 尽力：抖音、快手（失败时会提示「暂不可用」）  
- 暂不做 iOS  

## Cookie

设置页可导入 Netscape 格式 Cookie 文件，用于需要登录的公开接口内容。Cookie 仅存本机。

更完整的发布说明见后续 `THIRD_PARTY_NOTICES.md`（任务 10）。
