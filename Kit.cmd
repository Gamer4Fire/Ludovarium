@echo off
cd /d "%~dp0"
if exist Current\Ludovarium.exe cd Current
if /I "%~1"=="--verify" (
  "%CD%\Ludovarium.exe" --headless --quit-after 180 -- kit kit-smoke
  exit /b
)
start "" "%CD%\Ludovarium.exe" -- kit
