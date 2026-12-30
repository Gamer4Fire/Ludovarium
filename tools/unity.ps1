$p=Start-Process 'C:\Program Files\Unity\Hub\Editor\6000.4.3f1\Editor\Unity.exe' -WindowStyle Hidden -PassThru -ArgumentList "-batchmode -nographics -quit -projectPath `"$pwd/fixtures/Unity`" -executeMethod RoadProbe.Export -logFile `"$pwd/unity.log`""
if (!$p.WaitForExit(90000)) {throw 'Unity timeout'}
if ($p.ExitCode -or !(Test-Path fixtures/probe.obj)) {throw 'See unity.log'}
Copy-Item fixtures/probe.obj fixtures/import/probe.obj
$engine='C:\Games\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64_console.exe'
& $engine --headless --path fixtures/import --import
if ($LASTEXITCODE) {throw 'Import failed'}
& $engine --headless --path fixtures/import --script check.gd
if ($LASTEXITCODE) {throw 'Geometry mismatch'}
