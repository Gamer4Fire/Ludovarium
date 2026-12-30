param([switch]$Reimport,[switch]$Compare)
$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot/.."
if ($Reimport) {
 ./tools/motion.ps1
 if ($LASTEXITCODE) {throw "Motion conversion failed"}
}
if ($Compare) {
 ./tools/unity-motion.ps1
 ./tools/unreal.ps1
 if ($LASTEXITCODE) {throw "UE probe failed"}
}
if ($Reimport) {
 ./tools/props.ps1
 if ($LASTEXITCODE) {throw "Prop conversion failed"}
}
foreach ($asset in 'Walker','Barrel','Spring','Tree','Crate','Cart') {
 if (!(Test-Path "game/private/$asset.glb")) {throw 'Run with -Reimport on the asset owner workstation'}
}
./verify.ps1
New-Item -ItemType Directory -Force town-build | Out-Null
$godot='C:\Games\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64_console.exe'
cmd.exe /c "$godot --headless --path game --quit-after 1500 res://town.tscn -- town-test > results/town-test.txt"
if ($LASTEXITCODE -or !(Select-String -Path results/town-test.txt -Pattern 'TOWN failures=0')) {throw 'Town tests failed'}
& $godot --headless --path game --export-release Alderwick ../town-build/Alderwick.exe
if ($LASTEXITCODE) {throw "Export failed"}
./tools/stage.ps1
