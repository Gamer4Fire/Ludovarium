New-Item -ItemType Directory -Force fixtures/Unity/Assets/Motion | Out-Null
Copy-Item deps/motion/Human*.fbx,deps/motion/HumanAnimations_ColorPalette.png,deps/motion/HumanAnimations_Dummy-Orange.mat fixtures/Unity/Assets/Motion/
# Remap the original palette GUID only in this generated review copy.
$folder="fixtures/Unity/Assets/Motion"
if (!(Test-Path "$folder/HumanAnimations_ColorPalette.png.meta")) {
 "fileFormatVersion: 2`nguid: 2c8e7f499d401414b8215275b03a4c66" | Set-Content "$folder/HumanAnimations_ColorPalette.png.meta"
}
$guid=((Get-Content "$folder/HumanAnimations_ColorPalette.png.meta" | Select-String '^guid: ').Line -split ' ')[1]
(Get-Content deps/motion/HumanAnimations_Dummy-Orange.mat -Raw).Replace('2c8e7f499d401414b8215275b03a4c66',$guid) | Set-Content "$folder/HumanAnimations_Dummy-Orange.mat"
$p=Start-Process 'C:\Program Files\Unity\Hub\Editor\6000.4.3f1\Editor\Unity.exe' -WindowStyle Hidden -PassThru -ArgumentList "-batchmode -nographics -quit -projectPath `"$pwd/fixtures/Unity`" -executeMethod MotionCheck.Run -logFile `"$pwd/unity.log`""
if (!$p.WaitForExit(90000)) {throw 'Unity timeout'}
if ($p.ExitCode -or !(Test-Path results/m03/unity-motion.txt)) {throw 'See unity.log'}
