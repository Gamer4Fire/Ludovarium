$ErrorActionPreference='Stop'
Copy-Item tools/measure.ps1,dist/Godot-notices.txt,dist/godot-cpp-license.txt town-build/
Set-Location town-build
@('Alderwick.exe','Alderwick.pck','world.dll') | ForEach-Object { (Get-FileHash $_).Hash+' '+$_ } | Set-Content hashes.txt
Set-Location ..
Copy-Item tools/Benchmark.cmd,tools/Low.cmd,TOWN.md town-build/
