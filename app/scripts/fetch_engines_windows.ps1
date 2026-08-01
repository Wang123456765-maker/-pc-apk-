# Downloads yt-dlp.exe and ffmpeg.exe into app/bin for local development / packaging.
# Run from repo or app directory: powershell -ExecutionPolicy Bypass -File app/scripts/fetch_engines_windows.ps1

$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$AppDir = Split-Path -Parent $ScriptDir
$BinDir = Join-Path $AppDir "bin"
New-Item -ItemType Directory -Force -Path $BinDir | Out-Null

$YtDlpUrl = "https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp.exe"
$YtDlpPath = Join-Path $BinDir "yt-dlp.exe"

Write-Host "Downloading yt-dlp -> $YtDlpPath"
Invoke-WebRequest -Uri $YtDlpUrl -OutFile $YtDlpPath -UseBasicParsing

# Official Windows builds from BtbN (essentials, shared, master latest)
$FfmpegZipUrl = "https://github.com/BtbN/FFmpeg-Builds/releases/download/latest/ffmpeg-master-latest-win64-gpl-shared.zip"
$ZipPath = Join-Path $env:TEMP "ffmpeg-win64.zip"
$ExtractDir = Join-Path $env:TEMP "ffmpeg-win64-extract"

Write-Host "Downloading ffmpeg zip..."
Invoke-WebRequest -Uri $FfmpegZipUrl -OutFile $ZipPath -UseBasicParsing

if (Test-Path $ExtractDir) { Remove-Item -Recurse -Force $ExtractDir }
Expand-Archive -Path $ZipPath -DestinationPath $ExtractDir -Force

$ffmpegExe = Get-ChildItem -Path $ExtractDir -Recurse -Filter "ffmpeg.exe" | Select-Object -First 1
if (-not $ffmpegExe) {
  throw "ffmpeg.exe not found in downloaded archive"
}

Copy-Item -Force $ffmpegExe.FullName (Join-Path $BinDir "ffmpeg.exe")

# Copy companion DLLs next to ffmpeg if present (shared build)
$ffmpegDir = $ffmpegExe.Directory.FullName
Get-ChildItem -Path $ffmpegDir -Filter "*.dll" | ForEach-Object {
  Copy-Item -Force $_.FullName (Join-Path $BinDir $_.Name)
}

Write-Host "Done. Engines in: $BinDir"
Get-ChildItem $BinDir | Format-Table Name, Length
Write-Host "Do NOT commit large binaries to git. Keep them local or attach in release packages only."
