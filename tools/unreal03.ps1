$ErrorActionPreference='Stop'
$exe='D:\UE_5.7\Engine\Binaries\Win64\UnrealEditor-Cmd.exe'
& $exe "$pwd\fixtures\UEProbe\UEProbe.uproject" -run=pythonscript "-script=$pwd\tools\ue03.py" -unattended -notrace -NoLiveCoding -AllowCommandletRendering -d3d11 -nosound -nop4 -nosplash -ini:Engine:[ConsoleVariables]:Interchange.FeatureFlags.Import.FBX=0
exit $LASTEXITCODE
