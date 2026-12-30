param([string[]]$Cases=@('headless','efficient','full','low','900','1080'),[string]$Output='measurements')
$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
New-Item -ItemType Directory -Force $Output | Out-Null
$cpu=(Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0').ProcessorNameString
foreach ($item in Get-Content hashes.txt) {
 $hash,$name=$item.Split(' ')
 if ((Get-FileHash $name).Hash -ne $hash) { throw "Mismatched file $name" }
}
Copy-Item hashes.txt $Output -Force
function Get-Percentile($values,$pct) {
 $sorted=@($values | ForEach-Object {[double]$_} | Sort-Object)
 [math]::Round($sorted[[math]::Ceiling($sorted.Count*$pct)-1]/1000,3)
}
foreach ($case in $Cases) {
 $opt='--resolution 1280x720'
 $mode='efficient'
 $count=2400
 $driver=$env:VK_DRIVER_FILES
 switch ($case) {
  'headless' { $opt='--headless' }
  'full' { $mode='full' }
  'low' { $mode='low' }
  '900' { $opt='--resolution 1600x900' }
  '1080' { $opt='--resolution 1920x1080' }
  { $_ -in 'software','software-low' } {
    $env:VK_DRIVER_FILES='C:\Program Files\Unity Hub\vk_swiftshader_icd.json'
    if (!(Test-Path $env:VK_DRIVER_FILES)) {throw 'SwiftShader not present'}
    $opt='--resolution 640x360 --rendering-method mobile --rendering-driver vulkan'
    $mode=if ($case -eq 'software-low') {'low quick'} else {'efficient quick'}
    $count=120
  }
  'efficient' {}
  default {throw "Unknown mode $case"}
 }
 $base="$Output/$case"
 $started=Get-Date
 try {
  $p=Start-Process ./Alderwick.exe -PassThru -WindowStyle Hidden -ArgumentList "$opt --log-file `"$pwd/$base.log`" -- stress $mode"
 } finally { $env:VK_DRIVER_FILES=$driver }
 $peak=0
 while (!$p.HasExited) {
  $p.Refresh()
  $peak=[Math]::Max([long]$peak,$p.PeakWorkingSet64)
  Start-Sleep -Milliseconds 50
 }
 if ($p.ExitCode -or (Get-Item town.csv).LastWriteTime -lt $started) {throw "Failed $case"}
 if (Select-String -Path "$base.log" -Pattern 'ERROR:') {throw "Runtime errors in $base.log"}
 if ($case -like 'software*' -and !(Select-String -Path "$base.log" -Pattern 'Using Device.*SwiftShader')) {throw 'Software renderer unavailable'}
 Copy-Item town.csv "$base.csv" -Force
 $rows=Import-Csv "$base.csv"
 if ($rows.Count -ne $count) {throw 'Sample count'}
 $miss=@($rows | Where-Object {$_.center_ready -eq '0'}).Count
 $slow=@($rows | Where-Object {[int]$_.frame_us -gt 33333}).Count
 $summary=[ordered]@{case=$case;processor=$cpu;frames=$count;p50=Get-Percentile $rows.frame_us .5;p95=Get-Percentile $rows.frame_us .95;p99=Get-Percentile $rows.frame_us .99;max=Get-Percentile $rows.frame_us 1;streamMax=Get-Percentile $rows.stream_us 1;attachMax=Get-Percentile $rows.attach_us 1;unloadMax=Get-Percentile $rows.detach_us 1;missing=$miss;over33=$slow;peakMiB=[math]::Round($peak/1MB,1)}
 $summary | ConvertTo-Json | Set-Content "$base.json"
 $summary | ConvertTo-Json -Compress
}

