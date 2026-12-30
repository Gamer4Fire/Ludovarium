$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot/.."
New-Item -ItemType Directory -Force cpu-build,deps | Out-Null
$mesa='https://github.com/pal1000/mesa-dist-win/releases/download/26.3.3/mesa3d-26.3.3-release-msvc.7z'
if (!(Test-Path deps/mesa.7z)) {
 curl.exe -fSL $mesa -o deps/mesa.7z
 if ($LASTEXITCODE) { throw "Download failed" }
}
if ((Get-FileHash deps/mesa.7z).Hash -ne '13e1eac06eae95235d9fc539479e76249aae620073db2a9f3724c25a4d92f48c') {throw "Mesa archive mismatch"}
& 'C:\Program Files\7-Zip\7z.exe' e deps/mesa.7z -y -ocpu-build x64/vulkan_lvp.dll
if ($LASTEXITCODE -or (Get-FileHash cpu-build/vulkan_lvp.dll).Hash -ne 'ED45681AAC43C34082C5DF6C700C24E0B9482E8A7C7C960328E9608F6AB808DD') {throw "Driver extraction failed"}
'{"file_format_version":"1.0.0","ICD":{"library_path":".\\vulkan_lvp.dll","api_version":"1.3.0"}}' | Set-Content -Encoding ascii cpu-build/lvp.json
$godot='C:\Games\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64_console.exe'
& $godot --path game --headless --export-release Alderwick ../cpu-build/Alderwick.exe
if ($LASTEXITCODE) {throw 'Export failed'}
Copy-Item tools/cpu-bench.ps1,tools/Start-CPU.cmd,dist/Godot-notices.txt,dist/godot-cpp-license.txt,CPU.md cpu-build/
Get-FileHash cpu-build/Alderwick.pck,cpu-build/Alderwick.exe,cpu-build/world.dll,cpu-build/vulkan_lvp.dll | Select-Object Hash,Path
