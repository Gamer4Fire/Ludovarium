@echo off
setlocal
cd /d "%~dp0"
if exist "Current\Ludovarium.exe" cd Current
if not exist "Ludovarium.exe" (
  echo The private release is missing. Extract the entire archive first.
  pause
  exit /b 1
)
if /I "%~1"=="--verify" (
  "%CD%\Ludovarium.exe" --headless --fixed-fps 60 --quit-after 1600 -- location=hawthorn location-test
  exit /b
)
if /I "%~1"=="nadir" (
  start "" "%CD%\Ludovarium.exe" -- location=nadir
  exit /b
)
if /I "%~1"=="toll" (
  start "" "%CD%\Ludovarium.exe" -- story=toll
  exit /b
)
if /I "%~1"=="flux" (
  start "" "%CD%\Ludovarium.exe" -- story=flux
  exit /b
)
if /I "%~1"=="deadband" (
  start "" "%CD%\Ludovarium.exe" -- story=deadband
  exit /b
)
start "" "%CD%\Ludovarium.exe" -- location=hawthorn
