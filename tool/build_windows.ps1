# Builds the Windows release package into dist\:
#   PlayTier-<version>-windows-x64.zip
# Run from the project root in PowerShell on a Windows PC:
#   powershell -ExecutionPolicy Bypass -File tool\build_windows.ps1
#   ... tool\build_windows.ps1 -WithConfig   # personal build: config.json
#                                            # keys as defaults (never publish)
# Public packages are built WITHOUT config.json: every user enters their
# own API keys on first launch.
param([switch]$WithConfig)
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$defines = @()
if ($WithConfig) {
  if (-not (Test-Path 'config.json')) { throw '-WithConfig: config.json not found.' }
  $defines = @('--dart-define-from-file=config.json')
}

$version = (Select-String -Path 'pubspec.yaml' -Pattern '^version:\s*([0-9.]+)').Matches[0].Groups[1].Value
$name = "PlayTier-$version-windows-x64"
$dist = Join-Path $root 'dist'
$stage = Join-Path $root "build\package\$name"

flutter build windows --release @defines
if ($LASTEXITCODE -ne 0) { throw 'flutter build windows failed.' }

if (Test-Path $stage) { Remove-Item -Recurse -Force $stage }
New-Item -ItemType Directory -Force -Path $stage, $dist | Out-Null
Copy-Item -Recurse -Path 'build\windows\x64\runner\Release\*' -Destination $stage

# Visual C++ runtime next to the .exe (app-local deployment), so the app
# also starts on PCs without the "Microsoft Visual C++ Redistributable".
foreach ($dll in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') {
  $source = Join-Path $env:WINDIR "System32\$dll"
  if (Test-Path $source) { Copy-Item $source $stage }
  else { Write-Warning "$dll not found: users may need the VC++ Redistributable." }
}

$zip = Join-Path $dist "$name.zip"
if (Test-Path $zip) { Remove-Item $zip }
Compress-Archive -Path $stage -DestinationPath $zip

$hash = (Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
"$hash  $name.zip" | Out-File -Encoding ascii (Join-Path $dist "SHA256SUMS-windows.txt")
Write-Host "Package: $zip"
