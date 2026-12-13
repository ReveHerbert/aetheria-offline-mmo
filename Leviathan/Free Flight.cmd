@echo off
setlocal
cd /d "%~dp0"
if not exist "Stillwater-7.0.23.exe" goto incomplete
if not exist "Stillwater-7.0.23.pck" goto incomplete
start "" "%~dp0Stillwater-7.0.23.exe" -- --free-flight
exit /b
:incomplete
echo Extract the entire Stillwater-7.0.23 folder before starting Free Flight.
pause
exit /b 1
