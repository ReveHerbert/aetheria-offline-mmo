@echo off
setlocal EnableExtensions DisableDelayedExpansion
if not exist "%~dp0Aetheria.exe" goto missing_game
if not exist "%~dp0Aetheria.pck" goto missing_game

set "AETHERIA_STANDARD_APPDATA=%APPDATA%"
set "APPDATA=%~dp0Player data\Roaming"
set "LOCALAPPDATA=%~dp0Player data\Local"
set "TEMP=%~dp0Player data\Temp"
set "TMP=%TEMP%"

rem Stage a complete save before its first rename into the portable profile.
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -NonInteractive -Command ^
  "$ErrorActionPreference = 'Stop'; try {" ^
  "  $gameFolder = 'Godot\app_userdata\Aetheria Dragonsong';" ^
  "  $portable = Join-Path $env:APPDATA $gameFolder;" ^
  "  foreach ($dir in @($env:APPDATA, $env:LOCALAPPDATA, $env:TEMP, $portable)) {" ^
  "    [IO.Directory]::CreateDirectory($dir) | Out-Null;" ^
  "    $probe = Join-Path $dir ([Guid]::NewGuid().ToString() + '.tmp');" ^
  "    [IO.File]::Open($probe, 'CreateNew', 'Write', 'None').Dispose(); [IO.File]::Delete($probe);" ^
  "  }" ^
  "  $save = Join-Path $portable 'lysmer.cfg';" ^
  "  if ($env:AETHERIA_STANDARD_APPDATA -and -not [IO.File]::Exists($save)) {" ^
  "    $original = Join-Path (Join-Path $env:AETHERIA_STANDARD_APPDATA $gameFolder) 'lysmer.cfg';" ^
  "    if ([IO.File]::Exists($original)) {" ^
  "      $staged = Join-Path $portable ([Guid]::NewGuid().ToString() + '.tmp');" ^
  "      try {" ^
  "        [IO.File]::Copy($original, $staged);" ^
  "        try { [IO.File]::Move($staged, $save) }" ^
  "        catch [IO.IOException] { if (-not [IO.File]::Exists($save)) { throw } }" ^
  "      } finally { [IO.File]::Delete($staged) }" ^
  "    }" ^
  "  }" ^
  "} catch { [Console]::Error.WriteLine('Could not prepare Player data: ' + $_.Exception.Message); exit 1 }"
if errorlevel 1 goto setup_failed

"%~dp0Aetheria.exe" %*
exit /b %errorlevel%

:missing_game
echo Extract Play Portable.cmd, Aetheria.exe and Aetheria.pck into the same folder. 1>&2
exit /b 1

:setup_failed
echo Portable launch requires write access to the Player data folder beside Aetheria.exe. 1>&2
exit /b 1
