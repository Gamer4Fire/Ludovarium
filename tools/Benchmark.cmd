@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -File ".\measure.ps1"
if errorlevel 1 echo Benchmark failed - check the log.
pause
