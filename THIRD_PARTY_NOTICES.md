# 第三方组件说明

本项目运行时可能捆绑或调用以下第三方软件，请在分发安装包时一并告知使用者：

## Flutter / Dart

- 许可：BSD 风格（见 Flutter 官方仓库）
- 用途：跨端 UI 与运行时

## yt-dlp

- 项目：https://github.com/yt-dlp/yt-dlp
- 许可：Unlicense（以官方仓库为准）
- 用途：解析与下载音视频流

## FFmpeg

- 项目：https://ffmpeg.org / https://github.com/BtbN/FFmpeg-Builds
- 许可：GPL / LGPL（取决于构建配置；本仓库 Windows 脚本默认拉取 BtbN GPL shared 构建）
- 用途：音视频合并与转码相关处理

分发含 ffmpeg 的二进制包时，请遵守对应许可证的源码提供与声明义务。
