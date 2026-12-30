@echo off
setlocal
cd /d "%~dp0"
if not exist "vulkan_lvp.dll" goto missing
if not exist "lvp.json" goto missing
set "VK_DRIVER_FILES=%CD%\lvp.json"
set "SIZE=1280x720"
if "%1"=="540" set "SIZE=960x540"
if "%1"=="900" set "SIZE=1600x900"
if "%1"=="1080" set "SIZE=1920x1080"
if "%1"=="480" set "SIZE=854x480"
if "%1"=="360" set "SIZE=640x360"
if "%1"=="720" set "SIZE=1280x720"
start "" /wait "Alderwick.exe" --resolution %SIZE% --rendering-method mobile --rendering-driver vulkan --log-file "%CD%\play.log" -- cpu diffuse
findstr /i "llvmpipe" play.log >nul
if errorlevel 1 (
  echo Renderer not confirmed. Check play.log.
  pause
)
exit /b
:missing
echo CPU driver missing. See CPU.md for setup.
pause

