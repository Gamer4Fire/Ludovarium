param([string]$Size="1280x720",[string]$Output="runs")
$ErrorActionPreference="Stop"
Set-Location $PSScriptRoot
New-Item -ItemType Directory -Force $Output | Out-Null
foreach ($method in "gl_compatibility","mobile","forward_plus") {
 $base="$Output/$method-$Size"
 $start=Get-Date
 $p=Start-Process ./dist/Ember.exe -WindowStyle Hidden -PassThru -ArgumentList "--resolution $Size --rendering-method $method --log-file `"$pwd/$base.log`" -- bench"
 $peak=0
 while (!$p.HasExited) {
  $p.Refresh()
  $peak=[Math]::Max([long]$peak,$p.PeakWorkingSet64)
  Start-Sleep -Milliseconds 50
 }
 if ($p.ExitCode -or (Get-Item dist/route.csv).LastWriteTime -lt $start) {throw "Failed $method"}
 Copy-Item dist/route.csv "$base.csv"
 $rows=Import-Csv "$base.csv"
 if ($rows.Count -ne 1200) {throw "Sample count"}
 function Get-Percentile($data,$q) {
  $sorted=@($data | ForEach-Object {[double]$_} | Sort-Object)
  [Math]::Round($sorted[[Math]::Ceiling($q*$sorted.Count)-1]/1000,3)
 }
 $events=@($rows | Where-Object {[int]$_.stream_us -gt 0})
 [pscustomobject]@{Renderer=$method;P50=Get-Percentile $rows.frame_us .50;P95=Get-Percentile $rows.frame_us .95;P99=Get-Percentile $rows.frame_us .99;Worst=Get-Percentile $rows.frame_us 1;Events=$events.Count;MaxStream=Get-Percentile $events.stream_us 1;MaxEventFrame=Get-Percentile $events.frame_us 1;PeakMiB=[math]::Round($peak/1MB,1)} | Tee-Object -FilePath "$base.txt"
}
