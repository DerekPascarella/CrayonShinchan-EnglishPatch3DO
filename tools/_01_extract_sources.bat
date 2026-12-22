@echo off
setlocal
cd /d "%~dp0" || exit /b 1
perl custom_tools\misc\build.pl 1
set "result=%errorlevel%"
if /i not "%~1"=="--no-pause" pause
exit /b %result%
