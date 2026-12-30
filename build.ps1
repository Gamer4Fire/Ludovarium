$ErrorActionPreference='Stop'
if (!(Test-Path deps/godot-cpp)) {
 git init deps/godot-cpp
 git -C deps/godot-cpp fetch --depth 1 https://github.com/godotengine/godot-cpp.git 7d69bf214ce5f4bd2a75ce9047f606bdd536e679
 git -C deps/godot-cpp checkout FETCH_HEAD
}
cmd.exe /c "git -C deps/godot-cpp rev-parse HEAD >deps/binding.txt"
if ($LASTEXITCODE -or (Get-Content deps/binding.txt) -ne '7d69bf214ce5f4bd2a75ce9047f606bdd536e679') {throw 'Binding mismatch'}
if (!(Test-Path deps/sc10/SCons)) {
 python -m pip download -d deps scons==4.10.1
 python -m zipfile -e deps/scons-4.10.1-py3-none-any.whl deps/sc10
}
./compile.cmd
if ($LASTEXITCODE) {throw 'Build failed'}
if (!(Test-Path deps/templates/windows_release_x86_64.exe)) {
 curl.exe -fsSL -r 1313683665-1351038272 -o deps/win.zip https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz
 if ((Get-FileHash deps/win.zip).Hash -ne '57F8B05A3CBC8D31F55A69D57EF0F60E86CCB30E85D93CA73CE9E0352C34DA24') {throw 'Unexpected template'}
 python -c "import zipfile;zipfile.ZipFile('deps/win.zip').extract('templates/windows_release_x86_64.exe','deps')"
}
