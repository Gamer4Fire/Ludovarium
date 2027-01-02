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
  "%CD%\Ludovarium.exe" --headless --fixed-fps 60 --quit-after 1600 -- location=nightbook location-test quest-input
  exit /b
)
if /I "%~1"=="lifepod" (
  start "" "%CD%\Ludovarium.exe" -- location=lifepod
  exit /b
)
if /I "%~1"=="copse" (
  start "" "%CD%\Ludovarium.exe" -- location=copse
  exit /b
)
if /I "%~1"=="yard" (
  start "" "%CD%\Ludovarium.exe" -- location=yard
  exit /b
)
if /I "%~1"=="glade" (
  start "" "%CD%\Ludovarium.exe" -- location=glade
  exit /b
)
if /I "%~1"=="depot" (
  start "" "%CD%\Ludovarium.exe" -- location=depot
  exit /b
)
if /I "%~1"=="briar" (
  start "" "%CD%\Ludovarium.exe" -- location=briar
  exit /b
)
if /I "%~1"=="lockdown" (
  start "" "%CD%\Ludovarium.exe" -- location=lockdown
  exit /b
)
if /I "%~1"=="ashvault" (
  start "" "%CD%\Ludovarium.exe" -- location=ashvault
  exit /b
)
if /I "%~1"=="coolant" (
  start "" "%CD%\Ludovarium.exe" -- location=coolant
  exit /b
)
if /I "%~1"=="thorns" (
  start "" "%CD%\Ludovarium.exe" -- location=thorns
  exit /b
)
if /I "%~1"=="quarantine" (
  start "" "%CD%\Ludovarium.exe" -- location=quarantine
  exit /b
)
if /I "%~1"=="vellum" (
  start "" "%CD%\Ludovarium.exe" -- location=vellum
  exit /b
)
if /I "%~1"=="beacon" (
  start "" "%CD%\Ludovarium.exe" -- location=beacon
  exit /b
)
if /I "%~1"=="scribe" (
  start "" "%CD%\Ludovarium.exe" -- location=scribe
  exit /b
)
if /I "%~1"=="signal" (
  start "" "%CD%\Ludovarium.exe" -- location=signal
  exit /b
)
if /I "%~1"=="guildhall" (
  start "" "%CD%\Ludovarium.exe" -- location=guildhall
  exit /b
)
if /I "%~1"=="outpost" (
  start "" "%CD%\Ludovarium.exe" -- location=outpost
  exit /b
)
if /I "%~1"=="kettle" (
  start "" "%CD%\Ludovarium.exe" -- location=kettle
  exit /b
)
if /I "%~1"=="relay" (
  start "" "%CD%\Ludovarium.exe" -- location=relay
  exit /b
)
if /I "%~1"=="windfall" (
  start "" "%CD%\Ludovarium.exe" -- location=windfall
  exit /b
)
if /I "%~1"=="lastmile" (
  start "" "%CD%\Ludovarium.exe" -- location=lastmile
  exit /b
)
if /I "%~1"=="hawthorn" (
  start "" "%CD%\Ludovarium.exe" -- location=hawthorn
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
start "" "%CD%\Ludovarium.exe" -- location=nightbook
