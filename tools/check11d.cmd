@echo off
setlocal
call "C:\Program Files (x86)\Microsoft Visual Studio\18\BuildTools\VC\Auxiliary\Build\vcvars64.bat" || exit /b 1
if not exist Releases\.checks mkdir Releases\.checks
pushd Releases\.checks
cl /nologo /EHsc /std:c++17 /permissive- /W4 /WX /analyze /analyze:external- /external:anglebrackets /external:W0 /c ..\..\tools\check07b.cpp || exit /b 1
cl /nologo /EHsc /std:c++17 /W4 /WX /Zi /fsanitize=address ..\..\tools\check07b.cpp /link /incremental:no || exit /b 1
check07b.exe || exit /b 1

cl /nologo /EHsc /std:c++17 /permissive- /W4 /WX /analyze /analyze:external- /external:anglebrackets /external:W0 /c ..\..\tools\check07c.cpp || exit /b 1
cl /nologo /EHsc /std:c++17 /W4 /WX /Zi /fsanitize=address ..\..\tools\check07c.cpp /link /incremental:no || exit /b 1
check07c.exe || exit /b 1
cl /nologo /EHsc /std:c++17 /permissive- /W4 /WX /analyze /analyze:external- /external:anglebrackets /external:W0 /c ..\..\tools\check08a.cpp || exit /b 1
cl /nologo /EHsc /std:c++17 /W4 /WX /Zi /fsanitize=address ..\..\tools\check08a.cpp /link /incremental:no || exit /b 1
check08a.exe || exit /b 1
cl /nologo /EHsc /std:c++17 /permissive- /W4 /WX /analyze /analyze:external- /external:anglebrackets /external:W0 /c ..\..\tools\check09a.cpp || exit /b 1
cl /nologo /EHsc /std:c++17 /W4 /WX /Zi /fsanitize=address ..\..\tools\check09a.cpp /link /incremental:no || exit /b 1
check09a.exe || exit /b 1
cl /nologo /EHsc /std:c++17 /permissive- /W4 /WX /analyze /analyze:external- /external:anglebrackets /external:W0 /c ..\..\tools\check09b.cpp || exit /b 1
cl /nologo /EHsc /std:c++17 /W4 /WX /Zi /fsanitize=address ..\..\tools\check09b.cpp /link /incremental:no || exit /b 1
check09b.exe || exit /b 1
cl /nologo /EHsc /std:c++17 /permissive- /W4 /WX /analyze /analyze:external- /external:anglebrackets /external:W0 /c ..\..\tools\check10a.cpp || exit /b 1
cl /nologo /EHsc /std:c++17 /W4 /WX /Zi /fsanitize=address ..\..\tools\check10a.cpp /link /incremental:no || exit /b 1
check10a.exe || exit /b 1
cl /nologo /EHsc /std:c++17 /permissive- /W4 /WX /analyze /analyze:external- /external:anglebrackets /external:W0 /c ..\..\tools\check10b.cpp || exit /b 1
cl /nologo /EHsc /std:c++17 /W4 /WX /Zi /fsanitize=address ..\..\tools\check10b.cpp /link /incremental:no || exit /b 1
check10b.exe || exit /b 1
cl /nologo /EHsc /std:c++17 /permissive- /W4 /WX /analyze /analyze:external- /external:anglebrackets /external:W0 /c ..\..\tools\check10c.cpp || exit /b 1
cl /nologo /EHsc /std:c++17 /W4 /WX /Zi /fsanitize=address ..\..\tools\check10c.cpp /link /incremental:no || exit /b 1
check10c.exe || exit /b 1
cl /nologo /EHsc /std:c++17 /permissive- /W4 /WX /analyze /analyze:external- /external:anglebrackets /external:W0 /c ..\..\tools\check11a.cpp || exit /b 1
cl /nologo /EHsc /std:c++17 /W4 /WX /Zi /fsanitize=address ..\..\tools\check11a.cpp /link /incremental:no || exit /b 1
check11a.exe || exit /b 1
cl /nologo /EHsc /std:c++17 /permissive- /W4 /WX /analyze /analyze:external- /external:anglebrackets /external:W0 /c ..\..\tools\check11b.cpp || exit /b 1
cl /nologo /EHsc /std:c++17 /W4 /WX /Zi /fsanitize=address ..\..\tools\check11b.cpp /link /incremental:no || exit /b 1
check11b.exe || exit /b 1
cl /nologo /EHsc /std:c++17 /permissive- /W4 /WX /analyze /analyze:external- /external:anglebrackets /external:W0 /c ..\..\tools\check11d.cpp || exit /b 1
cl /nologo /EHsc /std:c++17 /W4 /WX /Zi /fsanitize=address ..\..\tools\check11d.cpp /link /incremental:no || exit /b 1
check11d.exe || exit /b 1
popd
