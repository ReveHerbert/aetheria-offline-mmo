@echo off
setlocal
cd /d "%~dp0"
if not exist "Oriveldra-Online-10.0.11.exe" goto incomplete
if not exist "Oriveldra-Online-10.0.11.pck" goto incomplete
start "" "%~dp0Oriveldra-Online-10.0.11.exe" -- --free-flight
exit /b
:incomplete
echo Extract the entire Oriveldra-Online-10.0.11 folder before starting Free Flight.
pause
exit /b 1
