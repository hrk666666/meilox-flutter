# Builds the Windows release and packs a portable ("green") zip.
#
# Run from the repository root on Windows with Flutter on PATH:
#   powershell -ExecutionPolicy Bypass -File scripts\build_windows.ps1
#
# Output: dist\meilox-windows-x64-portable.zip
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

flutter pub get
flutter build windows --release

$release = Join-Path $root 'build\windows\x64\runner\Release'
$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Force -Path $dist | Out-Null
$zip = Join-Path $dist 'meilox-windows-x64-portable.zip'
if (Test-Path $zip) { Remove-Item $zip }

# Portable layout: meilox.exe, flutter_windows.dll, data\, plugins\ alongside.
Compress-Archive -Path (Join-Path $release '*') -DestinationPath $zip -Force
Write-Host "Portable build: $zip"
