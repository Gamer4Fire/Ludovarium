param([switch]$Art)
$ErrorActionPreference='Stop'
$godot='C:\Games\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64_console.exe'
function Invoke-Engine {
 & $godot --headless --path game @args
 if ($LASTEXITCODE) {throw "Godot failed $args"}
}
if ($Art) {
 & 'C:\Program Files\Blender Foundation\Blender 5.1\blender.exe' -b -t 4 --factory-startup --python-exit-code 1 -P fixtures/art.py
 if ($LASTEXITCODE) {throw 'Blender failed'}
}
New-Item -ItemType Directory -Force dist,results | Out-Null
Invoke-Engine --import
Invoke-Engine --script ../tools/notices.gd
Copy-Item deps/godot-cpp/LICENSE.md dist/godot-cpp-license.txt
cmd.exe /c "$godot --headless --path game --quit-after 5 -- test > results/regression.txt"
$report=Get-Content results/regression.txt
if ($LASTEXITCODE -or !($report -match "REGRESSION failures=0")) {throw "Regression failed"}
Invoke-Engine --export-release Windows ../dist/Ember.exe
foreach ($name in 'Ember.exe','Ember.pck','world.dll','Godot-notices.txt') {
 if (!(Test-Path dist/$name)) {throw "Missing $name"}
}
