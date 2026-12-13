@echo off
setlocal
cd /d "%~dp0"
if not exist "World-of-Wizardry-Online-10.0.exe" goto incomplete
if not exist "World-of-Wizardry-Online-10.0.pck" goto incomplete
start "" "%~dp0World-of-Wizardry-Online-10.0.exe" -- --free-flight
exit /b
:incomplete
echo Extract the entire World-of-Wizardry-Online-10.0 folder before starting Free Flight.
pause
exit /b 1
