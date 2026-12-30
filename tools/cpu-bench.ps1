param([string[]]$Cases=@('diffuse','900','1080'), [string]$Output='measurements')
$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
New-Item -ItemType Directory -Force $Output | Out-Null
function Get-Timing($sorted,$fraction){
 [math]::Round($sorted[[int][math]::Ceiling($sorted.Count*$fraction)-1]/1000,3)
}
foreach ($id in $Cases) {
 $size='640x360'
 $flags='cpu-walk cpu'
 switch ($id) {
 'reference' { $flags='cpu-walk' }
 'shadows' { $flags='cpu-walk near-shadows' }
 'optimized' {}
 'road' { $size='960x540'; $flags+=' original-road' }
 'diffuse' { $size='1280x720'; $flags+=' diffuse' }
 'repeat720' { $size='1280x720'; $flags+=' diffuse' }
 '900' { $size='1600x900'; $flags+=' diffuse' }
 '1080' { $size='1920x1080'; $flags+=' diffuse' }
 'fast-stress' { $size='1280x720'; $flags='stress quick cpu diffuse' }
 'diffuse540' { $size='960x540'; $flags+=' diffuse' }
 'diffuse-capture' { $flags='town-capture cpu diffuse'; $size='1280x720' }
 'native' { $size='1280x720' }
 'scaled' { $size='1280x720'; $flags+=' upscale' }
 '540' { $size='960x540' }
 '480' { $size='854x480' }
 'stress' { $flags='stress quick cpu' }
 'capture' { $flags='town-capture cpu'; $size='960x540' }
 default { throw "Unknown test: $id" }
 }
 $base="$((Resolve-Path $Output).Path)/$id"
 $start=Get-Date
 $old=$env:VK_DRIVER_FILES
 try {
  $env:VK_DRIVER_FILES="$pwd\lvp.json"
  $p=Start-Process ./Alderwick.exe -PassThru -WindowStyle Hidden -ArgumentList "--resolution $size --rendering-method mobile --rendering-driver vulkan --log-file `"$base.log`" -- $flags"
 } finally { $env:VK_DRIVER_FILES=$old }
 if (!$p.WaitForExit(150000)) { throw "Timeout $id" }
 if ($p.ExitCode -or !(Select-String -Path "$base.log" -Pattern 'Using Device.*llvmpipe') -or (Select-String -Path "$base.log" -Pattern 'ERROR:')) { throw "Check $base.log" }
 if ($id -like '*capture') { Copy-Item market.png,walker.png $Output -Force; continue }
 if ((Get-Item town.csv).LastWriteTime -lt $start) {throw 'Stale output'}
 Copy-Item town.csv "$base.csv" -Force
 $rows=Import-Csv "$base.csv"
 $expected=if ($id -like '*stress') {120} else {360}
 if ($rows.Count -ne $expected) {throw 'Incomplete sample'}
 if ($id -notlike '*stress') {
  if (@($rows | Where-Object { [int]$_.shadow_primitives -le 0 -or [int]$_.visible_primitives -le 0 -or [int]$_.center_ready -ne 1 }).Count) {throw 'Incomplete render'}
  if (@($rows.walk_seconds | Sort-Object -Unique).Count -lt 20) { throw 'Animation stalled' }
 }
 $times=@($rows | ForEach-Object {[int]$_.frame_us} | Sort-Object)
 $avg=($times | Measure-Object -Average).Average
 $result=[ordered]@{mode=$id;size=$size;frames=$times.Count;fps=[math]::Round(1000000/$avg,2);median=Get-Timing $times .5;p95=Get-Timing $times .95;p99=Get-Timing $times .99;worst=Get-Timing $times 1;late=@($times | Where-Object {$_ -gt 33333}).Count;missing=@($rows | Where-Object {$_.center_ready -eq '0'}).Count}
 $result | ConvertTo-Json | Set-Content "$base.json"
 $result | ConvertTo-Json -Compress
}


