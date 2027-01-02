@echo off
setlocal
call "C:\Program Files (x86)\Microsoft Visual Studio\18\BuildTools\VC\Auxiliary\Build\vcvars64.bat" || exit /b 1
if not exist Releases\.checks mkdir Releases\.checks
pushd Releases\.checks
cl /nologo /EHsc /std:c++17 /permissive- /W4 /WX /analyze /analyze:external- /external:anglebrackets /external:W0 /c ..\..\tools\check12c.cpp || exit /b 1
cl /nologo /EHsc /std:c++17 /W4 /WX /Zi /fsanitize=address ..\..\tools\check12c.cpp /link /incremental:no || exit /b 1
check12c.exe || exit /b 1
popd
