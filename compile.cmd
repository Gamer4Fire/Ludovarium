@echo off
call "C:\Program Files (x86)\Microsoft Visual Studio\18\BuildTools\VC\Auxiliary\Build\vcvars64.bat"
set PYTHONPATH=%CD%\deps\sc10
python -c "import SCons.Script; SCons.Script.main()" -j10 platform=windows target=template_release build_profile="%CD%\profile.json" use_mingw=no verbose=yes
