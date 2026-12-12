@echo off
setlocal
cd /d "%~dp0"
if not exist "Stillwater-6.0.exe" goto incomplete
if not exist "Stillwater-6.0.pck" goto incomplete
start "" "%~dp0Stillwater-6.0.exe" -- --free-flight
exit /b
:incomplete
echo Extract the entire Stillwater-6.0-Nocturne folder before starting Free Flight.
pause
exit /b 1

