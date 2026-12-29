$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
if (-not [Environment]::Is64BitOperatingSystem -or $env:PROCESSOR_ARCHITECTURE -ne 'AMD64') { throw 'Use Windows x64 PowerShell' }
$env:Path = "$env:SystemRoot\System32;$env:SystemRoot;$env:SystemRoot\System32\WindowsPowerShell\v1.0"
$env:PYTHONHOME = $null
$env:PYTHONPATH = $null
$base = Join-Path $env:LOCALAPPDATA 'EarScenePreview'
$dest = Join-Path $base 'v0.3.0-preview.1'
if (Test-Path -LiteralPath $dest) {
    if ((Get-Content -LiteralPath "$dest\.release" -Raw).Trim() -ne '17d20707a05afe05d8db59c39fa6c774bad4f71e8db0e3bf178ec7c43e4842a4') { throw 'Different release present' }
    & "$dest\earscene.cmd" doctor
    exit $LASTEXITCODE
}
$tmp = Join-Path $base ([guid]::NewGuid().ToString('N').Substring(0,8))
$stage = Join-Path $tmp 'r'
New-Item -ItemType Directory -Path $stage -Force | Out-Null
function Get-VerifiedFile($Url,$Digest,$File) {
    $target = Join-Path $tmp $File
    & curl.exe --proto '=https' --proto-redir '=https' -fsSL --retry 2 --connect-timeout 20 --max-time 600 $Url -o $target
    if ($LASTEXITCODE -ne 0 -or (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash -ne $Digest) { throw "Download or SHA-256 failed: $File" }
}
try {
    Get-VerifiedFile 'https://github.com/aderan/englishlearn-builder/releases/download/v0.3.0-preview.1/earscene.zip' '17d20707a05afe05d8db59c39fa6c774bad4f71e8db0e3bf178ec7c43e4842a4' 'tool.zip'
    Get-VerifiedFile 'https://github.com/astral-sh/python-build-standalone/releases/download/20261215/cpython-3.12.16%2B20261215-x86_64-pc-windows-msvc-install_only_stripped.tar.gz' '51ce1061f62891598a63d3adefd55d4e6381ac82f2d2dbc7fe352511789831da' 'python.tar.gz'
    Get-VerifiedFile 'https://www.gyan.dev/ffmpeg/builds/packages/ffmpeg-9.0.2-essentials_build.zip' '60f467265b1e312373dbcd92200c2618a74850f98d3d078e94296bb3fa2047ba' 'ffmpeg.zip'
    tar.exe -xzf "$tmp\python.tar.gz" -C $stage
    if ($LASTEXITCODE) { throw 'Python unpack failed' }
    Expand-Archive -LiteralPath "$tmp\tool.zip" -DestinationPath "$stage\tool"
    Expand-Archive -LiteralPath "$tmp\ffmpeg.zip" -DestinationPath "$tmp\tools"
    Move-Item -LiteralPath "$tmp\tools\ffmpeg-9.0.2-essentials_build\bin" -Destination "$stage\bin"
    $py = "$stage\python\python.exe"
    & $py -Im pip --isolated --disable-pip-version-check install --no-cache-dir --no-input --only-binary=:all: --require-hashes --timeout 60 --retries 2 -r "$stage\tool\requirements\asr-windows-x64.lock"
    if ($LASTEXITCODE) { throw 'Runtime dependency installation failed' }
    & $py -IBc 'import faster_whisper, jsonschema, pydantic, typer'
    if ($LASTEXITCODE) { throw 'ASR check failed' }
    @'
@echo off
setlocal
set "PATH=%~dp0bin;%SystemRoot%\System32;%SystemRoot%"
set "PYTHONPATH="
set "PYTHONHOME="
set "PYTHONNOUSERSITE=1"
set "PYTHONUTF8=1"
set "HF_HOME=%~dp0models"
set "HF_HUB_CACHE=%~dp0models\hub"
set "HF_HUB_OFFLINE="
if not defined EARSCENE_DATA set "EARSCENE_DATA=%~dp0data"
"%~dp0python\python.exe" -X utf8 -IB "%~dp0tool\earscene.pyc" %*
exit /b %errorlevel%
'@ | Set-Content -LiteralPath "$stage\earscene.cmd" -Encoding ASCII
    '17d20707a05afe05d8db59c39fa6c774bad4f71e8db0e3bf178ec7c43e4842a4' | Set-Content -LiteralPath "$stage\.release" -Encoding ASCII
    [System.IO.Directory]::Move($stage,$dest)
    & "$dest\earscene.cmd" doctor
    if ($LASTEXITCODE) { throw 'Doctor failed' }
} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force
}
